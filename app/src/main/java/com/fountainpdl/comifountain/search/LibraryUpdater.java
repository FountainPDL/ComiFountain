package com.fountainpdl.comifountain.search;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.download.DownloadManager;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.security.PinManager;
import com.fountainpdl.comifountain.sources.ContentType;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;

/** Refreshes the chapter lists of every library title from all of its sources (3 titles at a time). */
public class LibraryUpdater {

    /** finished=false while running (done/total are progress); finished=true once, with the number of new chapters. */
    public interface Progress { void onProgress(int done, int total, boolean finished, int chaptersAdded); }
    public interface Done { void onDone(int titles, int chaptersAdded); }

    /** What the last run found: "Title (+3)" lines for the notification (hidden galleries are left out for privacy). */
    public static class Summary { public final List<String> lines = Collections.synchronizedList(new ArrayList<>()); }
    private final Summary summary = new Summary();
    public Summary getSummary() { return summary; }

    private static final AtomicInteger RUNNING = new AtomicInteger();
    private final Context ctx;
    private final MangaRepository repo;
    private final TitleSourceSync sync;

    public LibraryUpdater(Context ctx, MangaRepository repo) {
        this.ctx = ctx.getApplicationContext();
        this.repo = repo;
        this.sync = new TitleSourceSync(this.ctx, repo);
    }

    public void run(Done done) {
        runWithProgress((d, t, fin, added) -> { if (fin && done != null) done.onDone(t, added); });
    }

    public void runWithProgress(Progress cb) {
        final Handler main = new Handler(Looper.getMainLooper());
        if (RUNNING.getAndIncrement() > 0) {          // an update is already running: don't start a second one
            RUNNING.decrementAndGet();
            if (cb != null) main.post(() -> cb.onProgress(0, 0, true, 0));
            return;
        }
        new Thread(() -> {
            try {
                List<Manga> lib = repo.getLibraryBlocking();
                final int total = lib.size();
                AtomicInteger done = new AtomicInteger(), added = new AtomicInteger();
                ExecutorService pool = Executors.newFixedThreadPool(3);
                for (Manga m : lib) pool.execute(() -> {
                    try {
                        added.addAndGet(refreshOne(m));
                    } catch (Exception ignored) { }
                    int d = done.incrementAndGet();
                    if (cb != null) main.post(() -> cb.onProgress(d, total, false, 0));
                });
                pool.shutdown();
                try { pool.awaitTermination(30, TimeUnit.MINUTES); } catch (InterruptedException ignored) { }
                ctx.getSharedPreferences("cf_meta", Context.MODE_PRIVATE).edit()
                    .putLong("library_updated_at", System.currentTimeMillis()).apply();
                final int a = added.get();
                if (cb != null) main.post(() -> cb.onProgress(total, total, true, a));
            } finally {
                RUNNING.decrementAndGet();
            }
        }, "library-update").start();
    }

    /** Refreshes one title; returns how many new chapters it got. New ones are queued for download when that setting is on. */
    private int refreshOne(Manga m) throws Exception {
        Set<String> before = new HashSet<>();
        for (Chapter c : repo.getChaptersBlocking(m.id)) before.add(c.id);
        sync.refreshChapters(m.id);
        List<Chapter> fresh = new ArrayList<>();
        for (Chapter c : repo.getChaptersBlocking(m.id)) if (!before.contains(c.id) && !c.isRead) fresh.add(c);
        if (fresh.isEmpty()) return 0;
        boolean hidden = ContentType.GALLERY.equals(m.contentType) && PinManager.isHidingGalleries(ctx);
        if (!hidden) summary.lines.add(m.title + " (+" + fresh.size() + ")");
        if (AppPreferences.getInstance(ctx).isAutoDownloadNew())
            DownloadManager.getInstance(ctx).enqueue(m.id, fresh, null);
        return fresh.size();
    }
}
