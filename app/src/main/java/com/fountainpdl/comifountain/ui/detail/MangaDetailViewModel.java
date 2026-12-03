package com.fountainpdl.comifountain.ui.detail;

import android.app.Application;
import androidx.annotation.NonNull;
import androidx.lifecycle.*;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.search.TitleSourceSync;
import com.fountainpdl.comifountain.sources.*;
import java.util.*;
import java.util.concurrent.*;

/** One unified title: its details, merged chapters, and the sources that carry it. */
public class MangaDetailViewModel extends AndroidViewModel {

    public final MutableLiveData<Boolean> refreshing = new MutableLiveData<>(false);
    public final MutableLiveData<String>  message    = new MutableLiveData<>();
    /** null = all sources merged ("Auto"). */
    public final MutableLiveData<String>  sourceFilter = new MutableLiveData<>(null);

    public LiveData<Manga> manga;
    public LiveData<List<Chapter>> chapters;
    public LiveData<List<MangaSource>> sources;
    public LiveData<Map<String, Integer>> chapterSourceCounts;

    private final MangaRepository repo;
    private final TitleSourceSync sync;
    private final ExecutorService exec = Executors.newFixedThreadPool(2);
    private String mangaId;

    public MangaDetailViewModel(@NonNull Application app) {
        super(app);
        repo = ((ComiFountainApp) app).getRepository();
        sync = new TitleSourceSync(app, repo);
    }

    public void init(String id) {
        if (mangaId != null) return;
        mangaId = id;
        manga = repo.observeManga(id);
        sources = repo.observeSources(id);
        chapters = Transformations.switchMap(sourceFilter, f -> repo.getChapters(id, f));
        chapterSourceCounts = Transformations.map(repo.observeChapterSourceCounts(id), list -> {
            Map<String, Integer> m = new HashMap<>();
            if (list != null) for (ChapterSourceCount c : list) m.put(c.chapterId, c.cnt);
            return m;
        });
        refresh();
        autoFindSources();
    }

    /** First time a title is opened: look through every source in the background so the user never has to press "Find more". */
    private void autoFindSources() {
        android.content.SharedPreferences sp = getApplication().getSharedPreferences("cf_meta", android.content.Context.MODE_PRIVATE);
        String key = "sources_scanned_" + mangaId;
        long last = sp.getLong(key, 0);
        if (System.currentTimeMillis() - last < 3L * 24 * 60 * 60 * 1000) return;
        exec.execute(() -> {
            try {
                int added = sync.findMoreSources(mangaId);
                sp.edit().putLong(key, System.currentTimeMillis()).apply();
                if (added > 0) sync.refreshChapters(mangaId);
            } catch (Exception ignored) { }
        });
    }

    /** Search one specific source for this title (used when the user taps a source that was not found yet). */
    public void findInSource(String sourceId, MangaRepository.Callback<Boolean> cb) {
        exec.execute(() -> {
            boolean ok = false;
            try {
                ok = sync.findInSource(mangaId, sourceId);
                if (ok) sync.refreshChapters(mangaId);
            } catch (Exception ignored) { }
            final boolean res = ok;
            new android.os.Handler(android.os.Looper.getMainLooper()).post(() -> cb.onResult(res));
        });
    }

    /** Re-reads details and chapter lists from every source that carries the title. */
    public void refresh() {
        if (Boolean.TRUE.equals(refreshing.getValue())) return;
        refreshing.setValue(true);
        exec.execute(() -> {
            try {
                refreshDetails();
                int n = sync.refreshChapters(mangaId);
                if (n == 0 && repo.getChaptersBlocking(mangaId).isEmpty())
                    message.postValue("No source returned chapters. Try “Find more”.");
            } catch (Exception e) {
                message.postValue("Refresh failed: " + e.getMessage());
            } finally {
                refreshing.postValue(false);
            }
        });
    }

    private void refreshDetails() {
        Manga cur = repo.getMangaBlocking(mangaId);
        for (MangaSource ms : repo.getSourcesBlocking(mangaId)) {
            Source s = SourceManager.getInstance(getApplication()).getById(ms.sourceId);
            if (s == null || ms.rawId == null) continue;
            try {
                Manga d = s.getMangaDetails(ms.rawId);
                if (d == null) continue;
                boolean thin = cur == null || cur.description == null || cur.description.isEmpty();
                if (thin) {
                    d.id = mangaId;
                    if (cur != null) { d.title = cur.title; d.contentType = cur.contentType; d.titleKey = cur.titleKey; }
                    repo.upsertMangaBlocking(d);
                    return;
                }
                return;
            } catch (Exception ignored) { /* try the next source */ }
        }
    }

    public void findMoreSources() {
        refreshing.setValue(true);
        exec.execute(() -> {
            try {
                int added = sync.findMoreSources(mangaId);
                message.postValue(added > 0 ? "Added " + added + " source(s)" : "No additional sources found");
                if (added > 0) sync.refreshChapters(mangaId);
            } catch (Exception e) {
                message.postValue("Search failed: " + e.getMessage());
            } finally { refreshing.postValue(false); }
        });
    }

    /** Choose a source for the whole title (null = Auto). Also remembered as the preferred source. */
    public void chooseSource(String sourceIdOrNull) {
        sourceFilter.setValue(sourceIdOrNull);
        repo.setPreferredSource(mangaId, sourceIdOrNull);
    }

    public void toggleLibrary() {
        Manga m = manga == null ? null : manga.getValue();
        if (m != null && m.inLibrary) repo.removeFromLibrary(mangaId); else repo.addToLibrary(mangaId);
    }

    public void sourcesOfChapter(String chapterId, MangaRepository.Callback<List<ChapterSource>> cb) {
        exec.execute(() -> {
            List<ChapterSource> l = repo.getChapterSourcesBlocking(chapterId);
            new android.os.Handler(android.os.Looper.getMainLooper()).post(() -> cb.onResult(l));
        });
    }

    @Override protected void onCleared() { exec.shutdownNow(); }
}
