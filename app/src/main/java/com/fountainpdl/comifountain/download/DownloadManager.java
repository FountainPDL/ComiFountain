package com.fountainpdl.comifountain.download;

import android.content.Context;
import android.net.ConnectivityManager;
import android.net.NetworkCapabilities;
import androidx.lifecycle.LiveData;
import androidx.lifecycle.MutableLiveData;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.search.ChapterResolver;
import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.Response;
import java.io.*;
import java.util.*;
import java.util.concurrent.*;

/**
 * Download queue. Everything observable lives in {@link #items()}: the Downloads page and the chapter lists render from it.
 * Pages come from {@link ChapterResolver} (same fallback as the reader), so any source/unified title can be downloaded.
 * Files go to <downloads>/<title>_<hash>/<chapter>_<hash>/000.jpg … and are written to a temp name first, so an
 * interrupted download resumes instead of leaving broken pages.
 */
public class DownloadManager {

    public enum Status { QUEUED, DOWNLOADING, DONE, ERROR }

    public static class Item {
        public String chapterId, mangaId, mangaTitle, chapterTitle, forcedSource, error;
        public Status status = Status.QUEUED;
        public int done, total;
        Item copy() {
            Item i = new Item();
            i.chapterId = chapterId; i.mangaId = mangaId; i.mangaTitle = mangaTitle; i.chapterTitle = chapterTitle;
            i.forcedSource = forcedSource; i.error = error; i.status = status; i.done = done; i.total = total;
            return i;
        }
    }

    private static volatile DownloadManager instance;
    private static final OkHttpClient CLIENT = new OkHttpClient.Builder()
        .connectTimeout(15, TimeUnit.SECONDS).readTimeout(30, TimeUnit.SECONDS).callTimeout(90, TimeUnit.SECONDS).build();

    private final Context context;
    private final MangaRepository repo;
    private final ExecutorService executor = Executors.newFixedThreadPool(2);
    private final Map<String, Item> queue = Collections.synchronizedMap(new LinkedHashMap<>());
    private final Set<String> cancelled = Collections.synchronizedSet(new HashSet<>());
    private final MutableLiveData<List<Item>> live = new MutableLiveData<>(new ArrayList<>());

    private DownloadManager(Context ctx) {
        this.context = ctx.getApplicationContext();
        this.repo = ComiFountainApp.getInstance().getRepository();
    }

    public static DownloadManager getInstance(Context ctx) {
        if (instance == null) synchronized (DownloadManager.class) {
            if (instance == null) instance = new DownloadManager(ctx);
        }
        return instance;
    }

    public LiveData<List<Item>> items() { return live; }

    private void publish() {
        List<Item> copy = new ArrayList<>();
        synchronized (queue) { for (Item i : queue.values()) copy.add(i.copy()); }
        live.postValue(copy);
    }

    // ── Queueing ──────────────────────────────────────────────────────────────

    /** @return how many chapters were actually queued (already downloaded / already queued are skipped). */
    public int enqueue(String mangaId, List<Chapter> chapters, String forcedSourceId) {
        Manga m = repo.getMangaBlocking(mangaId);
        String mangaTitle = m != null && m.title != null ? m.title : mangaId;
        int n = 0;
        for (Chapter c : chapters) {
            if (c.isDownloaded()) continue;
            synchronized (queue) {
                Item existing = queue.get(c.id);
                if (existing != null && existing.status != Status.ERROR && existing.status != Status.DONE) continue;
                Item it = new Item();
                it.chapterId = c.id; it.mangaId = mangaId; it.mangaTitle = mangaTitle;
                it.chapterTitle = c.displayName(); it.forcedSource = forcedSourceId;
                queue.put(c.id, it);
            }
            cancelled.remove(c.id);
            n++;
            final String id = c.id;
            executor.execute(() -> run(id));
        }
        publish();
        return n;
    }

    public void cancel(String chapterId) {
        cancelled.add(chapterId);
        Item it = queue.get(chapterId);
        if (it != null && it.status == Status.QUEUED) { queue.remove(chapterId); }
        publish();
    }

    public void retry(String chapterId) {
        Item it = queue.get(chapterId);
        if (it == null || it.status != Status.ERROR) return;
        it.status = Status.QUEUED; it.error = null; it.done = 0;
        cancelled.remove(chapterId);
        publish();
        executor.execute(() -> run(chapterId));
    }

    public void clearFinished() {
        synchronized (queue) {
            Iterator<Item> i = queue.values().iterator();
            while (i.hasNext()) { Status s = i.next().status; if (s == Status.DONE || s == Status.ERROR) i.remove(); }
        }
        publish();
    }

    // ── Worker ────────────────────────────────────────────────────────────────

    private void run(String chapterId) {
        Item it = queue.get(chapterId);
        if (it == null || cancelled.contains(chapterId)) { queue.remove(chapterId); publish(); return; }
        try {
            if (AppPreferences.getInstance(context).isWifiOnly() && !onUnmeteredNetwork())
                throw new Exception("Wi-Fi only is on and no Wi-Fi connection");
            it.status = Status.DOWNLOADING; it.done = 0; publish();

            Chapter chapter = repo.getChapterBlocking(chapterId);
            if (chapter == null) throw new Exception("Chapter no longer exists");
            ChapterResolver.Pages resolved = new ChapterResolver(context, repo).loadPages(it.mangaId, chapterId, it.forcedSource);
            List<Page> pages = resolved.pages;
            if (pages == null || pages.isEmpty()) throw new Exception("No pages found");
            it.total = pages.size(); publish();

            File dir = chapterDir(it, chapter);
            if (!dir.exists() && !dir.mkdirs()) throw new Exception("Cannot create folder " + dir);
            for (int i = 0; i < pages.size(); i++) {
                if (cancelled.contains(chapterId)) throw new CancelledException();
                File out = new File(dir, String.format(Locale.US, "%03d.jpg", i));
                downloadWithRetry(pages.get(i), out);
                it.done = i + 1;
                if (i % 2 == 1 || i == pages.size() - 1) publish();
            }
            repo.markDownloaded(chapterId, dir.getAbsolutePath());
            it.status = Status.DONE; publish();
        } catch (CancelledException e) {
            queue.remove(chapterId); cancelled.remove(chapterId); publish();
        } catch (Exception e) {
            it.status = Status.ERROR;
            it.error = e.getMessage() == null ? e.getClass().getSimpleName() : e.getMessage();
            publish();
        }
    }

    private static class CancelledException extends Exception {}

    private void downloadWithRetry(Page page, File out) throws Exception {
        if (out.exists() && out.length() > 0) return;       // resume
        Exception last = null;
        for (int attempt = 0; attempt < 3; attempt++) {
            try { downloadImage(page, out); return; }
            catch (Exception e) { last = e; try { Thread.sleep(600L * (attempt + 1)); } catch (InterruptedException ignored) { } }
        }
        throw last;
    }

    private void downloadImage(Page page, File out) throws Exception {
        String quality = AppPreferences.getInstance(context).getDownloadQuality();
        byte[] bytes;
        String local = page.localPath;
        if (local != null && new File(local).exists()) {
            try (FileInputStream in = new FileInputStream(local)) { bytes = readAll(in); }
        } else {
            if (page.url == null) throw new Exception("Page has no URL");
            Request.Builder rb = new Request.Builder().url(page.url)
                .header("User-Agent", "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36");
            if (page.referer != null) rb.header("Referer", page.referer);
            try (Response resp = CLIENT.newCall(rb.build()).execute()) {
                if (!resp.isSuccessful() || resp.body() == null) throw new Exception("HTTP " + resp.code());
                bytes = resp.body().bytes();
            }
        }
        if (bytes.length == 0) throw new Exception("Empty image");
        if (!"original".equals(quality)) {
            int q = "high".equals(quality) ? 90 : "medium".equals(quality) ? 75 : 50;
            android.graphics.Bitmap bmp = android.graphics.BitmapFactory.decodeByteArray(bytes, 0, bytes.length);
            if (bmp != null) {
                ByteArrayOutputStream bos = new ByteArrayOutputStream();
                bmp.compress(android.graphics.Bitmap.CompressFormat.JPEG, q, bos);
                bytes = bos.toByteArray();
                bmp.recycle();
            }
        }
        File tmp = new File(out.getParentFile(), out.getName() + ".part");
        try (FileOutputStream fos = new FileOutputStream(tmp)) { fos.write(bytes); }
        if (!tmp.renameTo(out)) throw new Exception("Cannot write " + out.getName());
    }

    private static byte[] readAll(InputStream in) throws IOException {
        ByteArrayOutputStream bos = new ByteArrayOutputStream();
        byte[] buf = new byte[16384]; int n;
        while ((n = in.read(buf)) > 0) bos.write(buf, 0, n);
        return bos.toByteArray();
    }

    private boolean onUnmeteredNetwork() {
        ConnectivityManager cm = (ConnectivityManager) context.getSystemService(Context.CONNECTIVITY_SERVICE);
        if (cm == null || cm.getActiveNetwork() == null) return false;
        NetworkCapabilities nc = cm.getNetworkCapabilities(cm.getActiveNetwork());
        return nc != null && nc.hasCapability(NetworkCapabilities.NET_CAPABILITY_NOT_METERED);
    }

    // ── Files ─────────────────────────────────────────────────────────────────

    private File root() {
        String location = AppPreferences.getInstance(context).getDownloadLocation();
        if (location != null && !location.startsWith("content:")) return new File(location);
        File base = context.getExternalFilesDir(null);
        if (base == null) base = context.getFilesDir();
        return new File(base, "ComiFountain/downloads");
    }

    private File chapterDir(Item it, Chapter chapter) {
        String manga = sanitize(it.mangaTitle) + "_" + Integer.toHexString(it.mangaId.hashCode());
        String chap  = sanitize(chapter.displayName()) + "_" + Integer.toHexString(chapter.id.hashCode());
        return new File(new File(root(), manga), chap);
    }

    /** Deletes the files of a downloaded chapter and clears its flag. */
    public void deleteDownload(Chapter chapter) {
        executor.execute(() -> {
            if (chapter.downloadPath != null) deleteDir(new File(chapter.downloadPath));
            repo.clearDownload(chapter.id);
            queue.remove(chapter.id);
            publish();
        });
    }

    private void deleteDir(File dir) {
        if (dir == null || !dir.exists()) return;
        File[] files = dir.listFiles();
        if (files != null) for (File f : files) { if (f.isDirectory()) deleteDir(f); else f.delete(); }
        dir.delete();
    }

    private static String sanitize(String name) {
        String s = name == null ? "x" : name.replaceAll("[^a-zA-Z0-9._\\-]", "_").replaceAll("_{2,}", "_");
        return s.length() > 40 ? s.substring(0, 40) : s;
    }

    public boolean isDownloading(String chapterId) {
        Item i = queue.get(chapterId);
        return i != null && (i.status == Status.QUEUED || i.status == Status.DOWNLOADING);
    }
}
