package com.fountainpdl.comifountain.ui.reader;

import android.app.Application;
import androidx.annotation.NonNull;
import androidx.lifecycle.*;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.search.ChapterResolver;
import java.util.List;
import java.util.concurrent.*;

public class ReaderViewModel extends AndroidViewModel {
    public final MutableLiveData<List<Page>> pages       = new MutableLiveData<>();
    public final MutableLiveData<Integer>    currentPage = new MutableLiveData<>(0);
    public final MutableLiveData<Boolean>    loading     = new MutableLiveData<>(false);
    public final MutableLiveData<String>     error       = new MutableLiveData<>();
    /** Name of the source the pages actually came from (may differ from the requested one after a fallback). */
    public final MutableLiveData<String>     usedSource  = new MutableLiveData<>();
    public final MutableLiveData<String>     usedSourceId = new MutableLiveData<>();
    public final MutableLiveData<Chapter>    chapter     = new MutableLiveData<>();
    public final MutableLiveData<List<Chapter>> chapterList = new MutableLiveData<>();

    private final MangaRepository repo;
    private final ChapterResolver resolver;
    private final ExecutorService exec = Executors.newSingleThreadExecutor();
    private String chapterId;
    private String mangaIdCur;
    private int generation = 0;
    /** Page to resume at for the chapter that was just loaded (0 = start). Read once by the reader. */
    private volatile int resumePage = 0;
    public int takeResume() { int r = resumePage; resumePage = 0; return r; }

    public ReaderViewModel(@NonNull Application app) {
        super(app);
        repo = ((ComiFountainApp) app).getRepository();
        resolver = new ChapterResolver(app, repo);
    }

    public String getChapterId() { return chapterId; }

    private String finishedId;   // last chapter read to the end; its download is removed once the reader leaves it

    /** "Delete after reading": removes the download of a finished chapter (never a bookmarked one). */
    private void flushDelete() {
        final String id = finishedId;
        finishedId = null;
        if (id == null) return;
        final android.app.Application app = getApplication();
        if (!com.fountainpdl.comifountain.preference.AppPreferences.getInstance(app).isAutoDeleteRead()) return;
        new Thread(() -> {
            Chapter c = repo.getChapterBlocking(id);
            if (c != null && c.isDownloaded() && !c.bookmarked)
                com.fountainpdl.comifountain.download.DownloadManager.getInstance(app).deleteDownload(c);
        }, "delete-after-read").start();
    }

    public void load(String mangaId, String chapterId, String forcedSourceId) {
        if (finishedId != null && !finishedId.equals(chapterId)) flushDelete();
        this.chapterId = chapterId;
        this.mangaIdCur = mangaId;
        final int gen = ++generation;
        loading.setValue(true);
        error.setValue(null);
        exec.execute(() -> {
            try {
                Chapter ch = repo.getChapterBlocking(chapterId);
                resumePage = ch != null && !ch.isRead ? Math.max(0, ch.lastPageRead) : 0;
                chapter.postValue(ch);
                if (chapterList.getValue() == null) chapterList.postValue(repo.getChaptersBlocking(mangaId));
                ChapterResolver.Pages r = resolver.loadPages(mangaId, chapterId, forcedSourceId);
                if (gen != generation) return;
                usedSource.postValue(r.sourceName);
                usedSourceId.postValue(r.sourceId);
                pages.postValue(r.pages);
                loading.postValue(false);
                // opening a chapter is NOT reading it: it is marked read only when its last page is reached
                if (!com.fountainpdl.comifountain.preference.AppPreferences.getInstance(getApplication()).isIncognito())
                    repo.recordHistory(mangaId, chapterId);
            } catch (Exception e) {
                if (gen != generation) return;
                error.postValue("Failed to load pages: " + e.getMessage());
                loading.postValue(false);
            }
        });
    }

    /** One row of the "choose source" list: every source that carries this title, and whether it has this chapter. */
    public static class SourceOption {
        public String sourceId, name, lang;
        public boolean availableForChapter, failed, found;
    }

    public interface OptionsCallback { void onOptions(java.util.List<SourceOption> options); }

    public void loadSourceOptions(String mangaId, OptionsCallback cb) {
        final String chId = chapterId;
        exec.execute(() -> {
            java.util.List<SourceOption> out = new java.util.ArrayList<>();
            java.util.Set<String> has = new java.util.HashSet<>();
            for (com.fountainpdl.comifountain.data.model.ChapterSource cs : repo.getChapterSourcesBlocking(chId)) has.add(cs.sourceId);
            java.util.Map<String, com.fountainpdl.comifountain.data.model.MangaSource> found = new java.util.HashMap<>();
            for (com.fountainpdl.comifountain.data.model.MangaSource ms : repo.getSourcesBlocking(mangaId)) found.put(ms.sourceId, ms);
            com.fountainpdl.comifountain.data.model.Manga m = repo.getMangaBlocking(mangaId);
            String type = com.fountainpdl.comifountain.sources.ContentType.normalize(m != null ? m.contentType : null);
            com.fountainpdl.comifountain.sources.SourceManager mgr =
                com.fountainpdl.comifountain.sources.SourceManager.getInstance(getApplication());
            java.util.Set<String> listed = new java.util.HashSet<>();
            // every enabled source of this content type is listed, whether or not it carries the title
            java.util.List<com.fountainpdl.comifountain.sources.Source> all = new java.util.ArrayList<>(mgr.getSearchable());
            for (String id : found.keySet()) { com.fountainpdl.comifountain.sources.Source s = mgr.getById(id); if (s != null && !all.contains(s)) all.add(s); }
            for (com.fountainpdl.comifountain.sources.Source s : all) {
                if (!found.containsKey(s.getId()) && !type.equals(com.fountainpdl.comifountain.sources.ContentType.normalize(s.getContentType()))) continue;
                if (!listed.add(s.getId())) continue;
                SourceOption o = new SourceOption();
                o.sourceId = s.getId();
                o.name = s.getName();
                o.lang = s.getLang() != null ? s.getLang().toUpperCase() : "";
                o.found = found.containsKey(s.getId());
                o.availableForChapter = has.contains(s.getId());
                o.failed = o.found && found.get(s.getId()).failed;
                out.add(o);
            }
            java.util.Collections.sort(out, (x, y) -> {
                int a1 = x.availableForChapter ? 0 : x.found ? 1 : 2, b1 = y.availableForChapter ? 0 : y.found ? 1 : 2;
                return a1 != b1 ? Integer.compare(a1, b1) : x.name.compareToIgnoreCase(y.name);
            });
            new android.os.Handler(android.os.Looper.getMainLooper()).post(() -> cb.onOptions(out));
        });
    }

    public void updatePage(int index) {
        currentPage.setValue(index);
        if (chapterId == null) return;
        if (com.fountainpdl.comifountain.preference.AppPreferences.getInstance(getApplication()).isIncognito()) return;
        int total = getTotalPages();
        if (total <= 0) return;
        repo.updateProgress(chapterId, index, total);
        if (index >= total - 1 && mangaIdCur != null) {
            repo.markChapterRead(chapterId, mangaIdCur);
            finishedId = chapterId;
            Chapter ch = chapter.getValue();
            if (ch != null && chapterId.equals(ch.id)) com.fountainpdl.comifountain.track.TrackerStore.onChapterRead(getApplication(), mangaIdCur, ch.number);
        }
    }

    public int getTotalPages() {
        List<Page> p = pages.getValue();
        return p != null ? p.size() : 0;
    }

    @Override protected void onCleared() { flushDelete(); exec.shutdownNow(); }
}
