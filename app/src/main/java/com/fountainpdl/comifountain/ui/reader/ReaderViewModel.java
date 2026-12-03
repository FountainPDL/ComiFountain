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
    private int generation = 0;

    public ReaderViewModel(@NonNull Application app) {
        super(app);
        repo = ((ComiFountainApp) app).getRepository();
        resolver = new ChapterResolver(app, repo);
    }

    public String getChapterId() { return chapterId; }

    public void load(String mangaId, String chapterId, String forcedSourceId) {
        this.chapterId = chapterId;
        final int gen = ++generation;
        loading.setValue(true);
        error.setValue(null);
        exec.execute(() -> {
            try {
                Chapter ch = repo.getChapterBlocking(chapterId);
                chapter.postValue(ch);
                if (chapterList.getValue() == null) chapterList.postValue(repo.getChaptersBlocking(mangaId));
                ChapterResolver.Pages r = resolver.loadPages(mangaId, chapterId, forcedSourceId);
                if (gen != generation) return;
                usedSource.postValue(r.sourceName);
                usedSourceId.postValue(r.sourceId);
                pages.postValue(r.pages);
                loading.postValue(false);
                repo.markChapterRead(chapterId, mangaId);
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
        public boolean availableForChapter, failed;
    }

    public interface OptionsCallback { void onOptions(java.util.List<SourceOption> options); }

    public void loadSourceOptions(String mangaId, OptionsCallback cb) {
        final String chId = chapterId;
        exec.execute(() -> {
            java.util.List<SourceOption> out = new java.util.ArrayList<>();
            java.util.Set<String> has = new java.util.HashSet<>();
            for (com.fountainpdl.comifountain.data.model.ChapterSource cs : repo.getChapterSourcesBlocking(chId)) has.add(cs.sourceId);
            for (com.fountainpdl.comifountain.data.model.MangaSource ms : repo.getSourcesBlocking(mangaId)) {
                SourceOption o = new SourceOption();
                o.sourceId = ms.sourceId;
                com.fountainpdl.comifountain.sources.Source s =
                    com.fountainpdl.comifountain.sources.SourceManager.getInstance(getApplication()).getById(ms.sourceId);
                o.name = s != null ? s.getName() : ms.sourceId;
                o.lang = s != null && s.getLang() != null ? s.getLang().toUpperCase() : "";
                o.availableForChapter = has.contains(ms.sourceId);
                o.failed = ms.failed;
                out.add(o);
            }
            new android.os.Handler(android.os.Looper.getMainLooper()).post(() -> cb.onOptions(out));
        });
    }

    public void updatePage(int index) {
        currentPage.setValue(index);
        if (chapterId != null) repo.updateLastPageRead(chapterId, index);
    }

    public int getTotalPages() {
        List<Page> p = pages.getValue();
        return p != null ? p.size() : 0;
    }

    @Override protected void onCleared() { exec.shutdownNow(); }
}
