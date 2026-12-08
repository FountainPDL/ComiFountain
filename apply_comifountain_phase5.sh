#!/data/data/com.termux/files/usr/bin/bash
set -e
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/MainActivity.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/MainActivity.java' <<'CF_EOF_1'
package com.fountainpdl.comifountain;

import android.os.Bundle;
import android.view.View;
import android.view.WindowInsetsController;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.view.WindowCompat;
import androidx.fragment.app.Fragment;
import androidx.fragment.app.FragmentManager;
import com.fountainpdl.comifountain.databinding.ActivityMainBinding;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.fountainpdl.comifountain.ui.history.HistoryFragment;
import com.fountainpdl.comifountain.ui.library.LibraryFragment;
import com.fountainpdl.comifountain.ui.search.SearchFragment;
import com.fountainpdl.comifountain.ui.sources.SourcesFragment;
import com.fountainpdl.comifountain.ui.updates.UpdatesFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsFragment;

public class MainActivity extends AppCompatActivity {
    private ActivityMainBinding binding;
    public static final String TAG_LIBRARY  = "library";
    public static final String TAG_SEARCH   = "search";
    public static final String TAG_SOURCES  = "sources";
    public static final String TAG_UPDATES  = "updates";
    public static final String TAG_SETTINGS = "settings";
    public static final String TAG_HISTORY  = "history";
    public static final String TAG_MORE     = "more";

    /** App-wide text size (Settings -> General). Applied by overriding the font scale of this activity's configuration. */
    @Override protected void attachBaseContext(android.content.Context base) {
        try {
            int pct = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(base).getFontScale();
            if (pct != 100) {
                android.content.res.Configuration cfg = new android.content.res.Configuration(base.getResources().getConfiguration());
                cfg.fontScale = base.getResources().getConfiguration().fontScale * pct / 100f;
                base = base.createConfigurationContext(cfg);
            }
        } catch (Throwable ignored) { }
        super.attachBaseContext(base);
    }

    @Override protected void onStop() {
        super.onStop();
        if (!isChangingConfigurations()) com.fountainpdl.comifountain.security.PinManager.lock();   // leaving the app re-hides galleries
    }

    @Override protected void onCreate(Bundle saved) {
        ThemeHelper.apply(this);
        super.onCreate(saved);
        WindowCompat.setDecorFitsSystemWindows(getWindow(), true);
        binding = ActivityMainBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        setupNav();
        // The bottom bar is visible exactly when no detail/reader page is stacked on top.
        // (popBackStack() is asynchronous, so the count must be read from this listener, never right after the call.)
        getSupportFragmentManager().addOnBackStackChangedListener(this::syncNavVisibility);
        syncNavVisibility();
        getOnBackPressedDispatcher().addCallback(this, new androidx.activity.OnBackPressedCallback(true) {
            @Override public void handleOnBackPressed() {
                FragmentManager fm = getSupportFragmentManager();
                if (fm.getBackStackEntryCount() > 0) { fm.popBackStack(); return; }
                if (binding.bottomNav.getSelectedItemId() != R.id.nav_library) {
                    binding.bottomNav.setSelectedItemId(R.id.nav_library);
                    return;
                }
                if (com.fountainpdl.comifountain.preference.AppPreferences.getInstance(MainActivity.this).isConfirmExit()
                        && System.currentTimeMillis() - lastBack > 2000) {
                    lastBack = System.currentTimeMillis();
                    com.fountainpdl.comifountain.ui.common.ToastManager.show(MainActivity.this, "Press back again to exit");
                    return;
                }
                setEnabled(false);
                getOnBackPressedDispatcher().onBackPressed();
            }
        });
        applyNavLabels();
        if (saved == null) {
            String start = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(this).getStartTab();
            int id = "updates".equals(start) ? R.id.nav_updates : "history".equals(start) ? R.id.nav_history
                   : ("sources".equals(start) || "search".equals(start)) ? R.id.nav_sources : R.id.nav_library;
            binding.bottomNav.setSelectedItemId(id);   // also shows the matching fragment
            autoUpdateLibrary();
        }
    }

    /** At most every 6 hours, refresh all library titles in the background. */
    private void autoUpdateLibrary() {
        com.fountainpdl.comifountain.preference.AppPreferences prefs =
            com.fountainpdl.comifountain.preference.AppPreferences.getInstance(this);
        if (!prefs.isAutoUpdate()) return;
        android.content.SharedPreferences sp = getSharedPreferences("cf_meta", MODE_PRIVATE);
        long last = sp.getLong("last_library_update", 0);
        if (System.currentTimeMillis() - last < prefs.getUpdateInterval() * 60L * 60 * 1000) return;
        sp.edit().putLong("last_library_update", System.currentTimeMillis()).apply();
        // run well after launch so start-up and the first screens stay fast
        new android.os.Handler(android.os.Looper.getMainLooper()).postDelayed(() ->
            new com.fountainpdl.comifountain.search.LibraryUpdater(this,
                ((ComiFountainApp) getApplication()).getRepository()).run(null), 20_000);
    }

    private long lastBack = 0;

    private void applyNavLabels() {
        String m = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(this).getNavLabels();
        binding.bottomNav.setLabelVisibilityMode("unlabeled".equals(m)
            ? com.google.android.material.navigation.NavigationBarView.LABEL_VISIBILITY_UNLABELED
            : "selected".equals(m) ? com.google.android.material.navigation.NavigationBarView.LABEL_VISIBILITY_SELECTED
            : com.google.android.material.navigation.NavigationBarView.LABEL_VISIBILITY_LABELED);
    }

    private void setupNav() {
        binding.bottomNav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == R.id.nav_library)  { showFragment(TAG_LIBRARY);  return true; }
            if (id == R.id.nav_sources)  { showFragment(TAG_SOURCES);  return true; }
            if (id == R.id.nav_updates)  { showFragment(TAG_UPDATES);  return true; }
            if (id == R.id.nav_history)  { showFragment(TAG_HISTORY);  return true; }
            if (id == R.id.nav_more)     { showFragment(TAG_MORE);     return true; }
            return false;
        });
    }

    @Override public boolean dispatchKeyEvent(android.view.KeyEvent e) {
        int k = e.getKeyCode();
        if ((k == android.view.KeyEvent.KEYCODE_VOLUME_UP || k == android.view.KeyEvent.KEYCODE_VOLUME_DOWN)
                && e.getAction() == android.view.KeyEvent.ACTION_DOWN) {
            Fragment f = getSupportFragmentManager().findFragmentById(R.id.fragment_container);
            if (f instanceof com.fountainpdl.comifountain.ui.reader.ReaderFragment
                    && ((com.fountainpdl.comifountain.ui.reader.ReaderFragment) f).onVolumeKey(k == android.view.KeyEvent.KEYCODE_VOLUME_UP))
                return true;
        }
        return super.dispatchKeyEvent(e);
    }

    private void syncNavVisibility() {
        boolean stacked = getSupportFragmentManager().getBackStackEntryCount() > 0;
        binding.bottomNav.setVisibility(stacked ? View.GONE : View.VISIBLE);
        if (!stacked) showSystemBars();
    }

    public void showFragment(String tag) {
        FragmentManager fm = getSupportFragmentManager();
        // clear stacked pages first, synchronously, so they cannot be restored on top of the new tab
        fm.popBackStackImmediate(null, FragmentManager.POP_BACK_STACK_INCLUSIVE);
        Fragment f = fm.findFragmentByTag(tag);
        if (f == null) f = make(tag);
        fm.beginTransaction().replace(R.id.fragment_container, f, tag).commit();
        syncNavVisibility();
    }

    public void pushFragment(Fragment f, String tag) {
        getSupportFragmentManager().beginTransaction()
            .replace(R.id.fragment_container, f, tag)
            .addToBackStack(tag).commit();
    }

    private Fragment make(String tag) {
        switch (tag) {
            case TAG_LIBRARY:  return new LibraryFragment();
            case TAG_SEARCH:   return new SearchFragment();
            case TAG_SOURCES:  return new SourcesFragment();
            case TAG_UPDATES:  return com.fountainpdl.comifountain.ui.updates.RecentsFragment.of(false);
            case TAG_HISTORY:  return com.fountainpdl.comifountain.ui.updates.RecentsFragment.of(true);
            case TAG_MORE:     return new com.fountainpdl.comifountain.ui.more.MoreFragment();
            case TAG_SETTINGS: return new SettingsFragment();
            default:           return new LibraryFragment();
        }
    }

    public void hideSystemBars() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R) {
            getWindow().getInsetsController().hide(
                android.view.WindowInsets.Type.statusBars() |
                android.view.WindowInsets.Type.navigationBars());
            getWindow().getInsetsController().setSystemBarsBehavior(
                WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        }
    }

    public void showSystemBars() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R)
            getWindow().getInsetsController().show(
                android.view.WindowInsets.Type.statusBars() |
                android.view.WindowInsets.Type.navigationBars());
    }
}
CF_EOF_1
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/MangaRepository.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/MangaRepository.java' <<'CF_EOF_2'
package com.fountainpdl.comifountain.data;

import android.content.Context;
import androidx.lifecycle.LiveData;
import com.fountainpdl.comifountain.data.db.*;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.util.ChapterKey;
import com.fountainpdl.comifountain.util.TitleMatcher;
import com.google.gson.Gson;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * The only write path to Room.
 *
 * Rules that keep user data safe:
 *  - never use REPLACE for manga/chapters (it deletes the row first and the foreign keys cascade, which wiped
 *    read state, bookmarks, downloads and history on every re-fetch); insert-if-missing, then update metadata only;
 *  - read state belongs to the merged (unified) chapter, so it is shared by every source that carries it.
 */
public class MangaRepository {

    private final AppDatabase     db;
    private final MangaDao        mangaDao;
    private final ChapterDao      chapterDao;
    private final CategoryDao     categoryDao;
    private final HistoryDao      historyDao;
    private final MangaSourceDao  mangaSourceDao;
    private final ChapterSourceDao chapterSourceDao;
    private final ExecutorService exec = Executors.newFixedThreadPool(4);
    private static final Gson GSON = new Gson();

    public MangaRepository(Context context) {
        db               = AppDatabase.getInstance(context);
        mangaDao         = db.mangaDao();
        chapterDao       = db.chapterDao();
        categoryDao      = db.categoryDao();
        historyDao       = db.historyDao();
        mangaSourceDao   = db.mangaSourceDao();
        chapterSourceDao = db.chapterSourceDao();
    }

    /** Runs work on the repository's background pool. */
    public void run(Runnable r) { exec.execute(r); }

    // ── Library ───────────────────────────────────────────────────────────────

    public LiveData<List<Manga>> getLibraryManga()                      { return mangaDao.getLibraryManga(); }
    public LiveData<List<Manga>> getLibraryMangaByCategory(String cat) { return mangaDao.getLibraryByCategory(cat); }
    public LiveData<List<Manga>> getLibraryByType(String type)         { return mangaDao.getLibraryByType(type); }
    public LiveData<List<Manga>> getMangaWithUpdates()                  { return mangaDao.getMangaWithUpdates(); }
    public LiveData<Integer>     getUpdatesBadgeCount()                 { return mangaDao.getUpdatesBadgeCount(); }
    public LiveData<Manga>       observeManga(String id)                { return mangaDao.observeMangaById(id); }

    /** Blocking — call off the main thread. */
    public Manga getMangaBlocking(String id)        { return mangaDao.getMangaById(id); }
    public List<Manga> getLibraryBlocking()         { return mangaDao.getLibraryMangaSync(); }

    /**
     * Save manga from the network. Inserts the row if it is new; otherwise only refreshes metadata, so the
     * library flag, categories, progress and (via the cascade) chapters/history are never touched.
     */
    public void saveManga(Manga m) { exec.execute(() -> upsertMangaBlocking(m)); }

    public void saveMangaList(List<Manga> list) {
        exec.execute(() -> { for (Manga m : list) upsertMangaBlocking(m); });
    }

    /** Blocking upsert used by the repository and by callers that must have the row before inserting chapters. */
    public void upsertMangaBlocking(Manga m) {
        if (m == null || m.id == null || m.id.isEmpty()) return;
        db.runInTransaction(() -> {
            Manga existing = mangaDao.getMangaById(m.id);
            if (existing == null) {
                if (m.titleKey == null && m.title != null) m.titleKey = TitleMatcher.key(m.title);
                mangaDao.insertIgnore(m);
            } else {
                mergeMeta(existing, m);
            }
            return null;
        });
    }

    /** Fill gaps from the new data; unified titles never let a later source overwrite what is already known. */
    private void mergeMeta(Manga existing, Manga in) {
        boolean unified = existing.isUnified();
        String title  = pick(existing.title,       in.title,       !unified);
        String cover  = pick(existing.cover,       in.cover,       !unified);
        String desc   = pick(existing.description, in.description, !unified);
        String author = pick(existing.author,      in.author,      !unified);
        String status = pick(existing.status,      in.status,      !unified);
        String url    = pick(existing.url,         in.url,         !unified);
        List<String> genres = (existing.genres == null || existing.genres.isEmpty()
                               || (!unified && in.genres != null && !in.genres.isEmpty())) && in.genres != null
            ? in.genres : existing.genres;
        String sid  = unified ? existing.sourceId   : (in.sourceId   != null ? in.sourceId   : existing.sourceId);
        String sname = unified ? existing.sourceName : (in.sourceName != null ? in.sourceName : existing.sourceName);
        mangaDao.updateMeta(existing.id, title, cover, desc, author, genres, status, url, sid, sname);
    }

    private static String pick(String old, String incoming, boolean preferIncoming) {
        boolean oldEmpty = old == null || old.isEmpty() || "unknown".equalsIgnoreCase(old);
        boolean inEmpty  = incoming == null || incoming.isEmpty();
        if (inEmpty) return old;
        if (oldEmpty || preferIncoming) return incoming;
        return old;
    }

    public void updateManga(Manga m) { exec.execute(() -> mangaDao.updateManga(m)); }

    // ── Unified titles (one entry, many sources) ──────────────────────────────

    /**
     * Finds or creates the unified title for these hits and attaches every hit as a source.
     * The same work reached through different sources or spellings resolves to the same id, which is
     * what keeps the library free of duplicates. Blocking — call off the main thread.
     */
    public String ensureUnified(String title, String contentType, String cover, List<SourceHit> hits) {
        if (hits == null || hits.isEmpty()) throw new IllegalArgumentException("no sources for " + title);
        final String type = contentType == null || contentType.isEmpty() ? "manga" : contentType;
        return db.runInTransaction(() -> {
            java.util.LinkedHashSet<String> names = new java.util.LinkedHashSet<>();
            names.add(title);
            for (SourceHit h : hits) { if (h.title != null) names.add(h.title); if (h.altTitles != null) names.addAll(h.altTitles); }
            String id = null;
            for (Manga c : mangaDao.getUnifiedTitles()) {
                String ct = c.contentType == null || c.contentType.isEmpty() ? "manga" : c.contentType;
                if (!ct.equals(type)) continue;
                java.util.List<String> theirs = c.altTitleListOrEmpty();
                theirs.add(c.title);
                if (TitleMatcher.anyMatch(names, theirs)) { id = c.id; break; }
            }
            if (id == null) id = TitleMatcher.unifiedId(title, type);

            if (mangaDao.getMangaById(id) == null) {
                SourceHit first = hits.get(0);
                Manga m = new Manga(id, title, cover, first.sourceId, first.sourceName);
                m.titleKey = TitleMatcher.key(title);
                m.contentType = type;
                m.url = first.url;
                mangaDao.insertIgnore(m);
            } else {
                Manga ex = mangaDao.getMangaById(id);
                if ((ex.cover == null || ex.cover.isEmpty()) && cover != null) {
                    mangaDao.updateMeta(ex.id, ex.title, cover, ex.description, ex.author,
                        ex.genres, ex.status, ex.url, ex.sourceId, ex.sourceName);
                }
            }
            int priority = mangaSourceDao.getForManga(id).size();
            for (SourceHit h : hits) attachSource(id, h, priority++);
            mergeAltTitles(id, names);
            return id;
        });
    }

    /** Adds names to a title's alternative-name list (never the title itself, never duplicates). Blocking. */
    public void mergeAltTitles(String mangaId, java.util.Collection<String> extra) {
        Manga m = mangaDao.getMangaById(mangaId);
        if (m == null || extra == null) return;
        java.util.LinkedHashSet<String> all = new java.util.LinkedHashSet<>(m.altTitleListOrEmpty());
        for (String n : extra) {
            if (n == null) continue;
            n = n.trim();
            if (n.isEmpty() || n.equalsIgnoreCase(m.title)) continue;
            if (all.size() < 30) all.add(n);
        }
        String joined = android.text.TextUtils.join("\n", all);
        if (!joined.equals(m.altTitles == null ? "" : m.altTitles)) mangaDao.setAltTitles(mangaId, joined);
    }

    /** Adds (or refreshes) one source of a title. Blocking. */
    public void attachSource(String mangaId, SourceHit h, int priority) {
        if (h == null || h.sourceId == null) return;
        MangaSource ms = new MangaSource();
        ms.mangaId = mangaId; ms.sourceId = h.sourceId;
        ms.rawId = h.rawId; ms.url = h.url; ms.sourceTitle = h.title; ms.cover = h.cover;
        ms.priority = priority;
        if (mangaSourceDao.insertIgnore(ms) == -1L)
            mangaSourceDao.updateInfo(mangaId, h.sourceId, h.rawId, h.url, h.title, h.cover);
    }

    public List<MangaSource> getSourcesBlocking(String mangaId) { return mangaSourceDao.getForManga(mangaId); }
    public LiveData<List<MangaSource>> observeSources(String mangaId) { return mangaSourceDao.observeForManga(mangaId); }
    public void markSourceFailed(String mangaId, String sourceId) {
        mangaSourceDao.markFailed(mangaId, sourceId, System.currentTimeMillis());
    }
    public void setPreferredSource(String mangaId, String sourceIdOrNull) {
        exec.execute(() -> mangaDao.setPreferredSource(mangaId, sourceIdOrNull));
    }

    public List<ChapterSource> getChapterSourcesBlocking(String chapterId) {
        return chapterSourceDao.getForChapter(chapterId);
    }
    public LiveData<List<ChapterSourceCount>> observeChapterSourceCounts(String mangaId) {
        return chapterSourceDao.observeCounts(mangaId);
    }
    public Chapter getChapterBlocking(String chapterId) { return chapterDao.getChapterById(chapterId); }
    public List<Chapter> getChaptersBlocking(String mangaId) { return chapterDao.getChaptersForMangaSync(mangaId); }

    // ── Library management ────────────────────────────────────────────────────

    public void addToLibrary(String id) {
        exec.execute(() -> mangaDao.addToLibrary(id, System.currentTimeMillis()));
    }
    public void removeFromLibrary(String id) {
        exec.execute(() -> mangaDao.removeFromLibrary(id));
    }
    public void checkIsInLibrary(String id, Callback<Boolean> cb) {
        exec.execute(() -> cb.onResult(mangaDao.isInLibrary(id)));
    }
    public void updateLastRead(String id) {
        exec.execute(() -> mangaDao.updateLastRead(id, System.currentTimeMillis()));
    }
    public void updateCategories(String id, List<String> cats) {
        exec.execute(() -> mangaDao.updateCategories(id, GSON.toJson(cats)));
    }

    // ── Chapters ──────────────────────────────────────────────────────────────

    public LiveData<List<Chapter>> getChaptersForManga(String id) {
        return chapterDao.getChaptersForManga(id);
    }

    /** Chapters of a title, optionally only those a given source carries. */
    public LiveData<List<Chapter>> getChapters(String mangaId, String sourceIdOrNull) {
        return sourceIdOrNull == null
            ? chapterDao.getChaptersForManga(mangaId)
            : chapterDao.getChaptersFromSource(mangaId, sourceIdOrNull);
    }

    /**
     * Merge one source's chapter list into the title. Chapters with the same number from different sources
     * become ONE chapter row (read state shared) with one chapter_sources row per source. Existing rows keep
     * is_read / bookmark / download / page progress. Blocking.
     */
    public void syncChapters(String mangaId, String sourceId, List<Chapter> fromSource) {
        db.runInTransaction(() -> {
            boolean unified = mangaId.startsWith(Manga.UNIFIED_PREFIX);
            Set<String> seen = new HashSet<>();
            for (Chapter c : fromSource) {
                String cid = unified ? mangaId + "#" + ChapterKey.of(c) : c.id;
                Chapter ex = chapterDao.getChapterById(cid);
                if (ex == null) {
                    Chapter nc = new Chapter(cid, mangaId, sourceId, c.title, c.number, c.date);
                    nc.index = c.index;
                    chapterDao.insertIgnore(nc);
                } else {
                    String title  = (ex.title == null || ex.title.isEmpty()) ? c.title : ex.title;
                    float  number = ex.number > 0f ? ex.number : c.number;
                    chapterDao.updateMeta(cid, title, number, Math.max(ex.date, c.date));
                }
                if (!seen.add(cid)) continue; // same number twice in one source: first one wins
                ChapterSource cs = new ChapterSource(cid, sourceId, c.getRawId(), c.title, c.date);
                if (chapterSourceDao.insertIgnore(cs) == -1L)
                    chapterSourceDao.update(cid, sourceId, c.getRawId(), c.title, c.date);
            }
            mangaSourceDao.updateSync(mangaId, sourceId, seen.size(), System.currentTimeMillis(), false);
            syncChapterStats(mangaId);
            return null;
        });
    }

    /** Kept for older call sites; same merge rules. */
    public void saveChapters(List<Chapter> chapters) {
        if (chapters == null || chapters.isEmpty()) return;
        exec.execute(() -> syncChapters(chapters.get(0).mangaId, chapters.get(0).sourceId, chapters));
    }

    public void getFirstUnreadChapter(String id, Callback<Chapter> cb) {
        exec.execute(() -> cb.onResult(chapterDao.getFirstUnreadChapter(id)));
    }
    public void getResumeChapter(String id, Callback<Chapter> cb) {
        exec.execute(() -> {
            Chapter c = chapterDao.getResumeChapter(id);
            if (c == null) c = chapterDao.getFirstUnreadChapter(id);
            cb.onResult(c);
        });
    }

    // ── Read state ────────────────────────────────────────────────────────────

    public void markChapterRead(String chapId, String mangaId) {
        exec.execute(() -> { chapterDao.markRead(chapId); syncChapterStats(mangaId); });
    }
    public void markChapterUnread(String chapId, String mangaId) {
        exec.execute(() -> { chapterDao.markUnread(chapId); syncChapterStats(mangaId); });
    }
    public void markPreviousRead(String mangaId, float number) {
        exec.execute(() -> { chapterDao.markPreviousRead(mangaId, number); syncChapterStats(mangaId); });
    }
    public void markAllRead(String mangaId) {
        exec.execute(() -> { chapterDao.markAllRead(mangaId); syncChapterStats(mangaId); });
    }
    public void markAllUnread(String mangaId) {
        exec.execute(() -> { chapterDao.markAllUnread(mangaId); syncChapterStats(mangaId); });
    }
    public void updateProgress(String chapId, int page, int total) {
        exec.execute(() -> chapterDao.updateProgress(chapId, page, total));
    }
    public void updateLastPageRead(String chapId, int page) {
        exec.execute(() -> chapterDao.updateLastPageRead(chapId, page));
    }

    // ── Bookmarks ─────────────────────────────────────────────────────────────

    public void setBookmark(String chapId, boolean b) {
        exec.execute(() -> chapterDao.setBookmark(chapId, b));
    }
    public LiveData<List<Chapter>> getBookmarkedChapters(String id) {
        return chapterDao.getBookmarkedChapters(id);
    }

    // ── Downloads ─────────────────────────────────────────────────────────────

    public androidx.lifecycle.LiveData<java.util.List<com.fountainpdl.comifountain.data.model.DownloadedChapter>> observeDownloaded() {
        return chapterDao.observeDownloaded();
    }
    public void markDownloaded(String chapId, String path) {
        exec.execute(() -> chapterDao.markDownloaded(chapId, System.currentTimeMillis(), path));
    }
    public void clearDownload(String chapId) {
        exec.execute(() -> chapterDao.clearDownload(chapId));
    }

    // ── Categories ────────────────────────────────────────────────────────────

    public LiveData<List<Category>> getCategories() { return categoryDao.getAll(); }
    public void addCategory(String name) {
        exec.execute(() -> {
            int pos = categoryDao.count();
            categoryDao.insert(new Category(name, pos));
        });
    }
    public void deleteCategory(Category c) {
        exec.execute(() -> {
            categoryDao.delete(c);
            for (Manga m : mangaDao.getLibraryMangaSync()) {       // drop the name from titles that carried it
                if (m.categories != null && m.categories.remove(c.name)) mangaDao.updateCategories(m.id, GSON.toJson(m.categories));
            }
        });
    }
    public void renameCategory(Category c, String newName) {
        exec.execute(() -> {
            String old = c.name;
            c.name = newName;
            categoryDao.update(c);
            for (Manga m : mangaDao.getLibraryMangaSync()) {
                if (m.categories != null && m.categories.contains(old)) {
                    m.categories.set(m.categories.indexOf(old), newName);
                    mangaDao.updateCategories(m.id, GSON.toJson(m.categories));
                }
            }
        });
    }
    /** Swaps a category with its neighbour (direction -1 = up, +1 = down). */
    public void moveCategory(List<Category> all, int index, int direction) {
        int j = index + direction;
        if (j < 0 || j >= all.size()) return;
        Category a = all.get(index), b = all.get(j);
        exec.execute(() -> { categoryDao.updatePosition(a.id, j); categoryDao.updatePosition(b.id, index); });
    }

    // ── History ───────────────────────────────────────────────────────────────

    public LiveData<List<HistoryEntry>> getRecentHistory() { return historyDao.getRecent(); }
    public void recordHistory(String mangaId, String chapterId) {
        exec.execute(() -> historyDao.insert(new HistoryEntry(mangaId, chapterId)));
    }
    public LiveData<List<com.fountainpdl.comifountain.data.model.HistoryItem>> getHistoryItems() { return historyDao.getRecentItems(); }
    public void deleteHistory(int id) { exec.execute(() -> historyDao.deleteById(id)); }
    public LiveData<List<com.fountainpdl.comifountain.data.model.UpdateItem>> observeRecentUpdates() { return chapterDao.observeRecentUpdates(); }
    public void clearHistory()                     { exec.execute(historyDao::clearAll); }
    public void clearHistoryForManga(String id)    { exec.execute(() -> historyDao.clearForManga(id)); }

    // ── Search ────────────────────────────────────────────────────────────────

    public LiveData<List<Manga>> searchLibrary(String q) { return mangaDao.searchLibrary(q); }

    // ── Internal ─────────────────────────────────────────────────────────────

    private void syncChapterStats(String mangaId) {
        int    total   = chapterDao.getTotalCount(mangaId);
        int    unread  = chapterDao.getUnreadCount(mangaId);
        List<Chapter> chapters = chapterDao.getChaptersForMangaSync(mangaId);
        long   latest  = 0;
        for (Chapter c : chapters) if (c.date > latest) latest = c.date;
        mangaDao.updateChapterStats(mangaId, total, unread, latest);
    }

    public interface Callback<T> { void onResult(T result); }
}
CF_EOF_2
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/db/ChapterDao.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/db/ChapterDao.java' <<'CF_EOF_3'
package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.UpdateItem;
import java.util.List;

@Dao
public interface ChapterDao {

    /** REPLACE wipes read state/bookmarks/downloads and cascades into history; only the backup restore uses it. */
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insertChapter(Chapter c);
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insertChapters(List<Chapter> list);

    @Insert(onConflict = OnConflictStrategy.IGNORE) long insertIgnore(Chapter c);

    @Query("UPDATE chapters SET title = :title, number = :number, date = :date WHERE id = :id")
    void updateMeta(String id, String title, float number, long date);

    @Query("SELECT c.* FROM chapters c INNER JOIN chapter_sources s ON s.chapter_id = c.id " +
           "WHERE c.manga_id = :mangaId AND s.source_id = :sourceId ORDER BY c.number DESC")
    LiveData<List<Chapter>> getChaptersFromSource(String mangaId, String sourceId);
    @Update void updateChapter(Chapter c);
    @Delete void deleteChapter(Chapter c);

    @Query("DELETE FROM chapters WHERE manga_id = :mangaId")
    void deleteChaptersForManga(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId ORDER BY number DESC")
    LiveData<List<Chapter>> getChaptersForManga(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId ORDER BY number DESC")
    List<Chapter> getChaptersForMangaSync(String mangaId);

    @Query("SELECT * FROM chapters WHERE id = :id LIMIT 1")
    Chapter getChapterById(String id);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND is_read = 0 ORDER BY number ASC LIMIT 1")
    Chapter getFirstUnreadChapter(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND is_read = 0 AND last_page_read > 0 ORDER BY number DESC LIMIT 1")
    Chapter getResumeChapter(String mangaId);

    @Query("UPDATE chapters SET is_read = 1 WHERE id = :id")   void markRead(String id);
    @Query("UPDATE chapters SET is_read = 0 WHERE id = :id")   void markUnread(String id);
    @Query("UPDATE chapters SET is_read = 1 WHERE manga_id = :mangaId AND number < :number") void markPreviousRead(String mangaId, float number);
    @Query("UPDATE chapters SET is_read = 1 WHERE manga_id = :mangaId") void markAllRead(String mangaId);
    @Query("UPDATE chapters SET is_read = 0 WHERE manga_id = :mangaId") void markAllUnread(String mangaId);

    @Query("UPDATE chapters SET last_page_read = :page WHERE id = :id")
    void updateLastPageRead(String id, int page);

    @Query("UPDATE chapters SET last_page_read = :page, page_count = :total WHERE id = :id")
    void updateProgress(String id, int page, int total);

    @Query("UPDATE chapters SET bookmarked = :b WHERE id = :id")
    void setBookmark(String id, boolean b);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND bookmarked = 1 ORDER BY number DESC")
    LiveData<List<Chapter>> getBookmarkedChapters(String mangaId);

    @Query("UPDATE chapters SET downloaded_date = :ts, download_path = :path WHERE id = :id")
    void markDownloaded(String id, long ts, String path);

    @Query("UPDATE chapters SET downloaded_date = 0, download_path = NULL WHERE id = :id")
    void clearDownload(String id);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND downloaded_date > 0")
    List<Chapter> getDownloadedChapters(String mangaId);

    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId")             int getTotalCount(String mangaId);
    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId AND is_read = 0") int getUnreadCount(String mangaId);
    @Query("SELECT chapters.*, manga.title AS manga_title, manga.cover AS manga_cover, manga.content_type AS content_type FROM chapters JOIN manga ON manga.id = chapters.manga_id " +
           "WHERE manga.in_library = 1 AND chapters.date > 0 ORDER BY chapters.date DESC, chapters.number DESC LIMIT 300")
    LiveData<List<UpdateItem>> observeRecentUpdates();

    @Query("SELECT chapters.*, manga.title AS manga_title, manga.content_type AS content_type FROM chapters JOIN manga ON manga.id = chapters.manga_id "
         + "WHERE chapters.downloaded_date > 0 ORDER BY manga.title COLLATE NOCASE, chapters.number")
    androidx.lifecycle.LiveData<List<com.fountainpdl.comifountain.data.model.DownloadedChapter>> observeDownloaded();

    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId AND downloaded_date > 0") int getDownloadedCount(String mangaId);

    @Query("SELECT COUNT(*) FROM chapters c JOIN manga m ON m.id = c.manga_id WHERE m.in_library = 1 AND COALESCE(m.content_type,'manga') = :type")
    int countLibraryChapters(String type);
    @Query("SELECT COUNT(*) FROM chapters c JOIN manga m ON m.id = c.manga_id WHERE m.in_library = 1 AND c.is_read = 1 AND COALESCE(m.content_type,'manga') = :type")
    int countReadChapters(String type);
    @Query("SELECT COUNT(*) FROM chapters c JOIN manga m ON m.id = c.manga_id WHERE c.downloaded_date > 0 AND COALESCE(m.content_type,'manga') = :type")
    int countDownloaded(String type);
    @Query("SELECT c.download_path FROM chapters c JOIN manga m ON m.id = c.manga_id WHERE c.downloaded_date > 0 AND c.download_path IS NOT NULL AND COALESCE(m.content_type,'manga') = :type")
    List<String> downloadPaths(String type);
    @Query("SELECT date FROM chapters WHERE manga_id = :mangaId AND date > 0 ORDER BY date DESC LIMIT 8")
    List<Long> recentDates(String mangaId);
}
CF_EOF_3
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/db/HistoryDao.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/db/HistoryDao.java' <<'CF_EOF_4'
package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.HistoryEntry;
import java.util.List;

@Dao
public interface HistoryDao {
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insert(HistoryEntry h);
    @Query("DELETE FROM history WHERE manga_id = :mangaId") void clearForManga(String mangaId);
    @Query("DELETE FROM history") void clearAll();
    @Query("SELECT * FROM history ORDER BY read_at DESC LIMIT 200")
    LiveData<List<HistoryEntry>> getRecent();
    @Query("SELECT h.*, m.title AS manga_title, m.cover AS manga_cover, m.content_type AS content_type, c.title AS chapter_title, c.number AS chapter_number " +
           "FROM history h JOIN manga m ON m.id = h.manga_id JOIN chapters c ON c.id = h.chapter_id " +
           "WHERE h.read_at = (SELECT MAX(read_at) FROM history WHERE manga_id = h.manga_id) " +
           "GROUP BY h.manga_id ORDER BY h.read_at DESC LIMIT 200")
    LiveData<List<com.fountainpdl.comifountain.data.model.HistoryItem>> getRecentItems();
    @Query("DELETE FROM history WHERE id = :id") void deleteById(int id);
    @Query("SELECT * FROM history WHERE manga_id = :mangaId ORDER BY read_at DESC")
    List<HistoryEntry> getForManga(String mangaId);
    @Query("SELECT * FROM history WHERE chapter_id = :chapterId ORDER BY read_at DESC LIMIT 1")
    HistoryEntry getForChapter(String chapterId);

    @Query("SELECT COUNT(*) FROM history h JOIN manga m ON m.id = h.manga_id WHERE COALESCE(m.content_type,'manga') = :type")
    int countByType(String type);
    @Query("SELECT COUNT(DISTINCT date(h.read_at / 1000, 'unixepoch', 'localtime')) FROM history h JOIN manga m ON m.id = h.manga_id WHERE COALESCE(m.content_type,'manga') = :type")
    int readingDaysByType(String type);
}
CF_EOF_4
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/db/MangaDao.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/db/MangaDao.java' <<'CF_EOF_5'
package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.Manga;
import java.util.List;

@Dao
public interface MangaDao {

    /**
     * REPLACE deletes the old row first, and the foreign keys (chapters, history, sources) are ON DELETE CASCADE,
     * so it wipes read state. Only the backup restore uses these two; everything else must use insertIgnore + updateMeta.
     */
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insertManga(Manga m);
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insertAll(List<Manga> list);

    @Insert(onConflict = OnConflictStrategy.IGNORE) long insertIgnore(Manga m);

    @Query("UPDATE manga SET title = :title, cover = :cover, description = :description, author = :author, " +
           "genres = :genres, status = :status, url = :url, source_id = :sourceId, source_name = :sourceName WHERE id = :id")
    void updateMeta(String id, String title, String cover, String description, String author,
                    java.util.List<String> genres, String status, String url, String sourceId, String sourceName);

    @Query("UPDATE manga SET alt_titles = :alts WHERE id = :id")
    void setAltTitles(String id, String alts);

    @Query("SELECT * FROM manga WHERE in_library = 1 AND COALESCE(content_type, 'manga') = :type ORDER BY last_read DESC")
    LiveData<List<Manga>> getLibraryByType(String type);

    @Query("SELECT * FROM manga WHERE id LIKE 't:%'")
    List<Manga> getUnifiedTitles();

    @Query("UPDATE manga SET preferred_source = :sourceId WHERE id = :id")
    void setPreferredSource(String id, String sourceId);
    @Update void updateManga(Manga m);
    @Delete void deleteManga(Manga m);

    @Query("DELETE FROM manga WHERE id = :id")
    void deleteMangaById(String id);

    @Query("SELECT * FROM manga WHERE in_library = 1 ORDER BY last_read DESC")
    LiveData<List<Manga>> getLibraryManga();

    @Query("SELECT * FROM manga WHERE in_library = 1 AND categories LIKE '%' || :cat || '%' ORDER BY last_read DESC")
    LiveData<List<Manga>> getLibraryByCategory(String cat);

    @Query("SELECT * FROM manga WHERE in_library = 1 AND unread_count > 0 ORDER BY last_chapter_date DESC")
    LiveData<List<Manga>> getMangaWithUpdates();

    @Query("SELECT * FROM manga WHERE id = :id LIMIT 1")
    Manga getMangaById(String id);

    @Query("SELECT * FROM manga WHERE id = :id LIMIT 1")
    LiveData<Manga> observeMangaById(String id);

    @Query("SELECT in_library FROM manga WHERE id = :id LIMIT 1")
    boolean isInLibrary(String id);

    @Query("SELECT * FROM manga WHERE source_id = :sourceId AND in_library = 1")
    List<Manga> getMangaBySource(String sourceId);

    @Query("UPDATE manga SET in_library = 1, added_date = :ts WHERE id = :id")
    void addToLibrary(String id, long ts);

    @Query("UPDATE manga SET in_library = 0 WHERE id = :id")
    void removeFromLibrary(String id);

    @Query("UPDATE manga SET last_read = :ts WHERE id = :id")
    void updateLastRead(String id, long ts);

    @Query("UPDATE manga SET chapter_count = :total, unread_count = :unread, last_chapter_date = :latestDate WHERE id = :id")
    void updateChapterStats(String id, int total, int unread, long latestDate);

    @Query("UPDATE manga SET categories = :json WHERE id = :id")
    void updateCategories(String id, String json);

    @Query("SELECT * FROM manga WHERE in_library = 1 AND title LIKE '%' || :q || '%' ORDER BY title ASC")
    LiveData<List<Manga>> searchLibrary(String q);

    @Query("SELECT COUNT(*) FROM manga WHERE in_library = 1")
    int getLibraryCount();

    @Query("SELECT COUNT(*) FROM manga WHERE in_library = 1 AND unread_count > 0")

    LiveData<Integer> getUpdatesBadgeCount();

    @Query("SELECT * FROM manga WHERE in_library = 1 ORDER BY last_read DESC")
    List<Manga> getLibraryMangaSync();

    @Query("SELECT COUNT(*) FROM manga WHERE in_library = 1 AND COALESCE(content_type, 'manga') = :type")
    int countLibraryByType(String type);

    @Query("SELECT COUNT(*) FROM manga WHERE in_library = 1 AND unread_count > 0 AND COALESCE(content_type, 'manga') = :type")
    int countUnreadTitlesByType(String type);
}
CF_EOF_5
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/model/DownloadedChapter.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/model/DownloadedChapter.java' <<'CF_EOF_6'
package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** A downloaded chapter together with its title's name (query result, not a table). */
public class DownloadedChapter {
    @Embedded public Chapter chapter;
    @ColumnInfo(name = "manga_title") public String mangaTitle;
    @ColumnInfo(name = "content_type") public String contentType;
}
CF_EOF_6
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/model/HistoryItem.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/model/HistoryItem.java' <<'CF_EOF_7'
package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** Latest read chapter of a title (query result for the History list). */
public class HistoryItem {
    @Embedded public HistoryEntry entry;
    @ColumnInfo(name = "manga_title")     public String mangaTitle;
    @ColumnInfo(name = "manga_cover")     public String mangaCover;
    @ColumnInfo(name = "content_type")     public String contentType;
    @ColumnInfo(name = "chapter_title")   public String chapterTitle;
    @ColumnInfo(name = "chapter_number")  public float  chapterNumber;

    public String chapterName() {
        if (chapterTitle != null && !chapterTitle.isEmpty() && !chapterTitle.equals(String.valueOf(chapterNumber))) return chapterTitle;
        return chapterNumber == (int) chapterNumber ? "Chapter " + (int) chapterNumber : "Chapter " + chapterNumber;
    }
}
CF_EOF_7
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/model/UpdateItem.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/model/UpdateItem.java' <<'CF_EOF_8'
package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** A chapter of a library title plus the title's name/cover (query result for the Updates list). */
public class UpdateItem {
    @Embedded public Chapter chapter;
    @ColumnInfo(name = "manga_title") public String mangaTitle;
    @ColumnInfo(name = "manga_cover") public String mangaCover;
    @ColumnInfo(name = "content_type") public String contentType;
}
CF_EOF_8
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/preference/AppPreferences.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/preference/AppPreferences.java' <<'CF_EOF_9'
package com.fountainpdl.comifountain.preference;

import android.content.Context;
import android.content.SharedPreferences;

public class AppPreferences {
    private static final String PREFS = "comifountain_prefs";
    private static AppPreferences instance;
    private final SharedPreferences p;

    // Theme
    public static final String KEY_THEME           = "theme";           // dark/light/amoled
    public static final String KEY_SUB_THEME       = "sub_theme";       // none/solid/dual-shift/dynamic/material-you
    public static final String KEY_COLOR_PRIMARY   = "color_primary";
    public static final String KEY_COLOR_SECONDARY = "color_secondary";
    public static final String KEY_SHIFT_COLOR1    = "shift_color1";
    public static final String KEY_SHIFT_COLOR2    = "shift_color2";
    public static final String KEY_SHIFT_SPEED     = "shift_speed";
    public static final String KEY_SHIFT_ANGLE     = "shift_angle";
    // Reader
    public static final String KEY_READING_MODE    = "reading_mode";    // ltr/rtl/vertical/webtoon/vertical-gaps
    public static final String KEY_GRAYSCALE       = "grayscale";
    public static final String KEY_INVERT          = "invert_colors";
    public static final String KEY_CROP_BORDERS    = "crop_borders";
    public static final String KEY_BG_COLOR        = "bg_color";
    public static final String KEY_PRELOAD         = "preload_chapter";
    public static final String KEY_KEEP_SCREEN     = "keep_screen_on";
    public static final String KEY_FULLSCREEN      = "fullscreen_reader";
    public static final String KEY_PAGE_ANIM       = "page_animation";
    public static final String KEY_WEBTOON_GAPS    = "webtoon_gaps";
    public static final String KEY_VOLUME_KEYS     = "volume_keys";
    // Library
    public static final String KEY_LIB_DISPLAY     = "lib_display";     // grid/list
    public static final String KEY_LIB_COLS        = "library_columns";
    public static final String KEY_LIB_COMPACT     = "lib_compact";
    public static final String KEY_SHOW_UNREAD     = "show_unread_badge";
    public static final String KEY_SHOW_DOWNLOADED = "show_downloaded_badge";
    // Download
    public static final String KEY_DOWNLOAD_LOCATION = "download_location";
    public static final String KEY_DOWNLOAD_QUALITY  = "download_quality"; // low/medium/high/original
    public static final String KEY_AUTO_DELETE_READ  = "auto_delete_read";
    public static final String KEY_WIFI_ONLY         = "download_wifi_only";
    // Filter / Content
    public static final String KEY_SHOW_18_PLUS    = "show_18_plus";
    public static final String KEY_DEFAULT_SOURCE  = "default_source";
    public static final String KEY_LOCAL_URI       = "local_source_uri";
    public static final String KEY_DISABLED_SOURCES = "disabled_sources";
    // Updates
    public static final String KEY_AUTO_UPDATE     = "auto_update_library";
    public static final String KEY_UPDATE_INTERVAL = "update_interval_hours";
    // Tracking
    public static final String KEY_TRACK_HISTORY   = "track_reading_history";

    private AppPreferences(Context c) {
        p = c.getApplicationContext().getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    public static AppPreferences getInstance(Context c) {
        if (instance == null) synchronized (AppPreferences.class) {
            if (instance == null) instance = new AppPreferences(c);
        }
        return instance;
    }

    // Theme
    public String  getTheme()           { return p.getString(KEY_THEME, "dark"); }
    public String  getSubTheme()        { return p.getString(KEY_SUB_THEME, "solid"); }
    public String  getPrimaryColor()    { return p.getString(KEY_COLOR_PRIMARY, "#9b30ff"); }
    public String  getSecondaryColor()  { return p.getString(KEY_COLOR_SECONDARY, "#e63946"); }
    public String  getShiftColor1()     { return p.getString(KEY_SHIFT_COLOR1, "#9b30ff"); }
    public String  getShiftColor2()     { return p.getString(KEY_SHIFT_COLOR2, "#e63946"); }
    public int     getShiftSpeed()      { return p.getInt(KEY_SHIFT_SPEED, 8); }
    public int     getShiftAngle()      { return p.getInt(KEY_SHIFT_ANGLE, 45); }
    public boolean isLibUnreadOnly()    { return p.getBoolean("lib_unread_only", false); }
    public void    setLibUnreadOnly(boolean v) { p.edit().putBoolean("lib_unread_only", v).apply(); }
    public boolean isIncognito()        { return p.getBoolean("incognito", false); }
    public void    setIncognito(boolean v) { p.edit().putBoolean("incognito", v).apply(); }
    public boolean isDownloadedOnly()   { return p.getBoolean("downloaded_only", false); }
    public void    setDownloadedOnly(boolean v) { p.edit().putBoolean("downloaded_only", v).apply(); }
    public boolean isCustomBrightness() { return p.getBoolean("custom_brightness", false); }
    public void    setCustomBrightness(boolean v) { p.edit().putBoolean("custom_brightness", v).apply(); }
    public int     getBrightness()      { return p.getInt("brightness", 50); }
    public void    setBrightness(int v) { p.edit().putInt("brightness", v).apply(); }
    public int     getImageCacheMb()    { return p.getInt("image_cache_mb", 512); }
    public void    setImageCacheMb(int v) { p.edit().putInt("image_cache_mb", v).apply(); }
    public int     getFontScale()       { return p.getInt("font_scale", 100); }
    public void    setFontScale(int v)  { p.edit().putInt("font_scale", v).apply(); }
    /** none | read | bookmark | download */
    public String  getSwipeLeft()       { return p.getString("chapter_swipe_left", "bookmark"); }
    public String  getSwipeRight()      { return p.getString("chapter_swipe_right", "read"); }
    /** menu | source */
    public String  getChapterLongPress(){ return p.getString("chapter_long_press", "menu"); }
    public void    setSwipeLeft(String v)  { s("chapter_swipe_left", v); }
    public void    setSwipeRight(String v) { s("chapter_swipe_right", v); }
    public void    setChapterLongPress(String v) { s("chapter_long_press", v); }
    public boolean isHideReadChapters() { return p.getBoolean("hide_read_chapters", false); }
    public void    setHideReadChapters(boolean v) { b("hide_read_chapters", v); }
    public boolean isChapterAscending() { return p.getBoolean("chapter_ascending", false); }
    public void    setChapterAscending(boolean v) { b("chapter_ascending", v); }
    // Appearance (v2 theme system)
    /** system | light | dark */
    public String  getThemeMode() {
        String v = p.getString("theme_mode", null);
        if (v != null) return v;
        String old = p.getString(KEY_THEME, "system");
        return "light".equals(old) ? "light" : ("dark".equals(old) || "amoled".equals(old)) ? "dark" : "system";
    }
    public boolean isAmoled()           { return p.contains("amoled") ? p.getBoolean("amoled", false) : "amoled".equals(p.getString(KEY_THEME, "")); }
    /** solid | dual | material-you */
    public String  getAccentStyle() {
        String v = p.getString("accent_style", "solid");
        return "dual-shift".equals(v) ? "dual" : v;
    }
    public String  getAccent()          { return p.getString("accent", "purple"); }
    public String  getAccent2()         { return p.getString("accent2", "red"); }
    public boolean isShiftAnim()        { return p.getBoolean("shift_anim", true); }
    public String  getStartTab()        { return p.getString("start_tab", "library"); }
    /** labeled | selected | unlabeled */
    public String  getNavLabels()       { return p.getString("nav_labels", "labeled"); }
    public int     getCoverRadius()     { return p.getInt("cover_radius", 12); }
    public boolean isTitleOverlay()     { return p.getBoolean("title_overlay", true); }
    public boolean isConfirmExit()      { return p.getBoolean("confirm_exit", false); }
    public boolean isShowPageNumber()   { return p.getBoolean("show_page_number", true); }
    public boolean isInvertTaps()       { return p.getBoolean("invert_taps", false); }
    public boolean isDoubleTapZoom()    { return p.getBoolean("double_tap_zoom", true); }
    public boolean isShowSourceBadge()  { return p.getBoolean("show_source_badge", true); }
    public boolean isShowTypeBadge()    { return p.getBoolean("show_type_badge", true); }
    public String  getLibSort()         { return p.getString("lib_sort", "recent"); }
    public boolean isUpdatesOnlyUnread(){ return p.getBoolean("updates_unread_only", false); }
    // Reader
    public String  getReadingMode()     { return p.getString(KEY_READING_MODE, "rtl"); }
    public boolean isGrayscale()        { return p.getBoolean(KEY_GRAYSCALE, false); }
    public boolean isInvert()           { return p.getBoolean(KEY_INVERT, false); }
    public boolean isCropBorders()      { return p.getBoolean(KEY_CROP_BORDERS, false); }
    /** "black" | "gray" | "white" (older versions stored a hex value). */
    public String  getBgColor() {
        String v = p.getString(KEY_BG_COLOR, "black");
        if ("#FFFFFF".equalsIgnoreCase(v)) return "white";
        if ("#1a1a1a".equalsIgnoreCase(v)) return "gray";
        if (v.startsWith("#")) return "black";
        return v;
    }
    public boolean isPreload()          { return p.getBoolean(KEY_PRELOAD, true); }
    public boolean isKeepScreen()       { return p.getBoolean(KEY_KEEP_SCREEN, true); }
    public boolean isFullscreen()       { return p.getBoolean(KEY_FULLSCREEN, true); }
    public boolean isPageAnim()         { return p.getBoolean(KEY_PAGE_ANIM, true); }
    public boolean isVolumeKeys()       { return p.getBoolean(KEY_VOLUME_KEYS, false); }
    public int     getWebtoonGaps()     { return p.getInt(KEY_WEBTOON_GAPS, 8); }
    // Library
    public String  getLibDisplay()      { return p.getString(KEY_LIB_DISPLAY, "grid"); }
    public int     getLibraryCols()     { return p.getInt(KEY_LIB_COLS, 2); }
    public boolean isLibCompact()       { return p.getBoolean(KEY_LIB_COMPACT, false); }
    public boolean isShowUnread()       { return p.getBoolean(KEY_SHOW_UNREAD, true); }
    public boolean isShowDownloaded()   { return p.getBoolean(KEY_SHOW_DOWNLOADED, true); }
    // Download
    public String  getDownloadLocation(){ return p.getString(KEY_DOWNLOAD_LOCATION, null); }
    public String  getDownloadQuality() { return "saver".equals(p.getString(KEY_DOWNLOAD_QUALITY, "original")) ? "saver" : "original"; }
    public boolean isAutoDeleteRead()   { return p.getBoolean(KEY_AUTO_DELETE_READ, false); }
    public boolean isWifiOnly()         { return p.getBoolean(KEY_WIFI_ONLY, false); }
    // Content
    public boolean isShow18Plus()       { return p.getBoolean(KEY_SHOW_18_PLUS, false); }
    public String  getDefaultSource()   { return p.getString(KEY_DEFAULT_SOURCE, "allanime"); }
    public String  getLocalUri()        { return p.getString(KEY_LOCAL_URI, null); }
    public java.util.Set<String> getDisabledSources() {
        return new java.util.HashSet<>(p.getStringSet(KEY_DISABLED_SOURCES, new java.util.HashSet<>()));
    }
    public void setSourceEnabled(String id, boolean enabled) {
        java.util.Set<String> off = getDisabledSources();
        if (enabled) off.remove(id); else off.add(id);
        p.edit().putStringSet(KEY_DISABLED_SOURCES, off).apply();
    }
    // Updates
    public boolean isAutoUpdate()       { return p.getBoolean(KEY_AUTO_UPDATE, false); }
    public int     getUpdateInterval()  { return p.getInt(KEY_UPDATE_INTERVAL, 12); }
    // Tracking
    public boolean isTrackHistory()     { return p.getBoolean(KEY_TRACK_HISTORY, true); }

    // Setters
    public void setTheme(String v)            { s(KEY_THEME, v); }
    public void setSubTheme(String v)         { s(KEY_SUB_THEME, v); }
    public void setPrimaryColor(String v)     { s(KEY_COLOR_PRIMARY, v); }
    public void setSecondaryColor(String v)   { s(KEY_COLOR_SECONDARY, v); }
    public void setShiftColor1(String v)      { s(KEY_SHIFT_COLOR1, v); }
    public void setShiftColor2(String v)      { s(KEY_SHIFT_COLOR2, v); }
    public void setShiftSpeed(int v)          { p.edit().putInt(KEY_SHIFT_SPEED, v).apply(); }
    public void setShiftAngle(int v)          { p.edit().putInt(KEY_SHIFT_ANGLE, v).apply(); }
    public void setReadingMode(String v)      { s(KEY_READING_MODE, v); }
    public void setKeepScreen(boolean v)      { b(KEY_KEEP_SCREEN, v); }
    public void setPageAnim(boolean v)        { b(KEY_PAGE_ANIM, v); }
    public void setVolumeKeys(boolean v)      { b(KEY_VOLUME_KEYS, v); }
    public void setShowUnread(boolean v)      { b(KEY_SHOW_UNREAD, v); }
    public void setShowDownloaded(boolean v)  { b(KEY_SHOW_DOWNLOADED, v); }
    public void setGrayscale(boolean v)       { b(KEY_GRAYSCALE, v); }
    public void setInvert(boolean v)          { b(KEY_INVERT, v); }
    public void setCropBorders(boolean v)     { b(KEY_CROP_BORDERS, v); }
    public void setBgColor(String v)          { s(KEY_BG_COLOR, v); }
    public void setFullscreen(boolean v)      { b(KEY_FULLSCREEN, v); }
    public void setLibDisplay(String v)       { s(KEY_LIB_DISPLAY, v); }
    public void setLibraryCols(int v)         { p.edit().putInt(KEY_LIB_COLS, v).apply(); }
    public void setLibCompact(boolean v)      { b(KEY_LIB_COMPACT, v); }
    public void setDownloadLocation(String v) { s(KEY_DOWNLOAD_LOCATION, v); }
    public void setDownloadQuality(String v)  { s(KEY_DOWNLOAD_QUALITY, v); }
    public void setAutoDeleteRead(boolean v)  { b(KEY_AUTO_DELETE_READ, v); }
    public void setWifiOnly(boolean v)        { b(KEY_WIFI_ONLY, v); }
    public void setShow18Plus(boolean v)      { b(KEY_SHOW_18_PLUS, v); }
    public void setDefaultSource(String v)    { s(KEY_DEFAULT_SOURCE, v); }
    public void setLocalUri(String v)         { s(KEY_LOCAL_URI, v); }
    public void setAutoUpdate(boolean v)      { b(KEY_AUTO_UPDATE, v); }
    public void setUpdateInterval(int v)      { p.edit().putInt(KEY_UPDATE_INTERVAL, v).apply(); }

    private void s(String k, String v) { p.edit().putString(k, v).apply(); }
    private void b(String k, boolean v){ p.edit().putBoolean(k, v).apply(); }

    // v2 setters
    public void setThemeMode(String v)      { s("theme_mode", v); }
    public void setAmoled(boolean v)        { b("amoled", v); }
    public void setAccentStyle(String v)    { s("accent_style", v); }
    public void setAccent(String v)         { s("accent", v); }
    public void setAccent2(String v)        { s("accent2", v); }
    public void setShiftAnim(boolean v)     { b("shift_anim", v); }
    public void setStartTab(String v)       { s("start_tab", v); }
    public void setNavLabels(String v)      { s("nav_labels", v); }
    public void setCoverRadius(int v)       { p.edit().putInt("cover_radius", v).apply(); }
    public void setTitleOverlay(boolean v)  { b("title_overlay", v); }
    public void setConfirmExit(boolean v)   { b("confirm_exit", v); }
    public void setShowPageNumber(boolean v){ b("show_page_number", v); }
    public void setInvertTaps(boolean v)    { b("invert_taps", v); }
    public void setDoubleTapZoom(boolean v) { b("double_tap_zoom", v); }
    public void setShowSourceBadge(boolean v){ b("show_source_badge", v); }
    public void setShowTypeBadge(boolean v) { b("show_type_badge", v); }
    public void setLibSort(String v)        { s("lib_sort", v); }
    public void setUpdatesOnlyUnread(boolean v){ b("updates_unread_only", v); }
}
CF_EOF_9
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/security/PinDialog.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/security/PinDialog.java' <<'CF_EOF_10'
package com.fountainpdl.comifountain.security;

import android.app.Dialog;
import android.content.Context;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.CountDownTimer;
import android.view.*;
import android.view.animation.CycleInterpolator;
import android.view.animation.TranslateAnimation;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.DialogFragment;
import androidx.fragment.app.FragmentManager;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.google.android.material.button.MaterialButton;

/**
 * Full-screen PIN pad: four dots, a round 3x4 keypad, shake on a wrong PIN, lock-out countdown.
 * Modes: VERIFY (enter the PIN), SETUP (choose a PIN, type it twice), CHANGE (verify the old one, then SETUP).
 * Colours all come from the theme, so it follows light / dark / AMOLED and the chosen accent.
 */
public class PinDialog extends DialogFragment {
    public enum Mode { VERIFY, SETUP, CHANGE }
    public interface Callback { void onSuccess(); default void onCancel() {} }

    private Mode mode = Mode.VERIFY;
    private Callback callback;
    private String title;

    private final StringBuilder entry = new StringBuilder();
    private String firstEntry;            // SETUP: the first typed PIN, waiting for confirmation
    private boolean verifiedOld;          // CHANGE: old PIN accepted
    private boolean finished;

    private TextView titleView, hintView;
    private LinearLayout dots;
    private CountDownTimer lockTimer;

    public static void show(FragmentManager fm, Mode mode, @Nullable String title, Callback cb) {
        PinDialog d = new PinDialog();
        d.mode = mode; d.callback = cb; d.title = title;
        d.setCancelable(false);
        d.show(fm, "pin_dialog");
    }

    @NonNull @Override
    public Dialog onCreateDialog(@Nullable Bundle s) {
        Dialog d = new Dialog(requireContext(), R.style.CF_FullscreenDialog);
        d.setOnKeyListener((dlg, code, ev) -> {
            if (code == KeyEvent.KEYCODE_BACK && ev.getAction() == KeyEvent.ACTION_UP) { cancel(); return true; }
            if (ev.getAction() == KeyEvent.ACTION_DOWN && code >= KeyEvent.KEYCODE_0 && code <= KeyEvent.KEYCODE_9) { press(String.valueOf(code - KeyEvent.KEYCODE_0)); return true; }
            if (ev.getAction() == KeyEvent.ACTION_DOWN && code == KeyEvent.KEYCODE_DEL) { backspace(); return true; }
            return false;
        });
        return d;
    }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        Context c = requireContext();
        if (callback == null) { dismissAllowingStateLoss(); return new View(c); }   // restored after process death: nothing to call back
        int pad = dp(24);
        LinearLayout root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER_HORIZONTAL);
        root.setPadding(pad, dp(32), pad, dp(16));
        root.setBackgroundColor(ThemeHelper.attr(c, com.google.android.material.R.attr.colorSurface));

        ImageView logo = new ImageView(c);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setAdjustViewBounds(true);
        root.addView(logo, new LinearLayout.LayoutParams(dp(120), dp(96)));

        titleView = new TextView(c);
        titleView.setTextSize(22);
        titleView.setTypeface(null, android.graphics.Typeface.BOLD);
        titleView.setTextColor(ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSurface));
        titleView.setGravity(Gravity.CENTER);
        LinearLayout.LayoutParams tl = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        tl.topMargin = dp(12);
        root.addView(titleView, tl);

        hintView = new TextView(c);
        hintView.setTextSize(14);
        hintView.setGravity(Gravity.CENTER);
        LinearLayout.LayoutParams hl = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        hl.topMargin = dp(6); hl.bottomMargin = dp(20);
        root.addView(hintView, hl);

        dots = new LinearLayout(c);
        dots.setGravity(Gravity.CENTER);
        for (int i = 0; i < PinManager.PIN_LENGTH; i++) {
            View dot = new View(c);
            LinearLayout.LayoutParams dp_ = new LinearLayout.LayoutParams(dp(16), dp(16));
            dp_.setMargins(dp(10), 0, dp(10), 0);
            dots.addView(dot, dp_);
        }
        root.addView(dots, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        View spacer = new View(c);
        root.addView(spacer, new LinearLayout.LayoutParams(1, 0, 1f));

        GridLayout pad3 = new GridLayout(c);
        pad3.setColumnCount(3);
        String[] keys = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "cancel", "0", "back"};
        for (String k : keys) pad3.addView(key(c, k));
        root.addView(pad3, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        refreshTexts();
        refreshDots(false);
        checkLockout();
        return root;
    }

    private View key(Context c, String k) {
        MaterialButton b = new MaterialButton(c);
        b.setBackgroundTintList(android.content.res.ColorStateList.valueOf(ThemeHelper.attr(c, com.google.android.material.R.attr.colorSecondaryContainer)));
        b.setTextColor(ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSecondaryContainer));
        int size = dp(76);
        GridLayout.LayoutParams lp = new GridLayout.LayoutParams();
        lp.width = size; lp.height = size;
        lp.setMargins(dp(8), dp(6), dp(8), dp(6));
        b.setLayoutParams(lp);
        b.setInsetTop(0); b.setInsetBottom(0);
        b.setCornerRadius(size / 2);
        b.setPadding(0, 0, 0, 0);
        if (k.equals("back")) {
            b.setIconResource(R.drawable.ic_backspace);
            b.setIconTint(android.content.res.ColorStateList.valueOf(ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSecondaryContainer)));
            b.setIconGravity(MaterialButton.ICON_GRAVITY_TEXT_START);
            b.setIconPadding(0);
            b.setIconSize(dp(26));
            b.setContentDescription("Delete");
            b.setOnClickListener(v -> { v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP); backspace(); });
        } else if (k.equals("cancel")) {
            b.setText("Cancel");
            b.setTextSize(13);
            b.setAllCaps(false);
            b.setBackgroundTintList(android.content.res.ColorStateList.valueOf(android.graphics.Color.TRANSPARENT));
            b.setTextColor(ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSurfaceVariant));
            b.setOnClickListener(v -> cancel());
        } else {
            b.setText(k);
            b.setTextSize(26);
            b.setAllCaps(false);
            b.setOnClickListener(v -> { v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP); press(k); });
        }
        return b;
    }

    // ── Logic ─────────────────────────────────────────────────────────────────

    private void press(String digit) {
        if (finished || locked() || entry.length() >= PinManager.PIN_LENGTH) return;
        entry.append(digit);
        refreshDots(false);
        if (entry.length() == PinManager.PIN_LENGTH) dots.postDelayed(this::submit, 120);
    }

    private void backspace() {
        if (finished || entry.length() == 0) return;
        entry.deleteCharAt(entry.length() - 1);
        refreshDots(false);
    }

    private boolean needsVerify() { return mode == Mode.VERIFY || (mode == Mode.CHANGE && !verifiedOld); }

    private void submit() {
        if (finished || !isAdded()) return;
        String pin = entry.toString();
        Context c = requireContext();
        if (needsVerify()) {
            PinManager.Result r = PinManager.verify(c, pin);
            if (r == PinManager.Result.OK) {
                if (mode == Mode.VERIFY) { succeed(); return; }
                verifiedOld = true; reset(); refreshTexts(); return;
            }
            wrong(r == PinManager.Result.LOCKED_OUT ? null : "Wrong PIN, try again");
            if (r == PinManager.Result.LOCKED_OUT) checkLockout();
            return;
        }
        // SETUP / second half of CHANGE
        if (firstEntry == null) { firstEntry = pin; reset(); refreshTexts(); return; }
        if (!firstEntry.equals(pin)) { firstEntry = null; wrong("PINs did not match. Start again"); refreshTexts(); return; }
        PinManager.setPin(c, pin);
        succeed();
    }

    private void succeed() {
        finished = true;
        dismissAllowingStateLoss();
        callback.onSuccess();
    }

    private void cancel() {
        if (finished) return;
        finished = true;
        dismissAllowingStateLoss();
        callback.onCancel();
    }

    private void reset() { entry.setLength(0); refreshDots(false); }

    private void wrong(@Nullable String message) {
        refreshDots(true);
        if (message != null) { hintView.setText(message); hintView.setTextColor(ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorError)); }
        TranslateAnimation shake = new TranslateAnimation(0, dp(10), 0, 0);
        shake.setDuration(320);
        shake.setInterpolator(new CycleInterpolator(3));
        dots.startAnimation(shake);
        dots.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS);
        dots.postDelayed(() -> { if (isAdded()) reset(); }, 360);
    }

    private boolean locked() { return isAdded() && PinManager.lockoutSecondsLeft(requireContext()) > 0; }

    private void checkLockout() {
        if (lockTimer != null) lockTimer.cancel();
        if (!isAdded()) return;
        long left = PinManager.lockoutSecondsLeft(requireContext());
        if (left <= 0 || !needsVerify()) return;
        lockTimer = new CountDownTimer(left * 1000, 1000) {
            @Override public void onTick(long ms) {
                if (!isAdded()) return;
                hintView.setText("Too many attempts. Try again in " + ((ms + 999) / 1000) + " s");
                hintView.setTextColor(ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorError));
            }
            @Override public void onFinish() { refreshTexts(); }
        }.start();
    }

    private void refreshTexts() {
        if (!isAdded()) return;
        String t, h;
        if (needsVerify()) {
            t = title != null ? title : mode == Mode.CHANGE ? "Enter current PIN" : "Enter PIN";
            h = "Enter your " + PinManager.PIN_LENGTH + "-digit PIN";
        } else if (firstEntry == null) {
            t = mode == Mode.CHANGE ? "Choose a new PIN" : (title != null ? title : "Create a PIN");
            h = "Choose " + PinManager.PIN_LENGTH + " digits you will remember";
        } else {
            t = "Confirm your PIN"; h = "Type the same digits again";
        }
        titleView.setText(t);
        hintView.setText(h);
        hintView.setTextColor(ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorOnSurfaceVariant));
    }

    private void refreshDots(boolean error) {
        Context c = requireContext();
        int on = ThemeHelper.attr(c, error ? com.google.android.material.R.attr.colorError : com.google.android.material.R.attr.colorPrimary);
        int off = ThemeHelper.attr(c, com.google.android.material.R.attr.colorOutline);
        for (int i = 0; i < dots.getChildCount(); i++) {
            GradientDrawable g = new GradientDrawable();
            g.setShape(GradientDrawable.OVAL);
            if (i < entry.length()) g.setColor(on);
            else { g.setColor(0); g.setStroke(dp(2), error ? on : off); }
            dots.getChildAt(i).setBackground(g);
        }
    }

    private int dp(int v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    @Override public void onDestroyView() {
        if (lockTimer != null) lockTimer.cancel();
        super.onDestroyView();
    }
}
CF_EOF_10
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/security/PinManager.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/security/PinManager.java' <<'CF_EOF_11'
package com.fountainpdl.comifountain.security;

import android.content.Context;
import android.content.SharedPreferences;
import android.os.Handler;
import android.os.Looper;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.preference.AppPreferences;
import java.security.SecureRandom;
import java.util.concurrent.CopyOnWriteArrayList;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;

/**
 * PIN for the hidden galleries. The PIN itself is never stored: only a random salt and a PBKDF2 hash.
 * "Unlocked" lives in memory only, so it ends when the app is closed or sent to the background.
 * Five wrong tries lock the pad for 30 seconds (doubling each time up to 10 minutes).
 */
public final class PinManager {
    public static final int PIN_LENGTH = 4;
    public enum Result { OK, WRONG, LOCKED_OUT }

    private static final String FILE = "cf_security";
    private static final int ITER = 20000;
    private static volatile boolean unlocked = false;
    private static final CopyOnWriteArrayList<Runnable> LISTENERS = new CopyOnWriteArrayList<>();
    private static final Handler MAIN = new Handler(Looper.getMainLooper());

    private PinManager() {}

    private static SharedPreferences sp(Context c) { return c.getApplicationContext().getSharedPreferences(FILE, Context.MODE_PRIVATE); }
    private static Context app() { return ComiFountainApp.getInstance(); }

    public static boolean hasPin(Context c) { return sp(c).getString("hash", null) != null; }

    public static boolean isHidingGalleries(Context c) { return hasPin(c) && sp(c).getBoolean("hide_galleries", false); }
    public static void setHidingGalleries(Context c, boolean v) {
        sp(c).edit().putBoolean("hide_galleries", v).apply();
        if (!v) unlocked = false;
        fire();
    }

    /** True when galleries may be shown right now (the 18+ switch is checked separately). */
    public static boolean galleriesVisible() {
        Context c = app();
        if (c == null) return true;
        return !isHidingGalleries(c) || unlocked;
    }

    /** True when there is something to unlock (hiding is on and the PIN has not been entered this session). */
    public static boolean isLocked(Context c) { return isHidingGalleries(c) && !unlocked; }

    public static void lock() { if (unlocked) { unlocked = false; fire(); } }
    public static void unlock() { if (!unlocked) { unlocked = true; fire(); } }

    public static void addListener(Runnable r) { LISTENERS.addIfAbsent(r); }
    public static void removeListener(Runnable r) { LISTENERS.remove(r); }
    private static void fire() { for (Runnable r : LISTENERS) MAIN.post(r); }

    /** Like LiveData.observe, but also re-delivers the latest value whenever galleries are locked or unlocked. */
    public static <T> void observe(androidx.lifecycle.LifecycleOwner owner, androidx.lifecycle.LiveData<T> ld,
                                   androidx.lifecycle.Observer<T> obs) {
        ld.observe(owner, obs);
        Runnable r = () -> obs.onChanged(ld.getValue());
        addListener(r);
        owner.getLifecycle().addObserver((androidx.lifecycle.LifecycleEventObserver) (src, ev) -> {
            if (ev == androidx.lifecycle.Lifecycle.Event.ON_DESTROY) removeListener(r);
        });
    }

    // ── PIN storage ───────────────────────────────────────────────────────────

    public static void setPin(Context c, String pin) {
        byte[] salt = new byte[16];
        new SecureRandom().nextBytes(salt);
        sp(c).edit().putString("salt", hex(salt)).putString("hash", hex(hash(pin, salt)))
            .putInt("fails", 0).putLong("lock_until", 0).putInt("lock_level", 0).apply();
    }

    public static void clearPin(Context c) {
        sp(c).edit().clear().apply();
        unlocked = false;
        fire();
    }

    public static long lockoutSecondsLeft(Context c) {
        long left = sp(c).getLong("lock_until", 0) - System.currentTimeMillis();
        return left > 0 ? (left + 999) / 1000 : 0;
    }

    public static Result verify(Context c, String pin) {
        SharedPreferences s = sp(c);
        if (lockoutSecondsLeft(c) > 0) return Result.LOCKED_OUT;
        String salt = s.getString("salt", null), want = s.getString("hash", null);
        if (salt == null || want == null) return Result.WRONG;
        boolean ok = constantEquals(want, hex(hash(pin, unhex(salt))));
        if (ok) {
            s.edit().putInt("fails", 0).putInt("lock_level", 0).putLong("lock_until", 0).apply();
            return Result.OK;
        }
        int fails = s.getInt("fails", 0) + 1;
        SharedPreferences.Editor e = s.edit().putInt("fails", fails);
        if (fails >= 5) {
            int level = s.getInt("lock_level", 0);
            long secs = Math.min(600, 30L << level);
            e.putInt("fails", 0).putInt("lock_level", level + 1).putLong("lock_until", System.currentTimeMillis() + secs * 1000);
            e.apply();
            return Result.LOCKED_OUT;
        }
        e.apply();
        return Result.WRONG;
    }

    private static byte[] hash(String pin, byte[] salt) {
        try {
            return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                .generateSecret(new PBEKeySpec(pin.toCharArray(), salt, ITER, 256)).getEncoded();
        } catch (Exception e) { throw new IllegalStateException(e); }
    }

    private static boolean constantEquals(String a, String b) {
        if (a.length() != b.length()) return false;
        int r = 0;
        for (int i = 0; i < a.length(); i++) r |= a.charAt(i) ^ b.charAt(i);
        return r == 0;
    }

    private static String hex(byte[] b) {
        StringBuilder sb = new StringBuilder();
        for (byte x : b) sb.append(String.format("%02x", x));
        return sb.toString();
    }

    private static byte[] unhex(String s) {
        byte[] out = new byte[s.length() / 2];
        for (int i = 0; i < out.length; i++) out[i] = (byte) Integer.parseInt(s.substring(2 * i, 2 * i + 2), 16);
        return out;
    }
}
CF_EOF_11
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/sources/SourceManager.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/sources/SourceManager.java' <<'CF_EOF_12'
package com.fountainpdl.comifountain.sources;

import android.content.Context;
import com.fountainpdl.comifountain.data.db.AppDatabase;
import com.fountainpdl.comifountain.data.model.CustomSource;
import com.fountainpdl.comifountain.network.GlideManager;
import com.fountainpdl.comifountain.preference.AppPreferences;
import java.util.*;
import java.util.concurrent.*;

/**
 * Thread-safe registry of every source. This is the only place sources are looked up
 * (the old SourceRegistry duplicate was removed: it did not know MangaRead or custom sources, so
 * the detail screen and reader failed for them).
 */
public class SourceManager {
    private static volatile SourceManager instance;
    private final Context context;
    private final AppPreferences prefs;
    private final Map<String, Source> sources = Collections.synchronizedMap(new LinkedHashMap<>());
    private final ExecutorService exec = Executors.newSingleThreadExecutor();

    private SourceManager(Context ctx) {
        this.context = ctx.getApplicationContext();
        this.prefs   = AppPreferences.getInstance(context);

        register(new AllMangaSource());
        register(new MangaDexSource());
        register(new MangaReadSource());
        register(new MangaPumaSource());
        register(new RavenScansSource());
        register(new ComickSource());
        for (SourceCatalog.Entry e : SourceCatalog.byKind(SourceCatalog.Kind.WP_ENGINE))
            register(new WpEngineSource(e.id, e.name, e.url, e.nsfw, e.mangaPath));
        for (SourceCatalog.Entry e : SourceCatalog.byKind(SourceCatalog.Kind.GENERIC))
            register(new GenericHtmlSource(e));
        register(new GallerySource("gallery_nhentai_xxx", "nhentai.xxx", "https://nhentai.xxx", "g", "g"));
        register(new GallerySource("gallery_imhentai_xxx", "imhentai.xxx", "https://imhentai.xxx", "gallery", "view"));
        register(new CyrisiaNovelSource());
        register(new WitchCultNovelSource());
        register(new LocalSource(context));

        exec.execute(() -> {
            try {
                for (CustomSource cs : AppDatabase.getInstance(context).customSourceDao().getAllEnabledSync())
                    register(new CustomUrlSource(cs), "custom_" + cs.id);
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public static SourceManager getInstance(Context ctx) {
        if (instance == null) synchronized (SourceManager.class) {
            if (instance == null) instance = new SourceManager(ctx.getApplicationContext());
        }
        return instance;
    }

    public void register(Source s) { register(s, s.getId()); }

    private void register(Source s, String key) {
        sources.put(key, s);
        try { GlideManager.registerSite(s.getBaseUrl()); } catch (Exception ignored) { }
    }

    public Source getById(String id) { return sources.get(id); }

    /** Every registered source, including disabled and 18+ ones. */
    public List<Source> getAll() { return new ArrayList<>(sources.values()); }

    /** What the user may see: 18+ sources only when "Show 18+ content" is on. */
    public List<Source> getVisible() {
        boolean adult = prefs.isShow18Plus();
        List<Source> out = new ArrayList<>();
        boolean galleries = com.fountainpdl.comifountain.security.PinManager.galleriesVisible();   // PIN-hidden when locked
        for (Source s : getAll()) {
            if (!adult && s.isNsfw()) continue;
            if (!galleries && ContentType.GALLERY.equals(s.getContentType())) continue;
            out.add(s);
        }
        return out;
    }

    /** Visible and switched on: the set used for browsing and global search. */
    public List<Source> getEnabled() {
        Set<String> off = prefs.getDisabledSources();
        List<Source> out = new ArrayList<>();
        for (Source s : getVisible()) if (!off.contains(s.getId())) out.add(s);
        return out;
    }

    /** Enabled sources the all-sources search should query. */
    public List<Source> getSearchable() {
        List<Source> out = new ArrayList<>();
        for (Source s : getEnabled()) if (s.supportsGlobalSearch()) out.add(s);
        return out;
    }

    public boolean isEnabled(String id) { return !prefs.getDisabledSources().contains(id); }
    public void setEnabled(String id, boolean enabled) { prefs.setSourceEnabled(id, enabled); }

    public List<Source> getCustom() {
        List<Source> l = new ArrayList<>();
        synchronized (sources) {
            for (Map.Entry<String, Source> e : sources.entrySet())
                if (e.getKey().startsWith("custom_")) l.add(e.getValue());
        }
        return l;
    }

    public Source getDefault() {
        Source s = sources.get(prefs.getDefaultSource());
        if (s != null) return s;
        synchronized (sources) { for (Source any : sources.values()) return any; }
        return null;
    }

    public void addCustomSource(CustomSource cs, Runnable onDone) {
        exec.execute(() -> {
            try {
                AppDatabase.getInstance(context).customSourceDao().insert(cs);
                register(new CustomUrlSource(cs), "custom_" + cs.id);
                if (onDone != null) onDone.run();
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public void removeCustomSource(String id) {
        sources.remove(id);
        String dbId = id.replace("custom_", "");
        exec.execute(() -> {
            try {
                CustomSource cs = AppDatabase.getInstance(context).customSourceDao().getById(dbId);
                if (cs != null) AppDatabase.getInstance(context).customSourceDao().delete(cs);
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public void updateCustomSourceUrl(String id, String url) {
        String dbId = id.replace("custom_", "");
        exec.execute(() -> {
            try { AppDatabase.getInstance(context).customSourceDao().updateUrl(dbId, url); }
            catch (Exception e) { e.printStackTrace(); }
        });
    }
}
CF_EOF_12
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/track/TrackDialog.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/track/TrackDialog.java' <<'CF_EOF_13'
package com.fountainpdl.comifountain.track;

import android.content.Context;
import android.text.InputType;
import android.view.Gravity;
import android.widget.*;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.slider.Slider;

/** Edit a title's tracking: status, score (0-10) and chapters read. */
public final class TrackDialog {
    private TrackDialog() {}

    public static void show(Context ctx, String mangaId, String title, Runnable onSaved) {
        TrackerStore.Entry e = TrackerStore.get(ctx, mangaId);
        final TrackerStore.Entry cur = e != null ? e : new TrackerStore.Entry();

        LinearLayout box = new LinearLayout(ctx);
        box.setOrientation(LinearLayout.VERTICAL);
        int p = SettingsKit.dp(ctx, 20);
        box.setPadding(p, SettingsKit.dp(ctx, 8), p, 0);

        TextView l1 = label(ctx, "Status");
        Spinner status = new Spinner(ctx);
        status.setAdapter(new ArrayAdapter<>(ctx, android.R.layout.simple_spinner_dropdown_item, TrackerStore.STATUSES));
        status.setSelection(cur.status);

        TextView scoreLabel = label(ctx, scoreText(cur.score));
        Slider score = new Slider(ctx);
        score.setValueFrom(0); score.setValueTo(10); score.setStepSize(1);
        score.setValue(cur.score);
        score.addOnChangeListener((s, v, user) -> scoreLabel.setText(scoreText((int) v)));

        TextView l3 = label(ctx, "Chapters read");
        EditText read = new EditText(ctx);
        read.setInputType(InputType.TYPE_CLASS_NUMBER);
        read.setText(String.valueOf(cur.chaptersRead));
        read.setGravity(Gravity.START);

        box.addView(l1); box.addView(status);
        box.addView(scoreLabel); box.addView(score);
        box.addView(l3); box.addView(read);

        new MaterialAlertDialogBuilder(ctx)
            .setTitle("Tracking: " + title)
            .setView(box)
            .setPositiveButton("Save", (d, w) -> {
                cur.status = status.getSelectedItemPosition();
                cur.score = (int) score.getValue();
                try { cur.chaptersRead = Math.max(0, Integer.parseInt(read.getText().toString().trim())); } catch (Exception ignored) { }
                long now = System.currentTimeMillis();
                if (cur.started == 0 && (cur.status == 0 || cur.chaptersRead > 0)) cur.started = now;
                if (cur.status == 1 && cur.finished == 0) cur.finished = now;
                TrackerStore.put(ctx, mangaId, cur);
                if (onSaved != null) onSaved.run();
            })
            .setNeutralButton(e != null ? "Stop tracking" : null, (d, w) -> {
                TrackerStore.remove(ctx, mangaId);
                if (onSaved != null) onSaved.run();
            })
            .setNegativeButton("Cancel", null)
            .show();
    }

    private static String scoreText(int s) { return s == 0 ? "Score: not set" : "Score: " + s + " / 10"; }

    private static TextView label(Context c, String t) {
        TextView v = new TextView(c);
        v.setText(t);
        v.setPadding(0, SettingsKit.dp(c, 12), 0, 0);
        v.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSurfaceVariant));
        return v;
    }
}
CF_EOF_13
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/track/TrackerStore.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/track/TrackerStore.java' <<'CF_EOF_14'
package com.fountainpdl.comifountain.track;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONObject;

/**
 * Local reading tracker (Mihon's tracking, without an online account): a status, a score and the chapter you are up
 * to for each title. Kept in its own preferences file so it never touches the library database.
 * Progress moves forward by itself when you finish a chapter of a tracked title.
 */
public final class TrackerStore {
    public static final String[] STATUSES = {"Reading", "Completed", "On hold", "Dropped", "Plan to read"};

    public static class Entry {
        public int status = 0;       // index into STATUSES
        public int score = 0;        // 0 = none, 1..10
        public int chaptersRead = 0;
        public long started, finished;
        public String summary() {
            StringBuilder sb = new StringBuilder(STATUSES[Math.max(0, Math.min(STATUSES.length - 1, status))]);
            if (chaptersRead > 0) sb.append(" · ch. ").append(chaptersRead);
            if (score > 0) sb.append(" · ").append(score).append("/10");
            return sb.toString();
        }
    }

    private TrackerStore() {}
    private static SharedPreferences sp(Context c) { return c.getApplicationContext().getSharedPreferences("cf_tracking", Context.MODE_PRIVATE); }

    public static Entry get(Context c, String mangaId) {
        String raw = sp(c).getString(mangaId, null);
        if (raw == null) return null;
        try {
            JSONObject o = new JSONObject(raw);
            Entry e = new Entry();
            e.status = o.optInt("status"); e.score = o.optInt("score"); e.chaptersRead = o.optInt("read");
            e.started = o.optLong("started"); e.finished = o.optLong("finished");
            return e;
        } catch (Exception ex) { return null; }
    }

    public static void put(Context c, String mangaId, Entry e) {
        try {
            JSONObject o = new JSONObject();
            o.put("status", e.status).put("score", e.score).put("read", e.chaptersRead)
             .put("started", e.started).put("finished", e.finished);
            sp(c).edit().putString(mangaId, o.toString()).apply();
        } catch (Exception ignored) { }
    }

    public static void remove(Context c, String mangaId) { sp(c).edit().remove(mangaId).apply(); }

    /** Called when a chapter is finished: moves a tracked title's progress forward (never backwards). */
    public static void onChapterRead(Context c, String mangaId, float chapterNumber) {
        Entry e = get(c, mangaId);
        if (e == null) return;
        int n = (int) Math.floor(chapterNumber);
        if (n > e.chaptersRead) e.chaptersRead = n;
        if (e.started == 0) e.started = System.currentTimeMillis();
        if (e.status == 4) e.status = 0;     // "Plan to read" becomes "Reading" once you read something
        put(c, mangaId, e);
    }
}
CF_EOF_14
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/detail/ChapterListAdapter.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/detail/ChapterListAdapter.java' <<'CF_EOF_15'
package com.fountainpdl.comifountain.ui.detail;

import android.view.*;
import androidx.annotation.NonNull;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.TextView;
import androidx.recyclerview.widget.DiffUtil;
import androidx.recyclerview.widget.ListAdapter;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Chapter;
import java.text.SimpleDateFormat;
import java.util.*;

public class ChapterListAdapter extends ListAdapter<Chapter, ChapterListAdapter.VH> {
    public interface Listener { void onRead(Chapter c); void onDownload(Chapter c); default void onPickSource(Chapter c) {} default void onLongPress(Chapter c) {} }

    private java.util.Map<String, Integer> sourceCounts = new java.util.HashMap<>();
    public void setSourceCounts(java.util.Map<String, Integer> m) {
        if (m == null) m = new java.util.HashMap<>();
        if (m.equals(sourceCounts)) return;
        sourceCounts = m;
        if (getItemCount() > 0) notifyItemRangeChanged(0, getItemCount(), "src");
    }

    private java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> dl = new java.util.HashMap<>();
    public void setDownloads(java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> next) {
        java.util.Set<String> changed = new java.util.HashSet<>();
        for (String k : next.keySet()) {
            com.fountainpdl.comifountain.download.DownloadManager.Item a = dl.get(k), b = next.get(k);
            if (a == null || a.status != b.status || a.done != b.done || a.total != b.total) changed.add(k);
        }
        for (String k : dl.keySet()) if (!next.containsKey(k)) changed.add(k);
        dl = next;
        for (int i = 0; i < getItemCount(); i++) if (changed.contains(getItem(i).id)) notifyItemChanged(i, "dl");
    }

    private final Listener listener;
    private static final SimpleDateFormat FMT = new SimpleDateFormat("MMM dd, yyyy", Locale.US);

    public ChapterListAdapter(Listener l) { super(DIFF); this.listener = l; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_chapter, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos, @NonNull java.util.List<Object> payloads) {
        if (!payloads.isEmpty()) {
            bindDownload(h, getItem(pos));
            if (payloads.contains("src")) bindSources(h, getItem(pos));
            return;
        }
        super.onBindViewHolder(h, pos, payloads);
    }

    private void bindDownload(VH h, Chapter c) {
        com.fountainpdl.comifountain.download.DownloadManager.Item it = dl.get(c.id);
        h.dlRing.setVisibility(View.GONE);
        h.dlIcon.setAlpha(0.75f);
        h.dlIcon.setScaleX(1f); h.dlIcon.setScaleY(1f);
        h.dlIcon.setImageTintList(android.content.res.ColorStateList.valueOf(h.title.getCurrentTextColor()));
        if (it != null && (it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.QUEUED || it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.DOWNLOADING)) {
            h.dlRing.setVisibility(View.VISIBLE);
            if (it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.QUEUED || it.total <= 0) h.dlRing.setIndeterminate(true);
            else { h.dlRing.setIndeterminate(false); h.dlRing.setProgressCompat(it.done * 100 / it.total, true); }
            h.dlIcon.setImageResource(R.drawable.ic_close); h.dlIcon.setScaleX(0.6f); h.dlIcon.setScaleY(0.6f);
        } else if (it != null && it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.ERROR) {
            h.dlIcon.setImageResource(R.drawable.ic_download_error); h.dlIcon.setImageTintList(null); h.dlIcon.setAlpha(1f);
        } else if (c.isDownloaded()) {
            h.dlIcon.setImageResource(R.drawable.ic_download_done); h.dlIcon.setImageTintList(null); h.dlIcon.setAlpha(1f);
        } else {
            h.dlIcon.setImageResource(R.drawable.ic_download);
        }
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Chapter c = getItem(pos);
        bindDownload(h, c);
        h.title.setText(c.displayName());
        h.title.setAlpha(c.isRead ? 0.4f : 1.0f);
        String when = c.date > 0 ? FMT.format(new Date(c.date)) : "";
        boolean inProgress = !c.isRead && c.lastPageRead > 0 && c.pageCount > 0;
        if (inProgress) {   // unfinished chapter: show where the reader is, out of the chapter's page count
            String pg = "Page " + Math.min(c.pageCount, c.lastPageRead + 1) + " / " + c.pageCount;
            h.date.setText(when.isEmpty() ? pg : pg + "  •  " + when);
            h.date.setTextColor(com.google.android.material.color.MaterialColors.getColor(h.date, com.google.android.material.R.attr.colorPrimary));
        } else {
            h.date.setText(when);
            h.date.setTextColor(com.google.android.material.color.MaterialColors.getColor(h.date, com.google.android.material.R.attr.colorOnSurfaceVariant));
        }
        h.bookmark.setVisibility(c.bookmarked ? View.VISIBLE : View.GONE);
        h.downloaded.setVisibility(View.GONE);
        bindSources(h, c);
        h.sources.setOnClickListener(v -> listener.onPickSource(c));
        h.itemView.setOnClickListener(v -> listener.onRead(c));
        h.itemView.setOnLongClickListener(v -> { listener.onLongPress(c); return true; });
        h.downloadBtn.setOnClickListener(v -> listener.onDownload(c));
    }

    private void bindSources(VH h, Chapter c) {
        Integer n = sourceCounts.get(c.id);
        h.sources.setVisibility(View.VISIBLE);
        h.sources.setText((n == null ? 1 : n) + ((n == null || n == 1) ? " source ▾" : " sources ▾"));
    }

    static class VH extends RecyclerView.ViewHolder {
        TextView title, date, sources; View downloadBtn; ImageView dlIcon; com.google.android.material.progressindicator.CircularProgressIndicator dlRing; View bookmark, downloaded;
        VH(View v) { super(v);
            title       = v.findViewById(R.id.chapter_title);
            date        = v.findViewById(R.id.chapter_date);
            sources     = v.findViewById(R.id.chapter_sources);
            downloadBtn = v.findViewById(R.id.chapter_download_btn);
            dlIcon      = v.findViewById(R.id.chapter_dl_icon);
            dlRing      = v.findViewById(R.id.chapter_dl_ring);
            bookmark    = v.findViewById(R.id.chapter_bookmark_icon);
            downloaded  = v.findViewById(R.id.chapter_download_icon); }
    }

    private static final DiffUtil.ItemCallback<Chapter> DIFF = new DiffUtil.ItemCallback<Chapter>() {
        @Override public boolean areItemsTheSame(@NonNull Chapter a, @NonNull Chapter b) { return a.id.equals(b.id); }
        @Override public boolean areContentsTheSame(@NonNull Chapter a, @NonNull Chapter b) {
            return a.isRead == b.isRead && a.bookmarked == b.bookmarked && a.isDownloaded() == b.isDownloaded()
                && a.number == b.number && a.date == b.date && a.lastPageRead == b.lastPageRead && a.pageCount == b.pageCount
                && java.util.Objects.equals(a.title, b.title); }
    };
}
CF_EOF_15
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailFragment.java' <<'CF_EOF_16'
package com.fountainpdl.comifountain.ui.detail;

import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import android.os.Bundle;
import android.text.Html;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.databinding.FragmentMangaDetailBinding;
import com.fountainpdl.comifountain.network.GlideManager;
import com.fountainpdl.comifountain.sources.*;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import com.fountainpdl.comifountain.ui.reader.NovelReaderFragment;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import java.util.*;

public class MangaDetailFragment extends Fragment {

    private static final String ARG = "manga_id";
    private FragmentMangaDetailBinding binding;
    private MangaDetailViewModel vm;
    private ChapterListAdapter adapter;
    private String mangaId;
    private List<MangaSource> currentSources = new ArrayList<>();
    private List<Chapter> currentChapters = new ArrayList<>();
    private String contentType = ContentType.MANGA;

    public static MangaDetailFragment newInstance(String id) {
        MangaDetailFragment f = new MangaDetailFragment();
        Bundle b = new Bundle(); b.putString(ARG, id); f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        mangaId = getArguments() != null ? getArguments().getString(ARG) : "";
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentMangaDetailBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(this).get(MangaDetailViewModel.class);
        vm.init(mangaId);

        binding.detailBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.libraryBtn.setOnClickListener(v -> vm.toggleLibrary());
        binding.sourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.moreSourcesBtn.setOnClickListener(v -> {
            ToastManager.show(requireContext(), "Searching other sources…");
            vm.findMoreSources();
        });
        binding.continueBtn.setOnClickListener(v -> continueReading());
        binding.detailDescription.setOnClickListener(v ->
            binding.detailDescription.setMaxLines(binding.detailDescription.getMaxLines() == 4 ? Integer.MAX_VALUE : 4));

        adapter = new ChapterListAdapter(new ChapterListAdapter.Listener() {
            @Override public void onRead(Chapter c)       { openReader(c, c.isDownloaded() ? null : vm.sourceFilter.getValue()); }
            @Override public void onDownload(Chapter c)   { download(c); }
            @Override public void onPickSource(Chapter c) { pickSourceForChapter(c); }
            @Override public void onLongPress(Chapter c) {
                if ("source".equals(AppPreferences.getInstance(requireContext()).getChapterLongPress())) pickSourceForChapter(c);
                else showChapterMenu(c);
            }
        });
        binding.chapterRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.chapterRecycler.setAdapter(adapter);
        binding.downloadMenuBtn.setOnClickListener(v -> showDownloadMenu());
        attachSwipe();
        com.fountainpdl.comifountain.download.DownloadManager.getInstance(requireContext()).items()
            .observe(getViewLifecycleOwner(), list -> {
                java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> m = new java.util.HashMap<>();
                for (com.fountainpdl.comifountain.download.DownloadManager.Item i : list) if (i.status != com.fountainpdl.comifountain.download.DownloadManager.Status.DONE) m.put(i.chapterId, i);
                adapter.setDownloads(m);
            });

        vm.manga.observe(getViewLifecycleOwner(), m -> {
            if (m == null) return;
            contentType = ContentType.normalize(m.contentType);
            binding.detailTitle.setText(m.title);
            binding.detailAuthor.setText(m.author != null && !m.author.isEmpty() ? m.author : "Unknown");
            binding.detailStatus.setText(m.status != null ? capitalize(m.status) : "");
            if (m.description != null && !m.description.isEmpty())
                binding.detailDescription.setText(Html.fromHtml(m.description, Html.FROM_HTML_MODE_COMPACT));
            GlideManager.loadCover(requireContext(), m.cover, binding.detailCover);
            binding.detailCover.setOnClickListener(x -> {
                if (m.cover != null && !m.cover.isEmpty())
                    com.fountainpdl.comifountain.ui.common.CoverViewerDialog.show(getParentFragmentManager(), m.cover, m.title, m.url);
            });
            binding.libraryBtn.setText(m.inLibrary ? "In library" : "Add to library");
        });

        vm.chapters.observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            currentChapters = list;
            AppPreferences ap = AppPreferences.getInstance(requireContext());
            List<Chapter> shown = new ArrayList<>(list);
            if (ap.isHideReadChapters()) { List<Chapter> keep = new ArrayList<>(); for (Chapter c : shown) if (!c.isRead) keep.add(c); shown = keep; }
            if (ap.isChapterAscending()) java.util.Collections.reverse(shown);
            adapter.submitList(shown);
            binding.chapterCount.setText(list.size() + " chapters");
            boolean busy = Boolean.TRUE.equals(vm.refreshing.getValue());
            binding.emptyChapters.setVisibility(list.isEmpty() && !busy ? View.VISIBLE : View.GONE);
            updateContinueLabel();
        });

        vm.sources.observe(getViewLifecycleOwner(), list -> {
            currentSources = list == null ? new ArrayList<>() : list;
            updateSourceButton();
        });
        vm.sourceFilter.observe(getViewLifecycleOwner(), f -> updateSourceButton());
        vm.chapterSourceCounts.observe(getViewLifecycleOwner(), m -> { if (m != null) adapter.setSourceCounts(m); });

        vm.refreshing.observe(getViewLifecycleOwner(), b ->
            binding.detailProgress.setVisibility(Boolean.TRUE.equals(b) ? View.VISIBLE : View.GONE));
        vm.message.observe(getViewLifecycleOwner(), msg -> {
            if (msg != null && !msg.isEmpty()) ToastManager.showLong(requireContext(), msg);
        });
    }

    private void updateSourceButton() {
        String f = vm.sourceFilter.getValue();
        String label = "Auto (" + currentSources.size() + " sources)";
        if (f != null) for (MangaSource s : currentSources)
            if (s.sourceId.equals(f)) { label = s.sourceTitle != null ? sourceName(s) : f; break; }
        binding.sourceBtn.setText("Source: " + label);
    }

    private String sourceName(MangaSource s) {
        Source src = SourceManager.getInstance(requireContext()).getById(s.sourceId);
        return src != null ? src.getName() : s.sourceId;
    }

    /** Every enabled source of this content type, found ones first. */
    private List<Source> allSourcesOfType() {
        SourceManager mgr = SourceManager.getInstance(requireContext());
        List<Source> out = new ArrayList<>();
        java.util.Set<String> seen = new java.util.HashSet<>();
        for (MangaSource ms : currentSources) { Source s = mgr.getById(ms.sourceId); if (s != null && seen.add(s.getId())) out.add(s); }
        for (Source s : mgr.getSearchable())
            if (contentType.equals(ContentType.normalize(s.getContentType())) && seen.add(s.getId())) out.add(s);
        return out;
    }

    private MangaSource foundFor(String sourceId) {
        for (MangaSource ms : currentSources) if (ms.sourceId.equals(sourceId)) return ms;
        return null;
    }

    private void searchSourceNow(Source s, Runnable afterFound) {
        ToastManager.show(requireContext(), "Searching " + s.getName() + "…");
        vm.findInSource(s.getId(), ok -> {
            if (!isAdded()) return;
            ToastManager.show(requireContext(), ok ? "Found on " + s.getName() : "Not found on " + s.getName());
            if (ok && afterFound != null) afterFound.run();
        });
    }

    private void showSourcePicker() {
        final List<Source> all = allSourcesOfType();
        List<String> labels = new ArrayList<>();
        labels.add("Auto — best available, falls back automatically");
        for (Source s : all) {
            MangaSource ms = foundFor(s.getId());
            String lang = s.getLang() != null && !s.getLang().isEmpty() ? "  [" + s.getLang().toUpperCase() + "]" : "";
            labels.add(s.getName() + lang + (ms != null ? " · " + ms.chapterCount + " ch" + (ms.failed ? " · unavailable" : "")
                                                         : " · not found yet — tap to search"));
        }
        new AlertDialog.Builder(requireContext())
            .setTitle("Choose source (" + all.size() + ")")
            .setItems(labels.toArray(new String[0]), (d, which) -> {
                if (which == 0) { vm.chooseSource(null); return; }
                Source s = all.get(which - 1);
                if (foundFor(s.getId()) != null) vm.chooseSource(s.getId());
                else searchSourceNow(s, () -> vm.chooseSource(s.getId()));
            })
            .show();
    }

    /** Every source is listed; ones lacking this chapter are greyed out and ones not found yet can be searched. */
    private void pickSourceForChapter(Chapter c) {
        vm.sourcesOfChapter(c.id, have -> {
            if (!isAdded()) return;
            java.util.Set<String> ids = new java.util.HashSet<>();
            if (have != null) for (ChapterSource cs : have) ids.add(cs.sourceId);
            final List<Source> all = allSourcesOfType();
            if (all.isEmpty()) { ToastManager.show(requireContext(), "No sources available"); return; }
            // chapter-carrying sources first, then the rest
            java.util.Collections.sort(all, (x, y) -> Integer.compare(ids.contains(x.getId()) ? 0 : foundFor(x.getId()) != null ? 1 : 2,
                                                                      ids.contains(y.getId()) ? 0 : foundFor(y.getId()) != null ? 1 : 2));
            android.widget.ArrayAdapter<Source> ad = new android.widget.ArrayAdapter<Source>(
                    requireContext(), android.R.layout.simple_list_item_1, all) {
                @NonNull @Override public View getView(int pos, View cv, @NonNull ViewGroup parent) {
                    android.widget.TextView tv = (android.widget.TextView) super.getView(pos, cv, parent);
                    Source s = getItem(pos);
                    boolean ok = ids.contains(s.getId());
                    String lang = s.getLang() != null && !s.getLang().isEmpty() ? "  [" + s.getLang().toUpperCase() + "]" : "";
                    tv.setText(s.getName() + lang + (ok ? "" : foundFor(s.getId()) != null ? "  — not available for this chapter"
                                                                                           : "  — not found yet (tap to search)"));
                    tv.setAlpha(ok ? 1f : 0.5f);
                    return tv;
                }
            };
            new AlertDialog.Builder(requireContext())
                .setTitle(c.displayName() + " — read from (" + all.size() + ")")
                .setAdapter(ad, (d, which) -> {
                    Source s = all.get(which);
                    if (ids.contains(s.getId())) openReader(c, s.getId());
                    else if (foundFor(s.getId()) == null) searchSourceNow(s, null);
                    else ToastManager.show(requireContext(), s.getName() + " doesn't have this chapter");
                })
                .show();
        });
    }

    private void download(Chapter c) {
        if (ContentType.NOVEL.equals(contentType)) { ToastManager.show(requireContext(), "Novel downloads aren't supported yet"); return; }
        com.fountainpdl.comifountain.download.DownloadManager dm = com.fountainpdl.comifountain.download.DownloadManager.getInstance(requireContext());
        if (c.isDownloaded()) {
            new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
                .setTitle("Delete download?").setMessage(c.displayName())
                .setPositiveButton("Delete", (d, w) -> dm.deleteDownload(c))
                .setNegativeButton("Cancel", null).show();
            return;
        }
        if (dm.isDownloading(c.id)) { dm.cancel(c.id); return; }
        final String forced = vm.sourceFilter.getValue();
        final android.content.Context app = requireContext().getApplicationContext();
        new Thread(() -> dm.enqueue(mangaId, java.util.Collections.singletonList(c), forced)).start();
    }

    private static final int DL_UNSEEN = -2, DL_ALL = -1, DL_BOOKMARKED = -3;

    /** limit > 0: next N unread chapters (oldest first); DL_UNSEEN / DL_ALL / DL_BOOKMARKED select by state. */
    private void downloadBatch(int limit) {
        if (ContentType.NOVEL.equals(contentType)) { ToastManager.show(requireContext(), "Novel downloads aren't supported yet"); return; }
        java.util.List<Chapter> list = new java.util.ArrayList<>(adapter.getCurrentList());
        java.util.Collections.reverse(list); // oldest first
        java.util.List<Chapter> pick = new java.util.ArrayList<>();
        for (Chapter c : list) {
            if (c.isDownloaded()) continue;
            if (limit == DL_BOOKMARKED && !c.bookmarked) continue;
            if (limit != DL_ALL && limit != DL_BOOKMARKED && c.isRead) continue;
            pick.add(c);
        }
        if (limit > 0 && pick.size() > limit) pick = new java.util.ArrayList<>(pick.subList(0, limit));
        final java.util.List<Chapter> fin = pick;
        final String forced = vm.sourceFilter.getValue();
        final android.content.Context app = requireContext().getApplicationContext();
        new Thread(() -> {
            int n = com.fountainpdl.comifountain.download.DownloadManager.getInstance(app).enqueue(mangaId, fin, forced);
            new android.os.Handler(android.os.Looper.getMainLooper()).post(() ->
                ToastManager.show(app, n == 0 ? "Nothing to download" : "Queued " + n + " chapter" + (n == 1 ? "" : "s")));
        }).start();
    }

    // ── Chapter options + swipe gestures ─────────────────────────────────────

    private String actionLabel(String a, Chapter c) {
        switch (a) {
            case "read":     return c.isRead ? "Mark unread" : "Mark read";
            case "bookmark": return c.bookmarked ? "Remove bookmark" : "Bookmark";
            case "download": return c.isDownloaded() ? "Delete download" : "Download";
            default:         return "";
        }
    }

    private void doAction(String a, Chapter c) {
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        switch (a) {
            case "read":     if (c.isRead) repo.markChapterUnread(c.id, mangaId); else repo.markChapterRead(c.id, mangaId); break;
            case "bookmark": repo.setBookmark(c.id, !c.bookmarked); break;
            case "download": download(c); break;
            default: break;
        }
    }

    private void showChapterMenu(Chapter c) {
        List<String> labels = new ArrayList<>();
        List<Runnable> acts = new ArrayList<>();
        labels.add("Read"); acts.add(() -> openReader(c, c.isDownloaded() ? null : vm.sourceFilter.getValue()));
        labels.add(actionLabel("read", c)); acts.add(() -> doAction("read", c));
        labels.add(actionLabel("bookmark", c)); acts.add(() -> doAction("bookmark", c));
        labels.add(actionLabel("download", c)); acts.add(() -> doAction("download", c));
        labels.add("Mark previous chapters as read");
        acts.add(() -> ComiFountainApp.getInstance().getRepository().markPreviousRead(mangaId, c.number));
        labels.add("Choose source…"); acts.add(() -> pickSourceForChapter(c));
        new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
            .setTitle(c.displayName())
            .setItems(labels.toArray(new String[0]), (d, w) -> acts.get(w).run()).show();
    }

    private void attachSwipe() {
        final AppPreferences prefs = AppPreferences.getInstance(requireContext());
        final android.content.Context ctx = requireContext();
        final android.graphics.Paint bg = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
        final android.graphics.Paint tx = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
        bg.setColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorPrimaryContainer));
        tx.setColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorOnPrimaryContainer));
        tx.setTextSize(14 * ctx.getResources().getDisplayMetrics().scaledDensity);
        tx.setFakeBoldText(true);
        new androidx.recyclerview.widget.ItemTouchHelper(new androidx.recyclerview.widget.ItemTouchHelper.SimpleCallback(0,
                androidx.recyclerview.widget.ItemTouchHelper.LEFT | androidx.recyclerview.widget.ItemTouchHelper.RIGHT) {
            @Override public boolean onMove(@NonNull androidx.recyclerview.widget.RecyclerView r, @NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder a, @NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder b) { return false; }
            private String actionFor(int dir) {
                return dir == androidx.recyclerview.widget.ItemTouchHelper.LEFT ? prefs.getSwipeLeft() : prefs.getSwipeRight();
            }
            @Override public int getSwipeDirs(@NonNull androidx.recyclerview.widget.RecyclerView r, @NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder h) {
                int d = 0;
                if (!"none".equals(prefs.getSwipeLeft()))  d |= androidx.recyclerview.widget.ItemTouchHelper.LEFT;
                if (!"none".equals(prefs.getSwipeRight())) d |= androidx.recyclerview.widget.ItemTouchHelper.RIGHT;
                return d;
            }
            @Override public float getSwipeThreshold(@NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder h) { return 0.35f; }
            @Override public void onSwiped(@NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder h, int dir) {
                int pos = h.getBindingAdapterPosition();
                if (pos == androidx.recyclerview.widget.RecyclerView.NO_POSITION) return;
                Chapter c = adapter.getCurrentList().get(pos);
                doAction(actionFor(dir), c);
                adapter.notifyItemChanged(pos);   // snap the row back
            }
            @Override public void onChildDraw(@NonNull android.graphics.Canvas cv, @NonNull androidx.recyclerview.widget.RecyclerView r,
                    @NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder h, float dX, float dY, int state, boolean active) {
                View v = h.itemView;
                int pos = h.getBindingAdapterPosition();
                if (dX != 0 && pos >= 0 && pos < adapter.getCurrentList().size()) {
                    boolean right = dX > 0;
                    String label = actionLabel(actionFor(right ? androidx.recyclerview.widget.ItemTouchHelper.RIGHT : androidx.recyclerview.widget.ItemTouchHelper.LEFT),
                                               adapter.getCurrentList().get(pos));
                    if (right) cv.drawRect(v.getLeft(), v.getTop(), v.getLeft() + dX, v.getBottom(), bg);
                    else       cv.drawRect(v.getRight() + dX, v.getTop(), v.getRight(), v.getBottom(), bg);
                    float ty = v.getTop() + v.getHeight() / 2f - (tx.descent() + tx.ascent()) / 2f;
                    float pad = 24 * ctx.getResources().getDisplayMetrics().density;
                    if (right) cv.drawText(label, v.getLeft() + pad, ty, tx);
                    else cv.drawText(label, v.getRight() - pad - tx.measureText(label), ty, tx);
                }
                super.onChildDraw(cv, r, h, dX, dY, state, active);
            }
        }).attachToRecyclerView(binding.chapterRecycler);
    }

    private void showDownloadMenu() {
        String[] o = {"Next chapter", "Next 5 chapters", "Next 10 chapters", "Next 25 chapters", "Unread", "Bookmarked", "All chapters", "Open Downloads"};
        int[] v = {1, 5, 10, 25, DL_UNSEEN, DL_BOOKMARKED, DL_ALL, 0};
        new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
            .setTitle("Download").setItems(o, (d, w) -> {
                if (v[w] != 0) downloadBatch(v[w]);
                else ((com.fountainpdl.comifountain.MainActivity) requireActivity()).pushFragment(
                    new com.fountainpdl.comifountain.ui.downloads.DownloadsFragment(), "downloads");
            }).show();
    }

    private void continueReading() {
        Chapter target = null;
        // list is newest-first; the first unread from the oldest end is the "continue" chapter
        for (int i = currentChapters.size() - 1; i >= 0; i--) {   // a chapter you started wins over untouched ones
            Chapter c = currentChapters.get(i);
            if (!c.isRead && c.lastPageRead > 0) { target = c; break; }
        }
        for (int i = currentChapters.size() - 1; target == null && i >= 0; i--) {
            if (!currentChapters.get(i).isRead) { target = currentChapters.get(i); break; }
        }
        if (target == null && !currentChapters.isEmpty()) target = currentChapters.get(0);
        if (target != null) openReader(target, vm.sourceFilter.getValue());
    }

    private void refreshTrackLabel() {
        if (binding == null) return;
        com.fountainpdl.comifountain.track.TrackerStore.Entry e = com.fountainpdl.comifountain.track.TrackerStore.get(requireContext(), mangaId);
        binding.trackBtn.setText(e == null ? "Track" : e.summary());
        binding.trackBtn.setOnClickListener(v -> {
            String t = binding.detailTitle.getText() == null ? "" : binding.detailTitle.getText().toString();
            com.fountainpdl.comifountain.track.TrackDialog.show(requireContext(), mangaId, t, this::refreshTrackLabel);
        });
    }

    @Override public void onResume() { super.onResume(); refreshTrackLabel(); }

    private void updateContinueLabel() {
        boolean any = false, all = !currentChapters.isEmpty();
        for (Chapter c : currentChapters) { if (c.isRead) any = true; else all = false; }
        binding.continueBtn.setVisibility(currentChapters.isEmpty() ? View.GONE : View.VISIBLE);
        binding.continueBtn.setText(all ? "Read again" : any ? "Continue reading" : "Start reading");
    }

    private void openReader(Chapter chapter, @Nullable String forcedSource) {
        if (!(getActivity() instanceof MainActivity)) return;
        if (chapter.isDownloaded()) forcedSource = null;   // downloaded = read the saved pages, no source involved
        Fragment f = ContentType.NOVEL.equals(contentType)
            ? NovelReaderFragment.newInstance(mangaId, chapter.id, forcedSource)
            : ReaderFragment.newInstance(mangaId, chapter.id, forcedSource);
        ((MainActivity) getActivity()).pushFragment(f, "reader_" + chapter.id);
    }

    private String capitalize(String s) {
        return s == null || s.isEmpty() ? s : Character.toUpperCase(s.charAt(0)) + s.substring(1);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_16
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/downloads/DownloadsFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/downloads/DownloadsFragment.java' <<'CF_EOF_17'
package com.fountainpdl.comifountain.ui.downloads;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageButton;
import android.widget.TextView;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.DownloadedChapter;
import com.fountainpdl.comifountain.databinding.FragmentDownloadsBinding;
import com.fountainpdl.comifountain.download.DownloadManager;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.progressindicator.LinearProgressIndicator;
import com.google.android.material.tabs.TabLayout;
import java.util.ArrayList;
import java.util.List;

/** Queue (live progress, cancel/retry) and Downloaded (read offline, delete) pages. */
public class DownloadsFragment extends Fragment {

    private FragmentDownloadsBinding b;
    private DownloadManager dm;
    private final List<DownloadManager.Item> queue = new ArrayList<>();
    private final List<DownloadedChapter> done = new ArrayList<>();
    private boolean showQueue = true;
    private Adapter adapter;

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup c, @Nullable Bundle s) {
        b = FragmentDownloadsBinding.inflate(inf, c, false);
        return b.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        dm = DownloadManager.getInstance(requireContext());
        b.dlBack.setOnClickListener(x -> requireActivity().getOnBackPressedDispatcher().onBackPressed());
        b.dlClear.setOnClickListener(x -> dm.clearFinished());
        b.dlTabs.addTab(b.dlTabs.newTab().setText("Queue"));
        b.dlTabs.addTab(b.dlTabs.newTab().setText("Downloaded"));
        b.dlTabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(TabLayout.Tab t) { showQueue = t.getPosition() == 0; refresh(); }
            @Override public void onTabUnselected(TabLayout.Tab t) {}
            @Override public void onTabReselected(TabLayout.Tab t) {}
        });
        adapter = new Adapter();
        b.dlRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        b.dlRecycler.setAdapter(adapter);
        dm.items().observe(getViewLifecycleOwner(), list -> {
            queue.clear();
            for (DownloadManager.Item i : list) if (i.status != DownloadManager.Status.DONE) queue.add(i);
            refresh();
        });
        com.fountainpdl.comifountain.security.PinManager.observe(getViewLifecycleOwner(), ComiFountainApp.getInstance().getRepository().observeDownloaded(), list -> {
            done.clear();
            if (list != null) for (DownloadedChapter d : list) {
                if (!com.fountainpdl.comifountain.security.PinManager.galleriesVisible()
                        && com.fountainpdl.comifountain.sources.ContentType.GALLERY.equals(d.contentType)) continue;
                done.add(d);
            }
            refresh();
        });
    }

    private void refresh() {
        if (b == null) return;
        int n = showQueue ? queue.size() : done.size();
        b.dlEmpty.setVisibility(n == 0 ? View.VISIBLE : View.GONE);
        b.dlEmpty.setText(showQueue ? "Nothing downloading.\nUse the Download button on a title to queue chapters."
                                    : "No downloaded chapters yet.");
        b.dlClear.setVisibility(showQueue ? View.VISIBLE : View.GONE);
        adapter.notifyDataSetChanged();
    }

    private class Adapter extends RecyclerView.Adapter<Adapter.VH> {
        @NonNull @Override
        public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
            return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_download, p, false));
        }
        @Override public int getItemCount() { return showQueue ? queue.size() : done.size(); }

        @Override
        public void onBindViewHolder(@NonNull VH h, int pos) {
            if (showQueue) bindQueue(h, queue.get(pos)); else bindDone(h, done.get(pos));
        }

        private void bindQueue(VH h, DownloadManager.Item it) {
            h.manga.setText(it.mangaTitle);
            h.chapter.setText(it.chapterTitle);
            h.itemView.setOnClickListener(null);
            h.bar.setVisibility(View.VISIBLE);
            switch (it.status) {
                case DOWNLOADING:
                    if (it.total > 0) { h.bar.setIndeterminate(false); h.bar.setProgressCompat(it.done * 100 / it.total, true); }
                    else h.bar.setIndeterminate(true);
                    h.status.setText(it.total > 0 ? "Downloading " + it.done + " / " + it.total + " pages" : "Starting…");
                    h.action.setImageResource(R.drawable.ic_close);
                    h.action.setOnClickListener(x -> dm.cancel(it.chapterId));
                    break;
                case ERROR:
                    h.bar.setVisibility(View.GONE);
                    h.status.setText("Failed: " + (it.error != null ? it.error : "unknown error") + " — tap ↻ to retry");
                    h.action.setImageResource(R.drawable.ic_refresh);
                    h.action.setOnClickListener(x -> dm.retry(it.chapterId));
                    break;
                default:
                    h.bar.setIndeterminate(true);
                    h.status.setText("Waiting…");
                    h.action.setImageResource(R.drawable.ic_close);
                    h.action.setOnClickListener(x -> dm.cancel(it.chapterId));
            }
        }

        private void bindDone(VH h, DownloadedChapter d) {
            h.manga.setText(d.mangaTitle);
            h.chapter.setText(d.chapter.displayName());
            h.bar.setVisibility(View.GONE);
            h.status.setText("Downloaded · tap to read offline");
            h.action.setImageResource(R.drawable.ic_close);
            h.action.setOnClickListener(x -> new MaterialAlertDialogBuilder(requireContext())
                .setTitle("Delete download?").setMessage(d.mangaTitle + " — " + d.chapter.displayName())
                .setPositiveButton("Delete", (dlg, w) -> dm.deleteDownload(d.chapter))
                .setNegativeButton("Cancel", null).show());
            h.itemView.setOnClickListener(x -> ((MainActivity) requireActivity()).pushFragment(
                ReaderFragment.newInstance(d.chapter.mangaId, d.chapter.id), "reader"));
        }

        class VH extends RecyclerView.ViewHolder {
            TextView manga, chapter, status; LinearProgressIndicator bar; ImageButton action;
            VH(View v) { super(v);
                manga = v.findViewById(R.id.dl_manga); chapter = v.findViewById(R.id.dl_chapter);
                status = v.findViewById(R.id.dl_status); bar = v.findViewById(R.id.dl_bar);
                action = v.findViewById(R.id.dl_action); }
        }
    }

    @Override public void onDestroyView() { super.onDestroyView(); b = null; }
}
CF_EOF_17
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/history/HistoryFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/history/HistoryFragment.java' <<'CF_EOF_18'
package com.fountainpdl.comifountain.ui.history;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.HistoryItem;
import com.fountainpdl.comifountain.databinding.FragmentHistoryBinding;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import com.fountainpdl.comifountain.ui.updates.RecentsAdapter;
import java.text.SimpleDateFormat;
import java.util.*;

/** One row per title: the chapter you read last, grouped by day. Tap resumes; the X removes it from history. */
public class HistoryFragment extends Fragment {

    private FragmentHistoryBinding binding;
    private static final SimpleDateFormat DAY = new SimpleDateFormat("dd MMM yyyy", Locale.getDefault());
    private static final SimpleDateFormat TIME = new SimpleDateFormat("HH:mm", Locale.getDefault());

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentHistoryBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();

        binding.clearHistoryBtn.setOnClickListener(v ->
            new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
                .setTitle("Clear history?").setMessage("This removes your reading history (read marks are kept).")
                .setPositiveButton("Clear", (d, w) -> repo.clearHistory())
                .setNegativeButton("Cancel", null).show());

        RecentsAdapter adapter = new RecentsAdapter(new RecentsAdapter.Listener() {
            @Override public void onOpen(RecentsAdapter.Row r) {
                if (getActivity() instanceof MainActivity)
                    ((MainActivity) getActivity()).pushFragment(ReaderFragment.newInstance(r.mangaId, r.chapterId), "reader");
            }
            @Override public void onAction(RecentsAdapter.Row r) { if (r.tag instanceof Integer) repo.deleteHistory((Integer) r.tag); }
        });
        binding.historyRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.historyRecycler.setAdapter(adapter);

        com.fountainpdl.comifountain.security.PinManager.observe(getViewLifecycleOwner(), repo.getHistoryItems(), list -> {
            if (list == null) return;
            List<RecentsAdapter.Row> rows = new ArrayList<>();
            String last = null;
            for (HistoryItem h : list) {
                if (!com.fountainpdl.comifountain.security.PinManager.galleriesVisible()
                        && com.fountainpdl.comifountain.sources.ContentType.GALLERY.equals(h.contentType)) continue;
                String day = DAY.format(new Date(h.entry.readAt));
                if (!day.equals(last)) { RecentsAdapter.Row hd = new RecentsAdapter.Row(); hd.header = day; rows.add(hd); last = day; }
                RecentsAdapter.Row r = new RecentsAdapter.Row();
                r.mangaId = h.entry.mangaId; r.chapterId = h.entry.chapterId; r.cover = h.mangaCover;
                r.title = h.mangaTitle; r.chapter = h.chapterName(); r.sub = TIME.format(new Date(h.entry.readAt));
                r.unread = false; r.tag = h.entry.id; r.actionIcon = R.drawable.ic_close;
                rows.add(r);
            }
            adapter.submit(rows);
            binding.historyEmpty.setVisibility(rows.isEmpty() ? View.VISIBLE : View.GONE);
            binding.clearHistoryBtn.setVisibility(rows.isEmpty() ? View.GONE : View.VISIBLE);
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_18
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/library/CategoriesFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/library/CategoriesFragment.java' <<'CF_EOF_19'
package com.fountainpdl.comifountain.ui.library;

import android.view.*;
import android.widget.*;
import androidx.lifecycle.LiveData;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Category;
import com.fountainpdl.comifountain.ui.settings.BaseSettingsSubFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import java.util.List;

/** Mihon-style category manager: add, rename, reorder and delete library categories. */
public class CategoriesFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Categories"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        LiveData<List<Category>> live = repo.getCategories();
        live.observe(getViewLifecycleOwner(), cats -> {
            c.removeAllViews();
            SettingsKit.action(ctx, c, "Add category", "Group titles, e.g. Reading, Favourites", R.drawable.ic_add, v -> nameDialog(null, repo));
            if (cats == null || cats.isEmpty()) {
                SettingsKit.action(ctx, c, "No categories yet", "Create one, then long-press a title in the library to file it", 0, null);
                return;
            }
            for (int i = 0; i < cats.size(); i++) {
                final int idx = i;
                Category cat = cats.get(i);
                LinearLayout row = new LinearLayout(ctx);
                row.setOrientation(LinearLayout.HORIZONTAL);
                row.setGravity(Gravity.CENTER_VERTICAL);
                LinearLayout holder = new LinearLayout(ctx);
                holder.setOrientation(LinearLayout.VERTICAL);
                SettingsKit.action(ctx, holder, cat.name, null, R.drawable.ic_label, v -> nameDialog(cat, repo));
                row.addView(holder, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                row.addView(btn(ctx, R.drawable.ic_arrow_up, "Move up", () -> repo.moveCategory(cats, idx, -1)));
                row.addView(btn(ctx, R.drawable.ic_arrow_down, "Move down", () -> repo.moveCategory(cats, idx, +1)));
                row.addView(btn(ctx, R.drawable.ic_delete, "Delete", () ->
                    new MaterialAlertDialogBuilder(ctx).setTitle("Delete \"" + cat.name + "\"?")
                        .setMessage("Titles stay in your library; only the category goes away.")
                        .setPositiveButton("Delete", (d, w) -> repo.deleteCategory(cat))
                        .setNegativeButton("Cancel", null).show()));
                c.addView(row);
            }
        });
    }

    private ImageButton btn(android.content.Context ctx, int icon, String desc, Runnable r) {
        ImageButton b = new ImageButton(ctx);
        b.setImageResource(icon);
        b.setBackgroundResource(android.R.color.transparent);
        b.setContentDescription(desc);
        b.setTooltipText(desc);
        b.setLayoutParams(new LinearLayout.LayoutParams(SettingsKit.dp(ctx, 44), SettingsKit.dp(ctx, 44)));
        b.setOnClickListener(v -> r.run());
        return b;
    }

    private void nameDialog(Category existing, MangaRepository repo) {
        android.content.Context ctx = requireContext();
        EditText et = new EditText(ctx);
        et.setSingleLine(true);
        et.setHint("Category name");
        if (existing != null) { et.setText(existing.name); et.setSelection(existing.name.length()); }
        FrameLayout box = new FrameLayout(ctx);
        int p = SettingsKit.dp(ctx, 20);
        box.setPadding(p, SettingsKit.dp(ctx, 8), p, 0);
        box.addView(et);
        new MaterialAlertDialogBuilder(ctx)
            .setTitle(existing == null ? "New category" : "Rename category")
            .setView(box)
            .setPositiveButton("OK", (d, w) -> {
                String name = et.getText().toString().trim();
                if (name.isEmpty()) return;
                if (existing == null) repo.addCategory(name); else repo.renameCategory(existing, name);
            })
            .setNegativeButton("Cancel", null).show();
    }
}
CF_EOF_19
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/library/LibraryDisplaySheet.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/library/LibraryDisplaySheet.java' <<'CF_EOF_20'
package com.fountainpdl.comifountain.ui.library;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import com.google.android.material.tabs.TabLayout;

/** Mihon-style Filter / Sort / Display sheet for the library. Changes apply immediately through the callback. */
public class LibraryDisplaySheet extends BottomSheetDialogFragment {
    public interface Cb { void onChanged(); }
    private Cb cb;
    private static int lastTab = 0;
    public static LibraryDisplaySheet create(Cb cb) { LibraryDisplaySheet s = new LibraryDisplaySheet(); s.cb = cb; return s; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        android.content.Context c = requireContext();
        LinearLayout root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);
        TabLayout tabs = new TabLayout(c);
        tabs.addTab(tabs.newTab().setText("Filter"));
        tabs.addTab(tabs.newTab().setText("Sort"));
        tabs.addTab(tabs.newTab().setText("Display"));
        root.addView(tabs);
        ScrollView sv = new ScrollView(c);
        LinearLayout body = new LinearLayout(c);
        body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(0, 0, 0, SettingsKit.dp(c, 16));
        sv.addView(body);
        root.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, SettingsKit.dp(c, 340)));
        tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(TabLayout.Tab t) { lastTab = t.getPosition(); fill(body, lastTab); }
            @Override public void onTabUnselected(TabLayout.Tab t) { }
            @Override public void onTabReselected(TabLayout.Tab t) { }
        });
        TabLayout.Tab t = tabs.getTabAt(lastTab);
        if (t != null) t.select();
        fill(body, lastTab);
        return root;
    }

    private void fill(LinearLayout body, int tab) {
        body.removeAllViews();
        android.content.Context c = requireContext();
        AppPreferences p = AppPreferences.getInstance(c);
        Runnable fire = () -> { if (cb != null) cb.onChanged(); };
        if (tab == 0) {
            SettingsKit.toggle(c, body, "Unread only", "Hide titles with nothing left to read", p.isLibUnreadOnly(), v -> { p.setLibUnreadOnly(v); fire.run(); });
        } else if (tab == 1) {
            SettingsKit.choice(c, body, "Sort by", new String[]{"Recently read", "Title (A–Z)", "Unread count", "Recently added"},
                new String[]{"recent", "title", "unread", "added"}, p::getLibSort, p::setLibSort, fire);
        } else {
            SettingsKit.choice(c, body, "Display", new String[]{"Grid", "List"}, new String[]{"grid", "list"}, p::getLibDisplay, p::setLibDisplay, fire);
            SettingsKit.slider(c, body, "Columns (grid)", 2, 6, 1, p::getLibraryCols, v -> { p.setLibraryCols(v); fire.run(); }, "");
            SettingsKit.toggle(c, body, "Compact grid", "Smaller covers, title on the cover", p.isLibCompact(), v -> { p.setLibCompact(v); fire.run(); });
        }
    }
}
CF_EOF_20
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/library/LibraryFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/library/LibraryFragment.java' <<'CF_EOF_21'
package com.fountainpdl.comifountain.ui.library;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.*;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.databinding.FragmentLibraryBinding;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.detail.MangaDetailFragment;

public class LibraryFragment extends Fragment {

    private FragmentLibraryBinding binding;
    private LibraryViewModel viewModel;
    private MangaGridAdapter adapter;
    private AppPreferences prefs;
    private boolean isGrid = true;

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentLibraryBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        prefs     = AppPreferences.getInstance(requireContext());
        viewModel = new ViewModelProvider(this).get(LibraryViewModel.class);
        isGrid    = "grid".equals(prefs.getLibDisplay());

        setupAdapter();
        setupToggles();

        setupTabs();
        pinListener = () -> { if (binding == null) return; setupTabs(); updateLockButton(); };
        com.fountainpdl.comifountain.security.PinManager.addListener(pinListener);
        binding.unlockBtn.setOnClickListener(x -> com.fountainpdl.comifountain.security.PinDialog.show(
            getParentFragmentManager(), com.fountainpdl.comifountain.security.PinDialog.Mode.VERIFY, "Unlock galleries",
            new com.fountainpdl.comifountain.security.PinDialog.Callback() {
                @Override public void onSuccess() { com.fountainpdl.comifountain.security.PinManager.unlock(); }
            }));
        updateLockButton();
        setupCategories();
        binding.filterBtn.setOnClickListener(x -> LibraryDisplaySheet.create(() -> {
            if (binding == null) return;
            isGrid = "grid".equals(prefs.getLibDisplay());
            adapter.setUnreadOnly(prefs.isLibUnreadOnly());
            applyLayout();
            viewModel.setType(viewModel.getType());        // re-read the list so the new sort order applies
        }).show(getChildFragmentManager(), "lib_display"));
        adapter.setUnreadOnly(prefs.isLibUnreadOnly());
        binding.swipeRefresh.setOnRefreshListener(() ->
            new com.fountainpdl.comifountain.search.LibraryUpdater(requireContext(),
                    ((com.fountainpdl.comifountain.ComiFountainApp) requireActivity().getApplication()).getRepository())
                .run((titles, added) -> {
                    if (binding == null) return;
                    binding.swipeRefresh.setRefreshing(false);
                    com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext(),
                        added > 0 ? added + " new chapters" : "Library is up to date");
                }));
        binding.searchLibrary.addTextChangedListener(new android.text.TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int st, int c, int a) {}
            @Override public void onTextChanged(CharSequence s, int st, int b, int c) {
                adapter.filter(s.toString());
            }
            @Override public void afterTextChanged(android.text.Editable s) {}
        });

        viewModel.getLibraryOfType().observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            adapter.setFullList(list);
            binding.emptyState.setVisibility(list.isEmpty() ? View.VISIBLE : View.GONE);
            binding.libraryCount.setText(list.size() + " titles");
        });
    }

    private void setupTabs() {
        boolean adult = prefs.isShow18Plus() && com.fountainpdl.comifountain.security.PinManager.galleriesVisible();
        binding.libraryTabs.removeAllTabs();
        binding.libraryTabs.clearOnTabSelectedListeners();
        java.util.List<String> types = new java.util.ArrayList<>();
        types.add(com.fountainpdl.comifountain.sources.ContentType.MANGA);
        if (adult) types.add(com.fountainpdl.comifountain.sources.ContentType.GALLERY);
        types.add(com.fountainpdl.comifountain.sources.ContentType.NOVEL);
        // galleries are hidden again if 18+ was switched off
        if (!types.contains(viewModel.getType())) viewModel.setType(types.get(0));
        for (String t : types) {
            com.google.android.material.tabs.TabLayout.Tab tab =
                binding.libraryTabs.newTab().setText(com.fountainpdl.comifountain.sources.ContentType.label(t)).setTag(t);
            binding.libraryTabs.addTab(tab, t.equals(viewModel.getType()));
        }
        binding.libraryTabs.addOnTabSelectedListener(new com.google.android.material.tabs.TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(com.google.android.material.tabs.TabLayout.Tab t) { viewModel.setType((String) t.getTag()); }
            @Override public void onTabUnselected(com.google.android.material.tabs.TabLayout.Tab t) {}
            @Override public void onTabReselected(com.google.android.material.tabs.TabLayout.Tab t) {}
        });
    }

    private void setupAdapter() {
        adapter = new MangaGridAdapter(new MangaGridAdapter.Listener() {
            @Override public void onClick(Manga m)     { openDetail(m); }
            @Override public void onLongClick(Manga m) { showOptions(m); }
        });
        applyLayout();
        binding.libraryRecycler.setAdapter(adapter);
        binding.libraryRecycler.setHasFixedSize(true);
    }

    private void applyLayout() {
        int cols = prefs.getLibraryCols();
        if (isGrid) {
            binding.libraryRecycler.setLayoutManager(new GridLayoutManager(requireContext(), cols));
        } else {
            binding.libraryRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        }
        adapter.setDisplayMode(isGrid, prefs.isLibCompact());
    }

    private void setupToggles() {
        binding.toggleGrid.setOnClickListener(v -> {
            isGrid = true;
            prefs.setLibDisplay("grid");
            applyLayout();
        });
        binding.downloadsBtn.setOnClickListener(v ->
            ((com.fountainpdl.comifountain.MainActivity) requireActivity()).pushFragment(
                new com.fountainpdl.comifountain.ui.downloads.DownloadsFragment(), "downloads"));
        binding.toggleList.setOnClickListener(v -> {
            isGrid = false;
            prefs.setLibDisplay("list");
            applyLayout();
        });
    }

    private void openDetail(Manga manga) {
        if (getActivity() instanceof MainActivity)
            ((MainActivity) getActivity()).pushFragment(
                MangaDetailFragment.newInstance(manga.id), "detail_" + manga.id);
    }

    private void showOptions(Manga manga) {
        new androidx.appcompat.app.AlertDialog.Builder(requireContext())
            .setTitle(manga.title)
            .setItems(new String[]{
                "Remove from library", "Mark all read",
                "Mark all unread", "Categories…"
            }, (d, which) -> {
                switch (which) {
                    case 0: viewModel.removeFromLibrary(manga.id); break;
                    case 1: viewModel.markAllRead(manga.id);      break;
                    case 2: viewModel.markAllUnread(manga.id);    break;
                    case 3: showCategoryPicker(manga);            break;
                }
            }).show();
    }

    private void showCategoryPicker(Manga manga) {
        viewModel.getCategories().observe(getViewLifecycleOwner(), cats -> {
            if (cats == null || cats.isEmpty()) {
                com.fountainpdl.comifountain.ui.common.ToastManager
                    .show(requireContext(), "No categories yet. Create one in More → Categories.");
                return;
            }
            String[] names = cats.stream()
                .map(c -> c.name).toArray(String[]::new);
            boolean[] checked = new boolean[cats.size()];
            // Pre-check existing
            if (manga.categories != null) {
                for (int i = 0; i < cats.size(); i++) {
                    checked[i] = manga.categories.contains(cats.get(i).name);
                }
            }
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Move to Category")
                .setMultiChoiceItems(names, checked, (d, which, isChecked) -> checked[which] = isChecked)
                .setPositiveButton("Apply", (d, w) -> {
                    java.util.List<String> selected = new java.util.ArrayList<>();
                    for (int i = 0; i < cats.size(); i++) if (checked[i]) selected.add(cats.get(i).name);
                    viewModel.updateCategories(manga.id, selected);
                })
                .setNegativeButton("Cancel", null)
                .show();
        });
    }

    private Runnable pinListener;
    private String selectedCategory = "";

    /** Category chips under the type tabs ("All" plus each category); hidden while there are none. */
    private void setupCategories() {
        viewModel.getCategories().observe(getViewLifecycleOwner(), cats -> {
            if (binding == null) return;
            binding.categoryChips.removeAllViews();
            boolean any = cats != null && !cats.isEmpty();
            binding.categoryScroll.setVisibility(any ? View.VISIBLE : View.GONE);
            if (!any) { selectedCategory = ""; adapter.setCategory(""); return; }
            boolean found = selectedCategory.isEmpty();
            addChip("All", "");
            for (com.fountainpdl.comifountain.data.model.Category c : cats) {
                addChip(c.name, c.name);
                if (c.name.equals(selectedCategory)) found = true;
            }
            if (!found) { selectedCategory = ""; adapter.setCategory(""); }
        });
    }

    private void addChip(String label, String value) {
        com.google.android.material.chip.Chip chip = new com.google.android.material.chip.Chip(requireContext());
        chip.setText(label);
        chip.setCheckable(true);
        chip.setId(View.generateViewId());
        chip.setChecked(value.equals(selectedCategory));
        chip.setOnClickListener(v -> { selectedCategory = value; adapter.setCategory(value); });
        binding.categoryChips.addView(chip);
    }

    private void updateLockButton() {
        if (binding == null) return;
        boolean show = prefs.isShow18Plus() && com.fountainpdl.comifountain.security.PinManager.isLocked(requireContext());
        binding.unlockBtn.setVisibility(show ? View.VISIBLE : View.GONE);
    }

    @Override public void onDestroyView() {
        com.fountainpdl.comifountain.security.PinManager.removeListener(pinListener);
        super.onDestroyView(); binding = null;
    }
}
CF_EOF_21
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/library/MangaGridAdapter.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/library/MangaGridAdapter.java' <<'CF_EOF_22'
package com.fountainpdl.comifountain.ui.library;

import android.view.*;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.*;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.*;

public class MangaGridAdapter extends RecyclerView.Adapter<MangaGridAdapter.VH> {

    public interface Listener {
        void onClick(Manga m);
        void onLongClick(Manga m);
    }

    private static final int VIEW_GRID    = 0;
    private static final int VIEW_LIST    = 1;
    private static final int VIEW_COMPACT = 2;

    private final Listener listener;
    private List<Manga> fullList    = new ArrayList<>();
    private List<Manga> displayList = new ArrayList<>();
    private int viewType = VIEW_GRID;

    public MangaGridAdapter(Listener listener) { this.listener = listener; }

    public void setFullList(List<Manga> list) {
        fullList    = list != null ? new ArrayList<>(list) : new ArrayList<>();
        sortList(fullList);
        rebuild();
    }

    private static void sortList(List<Manga> l) {
        String mode = com.fountainpdl.comifountain.preference.AppPreferences
            .getInstance(com.fountainpdl.comifountain.ComiFountainApp.getInstance()).getLibSort();
        if ("title".equals(mode)) java.util.Collections.sort(l, (a, b) -> String.valueOf(a.title).compareToIgnoreCase(String.valueOf(b.title)));
        else if ("unread".equals(mode)) java.util.Collections.sort(l, (a, b) -> Integer.compare(b.unreadCount, a.unreadCount));
        else if ("added".equals(mode)) java.util.Collections.sort(l, (a, b) -> Long.compare(b.addedDate, a.addedDate));
        // "recent": the query already orders by last read
    }

    public void submitList(List<Manga> list) { setFullList(list); }

    private String query = "", category = "";
    private boolean unreadOnly = false;

    public void filter(String q) { query = q == null ? "" : q; rebuild(); }
    public void setCategory(String c) { category = c == null ? "" : c; rebuild(); }
    public void setUnreadOnly(boolean b) { unreadOnly = b; rebuild(); }
    public int shownCount() { return displayList.size(); }

    private void rebuild() {
        String q = query.toLowerCase();
        displayList = new ArrayList<>();
        for (Manga m : fullList) {
            if (!q.isEmpty() && (m.title == null || !m.title.toLowerCase().contains(q))) continue;
            if (!category.isEmpty() && (m.categories == null || !m.categories.contains(category))) continue;
            if (unreadOnly && m.unreadCount <= 0) continue;
            displayList.add(m);
        }
        notifyDataSetChanged();
    }

    public void setDisplayMode(boolean grid, boolean compact) {
        viewType = compact ? VIEW_COMPACT : grid ? VIEW_GRID : VIEW_LIST;
        notifyDataSetChanged();
    }

    @Override public int getItemViewType(int pos) { return viewType; }
    @Override public int getItemCount()           { return displayList.size(); }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int type) {
        int layout = type == VIEW_LIST    ? R.layout.item_manga_list
                   : type == VIEW_COMPACT ? R.layout.item_manga_compact
                   :                        R.layout.item_manga_card;
        return new VH(LayoutInflater.from(p.getContext()).inflate(layout, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Manga m = displayList.get(pos);
        if (h.title      != null) h.title.setText(m.title);
        if (h.sourceName != null) h.sourceName.setText(m.sourceName);
        if (h.status     != null) h.status.setText(m.status != null ? m.status : "");
        if (h.badge      != null) {
            boolean showBadge = m.unreadCount > 0 && com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.itemView.getContext()).isShowUnread();
            h.badge.setVisibility(showBadge ? View.VISIBLE : View.GONE);
            if (showBadge) h.badge.setText(String.valueOf(m.unreadCount));
        }
        if (h.itemView instanceof com.google.android.material.card.MaterialCardView) {
            com.fountainpdl.comifountain.preference.AppPreferences ap = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.itemView.getContext());
            ((com.google.android.material.card.MaterialCardView) h.itemView).setRadius(ap.getCoverRadius() * h.itemView.getResources().getDisplayMetrics().density);
            View bar = h.itemView.findViewById(R.id.manga_title_bar);
            if (bar != null) bar.setVisibility(ap.isTitleOverlay() ? View.VISIBLE : View.GONE);
        }
        if (h.cover != null)
            GlideManager.loadCover(h.cover.getContext(), m.cover, h.cover);

        h.itemView.setOnClickListener(v -> listener.onClick(m));
        h.itemView.setOnLongClickListener(v -> { listener.onLongClick(m); return true; });
    }

    static class VH extends RecyclerView.ViewHolder {
        ImageView cover; TextView title, badge, sourceName, status;
        VH(View v) {
            super(v);
            cover      = v.findViewById(R.id.manga_cover);
            title      = v.findViewById(R.id.manga_title);
            badge      = v.findViewById(R.id.manga_unread_badge);
            sourceName = v.findViewById(R.id.manga_source);
            status     = v.findViewById(R.id.manga_status);
        }
    }
}
CF_EOF_22
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/more/MoreFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/more/MoreFragment.java' <<'CF_EOF_23'
package com.fountainpdl.comifountain.ui.more;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;
import com.fountainpdl.comifountain.ui.settings.*;

/** Mihon-style "More" tab: logo, Downloaded only / Incognito switches, then a plain list of destinations. */
public class MoreFragment extends Fragment {

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater i, @Nullable ViewGroup c, @Nullable Bundle s) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);
        ScrollView sv = new ScrollView(ctx);
        sv.setFillViewport(true);
        LinearLayout root = new LinearLayout(ctx);
        root.setOrientation(LinearLayout.VERTICAL);
        sv.addView(root);

        ImageView logo = new ImageView(ctx);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setAdjustViewBounds(true);
        logo.setContentDescription("ComiFountain");
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(SettingsKit.dp(ctx, 200), SettingsKit.dp(ctx, 150));
        lp.gravity = Gravity.CENTER_HORIZONTAL;
        lp.topMargin = SettingsKit.dp(ctx, 24); lp.bottomMargin = SettingsKit.dp(ctx, 12);
        logo.setScaleType(ImageView.ScaleType.FIT_CENTER);
        root.addView(logo, lp);
        addDivider(ctx, root);

        LinearLayout toggles = new LinearLayout(ctx);
        toggles.setOrientation(LinearLayout.VERTICAL);
        root.addView(toggles);
        SettingsKit.toggle(ctx, toggles, "Downloaded only", "Filters all entries to those you have downloaded", R.drawable.ic_offline,
            p.isDownloadedOnly(), p::setDownloadedOnly);
        SettingsKit.toggle(ctx, toggles, "Incognito mode", "Pauses reading history", R.drawable.ic_incognito,
            p.isIncognito(), p::setIncognito);
        pinHolder = new LinearLayout(ctx);
        pinHolder.setOrientation(LinearLayout.VERTICAL);
        root.addView(pinHolder);
        fillPin(ctx);
        pinListener = () -> { if (isAdded()) fillPin(requireContext()); };
        com.fountainpdl.comifountain.security.PinManager.addListener(pinListener);
        addDivider(ctx, root);

        LinearLayout list = new LinearLayout(ctx);
        list.setOrientation(LinearLayout.VERTICAL);
        root.addView(list);
        SettingsKit.action(ctx, list, "Download queue", "Pending and finished downloads", R.drawable.ic_cloud_download,
            x -> open(new DownloadsFragment(), "downloads"));
        SettingsKit.action(ctx, list, "Categories", "Group your library", R.drawable.ic_label,
            x -> open(new com.fountainpdl.comifountain.ui.library.CategoriesFragment(), "categories"));
        SettingsKit.action(ctx, list, "Statistics", "Library, reading and storage numbers", R.drawable.ic_stats,
            x -> open(new com.fountainpdl.comifountain.ui.stats.StatsFragment(), "stats"));
        SettingsKit.action(ctx, list, "Data and storage", "Backup, restore, cache", R.drawable.ic_storage,
            x -> open(new SettingsDataFragment(), "s_data"));
        addDivider(ctx, root);
        LinearLayout list2 = new LinearLayout(ctx);
        list2.setOrientation(LinearLayout.VERTICAL);
        root.addView(list2);
        SettingsKit.action(ctx, list2, "Settings", null, R.drawable.ic_settings,
            x -> open(new SettingsFragment(), "settings"));
        SettingsKit.action(ctx, list2, "About", "Version, credits, crash log", R.drawable.ic_info,
            x -> open(new SettingsAboutFragment(), "s_about"));
        return sv;
    }

    private LinearLayout pinHolder;
    private Runnable pinListener;

    /** Shows "Unlock galleries" / "Lock galleries" only when galleries are hidden behind a PIN. */
    private void fillPin(android.content.Context ctx) {
        pinHolder.removeAllViews();
        if (!com.fountainpdl.comifountain.security.PinManager.isHidingGalleries(ctx)) return;
        boolean locked = com.fountainpdl.comifountain.security.PinManager.isLocked(ctx);
        SettingsKit.action(ctx, pinHolder, locked ? "Unlock galleries" : "Lock galleries",
            locked ? "Galleries are hidden. Enter your PIN to show them" : "Galleries are visible until you leave the app",
            R.drawable.ic_lock, x -> {
                if (com.fountainpdl.comifountain.security.PinManager.isLocked(requireContext()))
                    com.fountainpdl.comifountain.security.PinDialog.show(getParentFragmentManager(),
                        com.fountainpdl.comifountain.security.PinDialog.Mode.VERIFY, "Unlock galleries",
                        new com.fountainpdl.comifountain.security.PinDialog.Callback() {
                            @Override public void onSuccess() { com.fountainpdl.comifountain.security.PinManager.unlock(); }
                        });
                else com.fountainpdl.comifountain.security.PinManager.lock();
            });
    }

    @Override public void onDestroyView() {
        com.fountainpdl.comifountain.security.PinManager.removeListener(pinListener);
        super.onDestroyView();
    }

    private static void addDivider(android.content.Context c, LinearLayout parent) {
        View d = new View(c);
        d.setBackgroundColor(SettingsKit.color(c, com.google.android.material.R.attr.colorOutlineVariant));
        parent.addView(d, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 1));
    }

    private void open(Fragment f, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(f, tag);
    }
}
CF_EOF_23
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/NovelReaderFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/NovelReaderFragment.java' <<'CF_EOF_24'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.text.Html;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.search.ChapterResolver;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import java.util.concurrent.*;

/** Plain scrolling text reader for novels (UI built in code, no layout file). */
public class NovelReaderFragment extends Fragment {

    private static final String A_MANGA = "manga_id", A_CHAPTER = "chapter_id", A_SOURCE = "source_id";
    private final ExecutorService exec = Executors.newSingleThreadExecutor();
    private TextView body, status;
    private ProgressBar progress;
    private float textSize = 17f;
    private ScrollView scroll;
    private String chapterIdCur, mangaIdCur;
    private int lastSavedPct = -1;

    public static NovelReaderFragment newInstance(String mangaId, String chapterId, @Nullable String forcedSource) {
        NovelReaderFragment f = new NovelReaderFragment();
        Bundle b = new Bundle();
        b.putString(A_MANGA, mangaId); b.putString(A_CHAPTER, chapterId);
        if (forcedSource != null) b.putString(A_SOURCE, forcedSource);
        f.setArguments(b);
        return f;
    }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup c, @Nullable Bundle s) {
        LinearLayout root = new LinearLayout(requireContext());
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorSurface));

        LinearLayout bar = new LinearLayout(requireContext());
        bar.setGravity(Gravity.CENTER_VERTICAL);
        bar.setPadding(8, 8, 8, 8);
        ImageButton back = new ImageButton(requireContext());
        back.setImageResource(com.fountainpdl.comifountain.R.drawable.ic_back);
        back.setBackground(null);
        back.setOnClickListener(v -> requireActivity().onBackPressed());
        status = new TextView(requireContext());
        status.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorOnSurfaceVariant));
        status.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        Button smaller = new Button(requireContext()); smaller.setText("A−");
        Button bigger = new Button(requireContext());  bigger.setText("A+");
        smaller.setOnClickListener(v -> { textSize = Math.max(12f, textSize - 1); body.setTextSize(textSize); });
        bigger.setOnClickListener(v -> { textSize = Math.min(32f, textSize + 1); body.setTextSize(textSize); });
        bar.addView(back); bar.addView(status); bar.addView(smaller); bar.addView(bigger);
        root.addView(bar);

        progress = new ProgressBar(requireContext(), null, android.R.attr.progressBarStyleHorizontal);
        progress.setIndeterminate(true);
        root.addView(progress, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 8));

        ScrollView sv = new ScrollView(requireContext());
        body = new TextView(requireContext());
        body.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorOnSurface));
        body.setTextSize(textSize);
        body.setLineSpacing(0, 1.35f);
        body.setPadding(40, 24, 40, 80);
        sv.addView(body);
        scroll = sv;
        root.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        return root;
    }

    @Override public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        Bundle a = requireArguments();
        String mangaId = a.getString(A_MANGA), chapterId = a.getString(A_CHAPTER), forced = a.getString(A_SOURCE);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        ChapterResolver resolver = new ChapterResolver(requireContext(), repo);
        exec.execute(() -> {
            try {
                ChapterResolver.Text t = resolver.loadText(mangaId, chapterId, forced);
                boolean incognito = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(requireContext()).isIncognito();
                if (!incognito) repo.recordHistory(mangaId, chapterId);
                com.fountainpdl.comifountain.data.model.Chapter ch = repo.getChapterBlocking(chapterId);
                final int resumePct = ch != null && !ch.isRead ? ch.lastPageRead : 0;
                chapterIdCur = chapterId; mangaIdCur = mangaId;
                post(() -> {
                    progress.setVisibility(View.GONE);
                    status.setText("via " + t.sourceName);
                    body.setText(Html.fromHtml(t.html == null ? "" : t.html, Html.FROM_HTML_MODE_COMPACT));
                    // progress is kept as a percentage of the text; the chapter counts as read only when you reach the end
                    scroll.post(() -> {
                        int range = Math.max(1, body.getHeight() - scroll.getHeight());
                        if (resumePct > 0) scroll.scrollTo(0, range * resumePct / 100);
                        scroll.setOnScrollChangeListener((v2, x, y, ox, oy) -> {
                            if (incognito || chapterIdCur == null) return;
                            int r = Math.max(1, body.getHeight() - scroll.getHeight());
                            int pct = Math.max(0, Math.min(100, y * 100 / r));
                            if (pct == lastSavedPct) return;
                            lastSavedPct = pct;
                            repo.updateProgress(chapterIdCur, pct, 100);
                            if (pct >= 98) repo.markChapterRead(chapterIdCur, mangaIdCur);
                        });
                    });
                });
            } catch (Exception e) {
                post(() -> {
                    progress.setVisibility(View.GONE);
                    ToastManager.showLong(requireContext(), "Failed to load chapter: " + e.getMessage());
                });
            }
        });
    }

    private void post(Runnable r) { if (isAdded() && getActivity() != null) requireActivity().runOnUiThread(r); }

    @Override public void onDestroyView() { super.onDestroyView(); body = null; status = null; progress = null; }
    @Override public void onDestroy() { super.onDestroy(); exec.shutdownNow(); }
}
CF_EOF_24
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderFragment.java' <<'CF_EOF_25'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.viewpager2.widget.ViewPager2;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.databinding.FragmentReaderBinding;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import java.util.*;

/**
 * Reader for every mode:
 *  ltr / rtl / vertical  -> ViewPager2 of zoomable pages (rtl lists pages in reverse, so layout direction never matters)
 *  webtoon / vertical-gaps -> continuous RecyclerView strip
 */
public class ReaderFragment extends Fragment {

    private static final String ARG_MANGA   = "manga_id";
    private static final String ARG_CHAPTER = "chapter_id";
    private static final String ARG_SOURCE  = "source_id";
    private static final long   AUTO_HIDE_MS = 4000;

    private FragmentReaderBinding binding;
    private ReaderViewModel vm;
    private PageAdapter    pagerAdapter;
    private WebtoonAdapter webtoonAdapter;
    private LinearLayoutManager webtoonLayout;

    private boolean barsVisible = false;
    private boolean webtoon = false, rtl = false, vertical = false;
    private String  mangaId, chapterId, forcedSource;
    private List<Page> pages = new ArrayList<>();
    private int pendingPage = 0;        // page to show once the (re)loaded pages arrive
    private int currentLogical = 0;     // 0-based page number in reading order
    private boolean animate = true;
    private AppPreferences prefs;
    private boolean updatingUi = false; // true while we move the slider/pager ourselves

    private final android.os.Handler handler = new android.os.Handler(android.os.Looper.getMainLooper());
    private final Runnable autoHide = () -> { if (binding != null && barsVisible) hideBars(); };

    public static ReaderFragment newInstance(String mangaId, String chapterId) {
        return newInstance(mangaId, chapterId, null);
    }

    public static ReaderFragment newInstance(String mangaId, String chapterId, @Nullable String forcedSource) {
        ReaderFragment f = new ReaderFragment();
        Bundle b = new Bundle();
        if (forcedSource != null) b.putString(ARG_SOURCE, forcedSource);
        b.putString(ARG_MANGA, mangaId);
        b.putString(ARG_CHAPTER, chapterId);
        f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        Bundle a = getArguments();
        if (a != null) {
            mangaId = a.getString(ARG_MANGA);
            chapterId = a.getString(ARG_CHAPTER);
            forcedSource = a.getString(ARG_SOURCE);
        }
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentReaderBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(this).get(ReaderViewModel.class);
        prefs = AppPreferences.getInstance(requireContext());
        applyReaderPrefs();
        makeBarsTranslucent();
        setupControls();
        observeViewModel();

        // a freshly opened chapter always starts at the top; resume point is applied once pages arrive
        vm.load(mangaId, chapterId, forcedSource);
        showBars(); // show controls briefly so the user can always find Back / Source / Settings
    }

    /**
     * Reads every reader preference and applies it to the running screen. Called when the screen opens and again
     * the moment a setting changes, so nothing needs a reopen. Adapters are rebuilt in place; the page stays put.
     */
    private void applyReaderPrefs() {
        animate = prefs.isPageAnim();
        binding.getRoot().setBackgroundColor(requireContext().getColor(
            "white".equals(prefs.getBgColor()) ? R.color.cf_reader_white : "gray".equals(prefs.getBgColor()) ? R.color.cf_reader_gray : R.color.cf_reader_black));

        WindowManager.LayoutParams wp = requireActivity().getWindow().getAttributes();
        wp.screenBrightness = prefs.isCustomBrightness() ? Math.max(0.01f, prefs.getBrightness() / 100f)
                                                         : WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE;
        requireActivity().getWindow().setAttributes(wp);
        if (prefs.isKeepScreen()) requireActivity().getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        else requireActivity().getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (getActivity() instanceof MainActivity) {
            if (prefs.isFullscreen()) ((MainActivity) getActivity()).hideSystemBars();
            else ((MainActivity) getActivity()).showSystemBars();
        }

        String mode = prefs.getReadingMode();
        webtoon  = "webtoon".equals(mode) || "vertical-gaps".equals(mode);
        rtl      = "rtl".equals(mode);
        vertical = "vertical".equals(mode);
        if (webtoon) setupWebtoon(prefs, "vertical-gaps".equals(mode) ? 8 : 0);
        else         setupPager(prefs);
        if (!pages.isEmpty()) updatePageIndicator(currentLogical + 1, pages.size());
        if (vm != null && vm.usedSource.getValue() != null)
            binding.readerChapterSubtitle.setText(vm.usedSource.getValue() + " · " + modeLabel());
    }

    /** Mihon-like bars: the theme surface colour at ~90% so the page shows faintly through. */
    private void makeBarsTranslucent() {
        int surface = com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorSurface);
        int tint = androidx.core.graphics.ColorUtils.setAlphaComponent(surface, 0xE6);
        binding.readerTopBar.setBackgroundColor(tint);
        binding.readerToolbar.setBackgroundColor(tint);
        android.graphics.drawable.Drawable d = requireContext().getDrawable(R.drawable.bg_reader_bar);
        if (d instanceof android.graphics.drawable.GradientDrawable) {
            android.graphics.drawable.GradientDrawable g = (android.graphics.drawable.GradientDrawable) d.mutate();
            g.setColor(tint);
            binding.readerPageBar.setBackground(g);
        }
    }

    // ── Paged modes ───────────────────────────────────────────────────────────

    private ViewPager2.OnPageChangeCallback pagerCb;
    private RecyclerView.OnScrollListener webtoonScroll;

    private void setupPager(AppPreferences prefs) {
        binding.readerPager.setVisibility(View.VISIBLE);
        binding.webtoonRecycler.setVisibility(View.GONE);

        pagerAdapter = new PageAdapter();
        pagerAdapter.setFilters(prefs.isGrayscale(), prefs.isInvert());
        pagerAdapter.setCrop(prefs.isCropBorders());
        pagerAdapter.setTapListener(this::onPageTap);

        binding.readerPager.setOrientation(vertical ? ViewPager2.ORIENTATION_VERTICAL : ViewPager2.ORIENTATION_HORIZONTAL);
        binding.readerPager.setOffscreenPageLimit(2);
        binding.readerPager.setAdapter(pagerAdapter);
        if (pagerCb != null) binding.readerPager.unregisterOnPageChangeCallback(pagerCb);
        pagerCb = new ViewPager2.OnPageChangeCallback() {
            @Override public void onPageSelected(int position) {
                if (pages.isEmpty()) return;
                onLogicalPageChanged(toLogical(position));
            }
            @Override public void onPageScrollStateChanged(int state) {
                if (state == ViewPager2.SCROLL_STATE_DRAGGING && barsVisible) hideBars();
            }
        };
        binding.readerPager.registerOnPageChangeCallback(pagerCb);
    }

    /** rtl lists pages reversed: adapter position 0 is the LAST page. */
    private int toLogical(int adapterPos) { return rtl ? pages.size() - 1 - adapterPos : adapterPos; }
    private int toAdapter(int logical)    { return rtl ? pages.size() - 1 - logical    : logical; }

    private void onPageTap(float x, float y) {
        float lo = 0.3f, hi = 0.7f;
        if (vertical) {
            if (y < lo) goPrevPage(); else if (y > hi) goNextPage(); else toggleBars();
        } else {
            boolean left = x < lo, right = x > hi;
            if (!left && !right) { toggleBars(); return; }
            // in right-to-left the left edge moves forward
            boolean forward = rtl ? left : right;
            if (prefs.isInvertTaps()) forward = !forward;
            if (forward) goNextPage(); else goPrevPage();
        }
    }

    private void goNextPage() {
        if (pages.isEmpty()) return;
        if (currentLogical >= pages.size() - 1) { openAdjacentChapter(+1); return; }
        goToLogical(currentLogical + 1, true);
    }

    private void goPrevPage() {
        if (pages.isEmpty()) return;
        if (currentLogical <= 0) { openAdjacentChapter(-1); return; }
        goToLogical(currentLogical - 1, true);
    }

    private void goToLogical(int logical, boolean smooth) {
        if (pages.isEmpty()) return;
        logical = Math.max(0, Math.min(pages.size() - 1, logical));
        if (webtoon) webtoonLayout.scrollToPositionWithOffset(logical, 0);
        else binding.readerPager.setCurrentItem(toAdapter(logical), smooth && animate);
    }

    // ── Webtoon ───────────────────────────────────────────────────────────────

    private void setupWebtoon(AppPreferences prefs, int gapDp) {
        binding.readerPager.setVisibility(View.GONE);
        binding.webtoonRecycler.setVisibility(View.VISIBLE);

        webtoonAdapter = new WebtoonAdapter();
        webtoonAdapter.setFilters(prefs.isGrayscale(), prefs.isInvert());
        webtoonAdapter.setCrop(prefs.isCropBorders());
        webtoonAdapter.setGapDp(gapDp);

        webtoonLayout = new LinearLayoutManager(requireContext());
        binding.webtoonRecycler.setLayoutManager(webtoonLayout);
        binding.webtoonRecycler.setAdapter(webtoonAdapter);
        binding.webtoonRecycler.setItemViewCacheSize(4);

        if (webtoonScroll != null) binding.webtoonRecycler.removeOnScrollListener(webtoonScroll);
        webtoonScroll = new RecyclerView.OnScrollListener() {
            @Override public void onScrolled(@NonNull RecyclerView rv, int dx, int dy) {
                if (pages.isEmpty()) return;
                int pos = webtoonLayout.findFirstVisibleItemPosition();
                int last = webtoonLayout.findLastVisibleItemPosition();
                if (last == pages.size() - 1) pos = last; // bottom of the strip counts as the last page
                if (pos >= 0) onLogicalPageChanged(pos);
                if (Math.abs(dy) > 8 && barsVisible) hideBars();
            }
        };
        binding.webtoonRecycler.addOnScrollListener(webtoonScroll);

        GestureDetector gd = new GestureDetector(requireContext(), new GestureDetector.SimpleOnGestureListener() {
            @Override public boolean onSingleTapConfirmed(MotionEvent e) { toggleBars(); return true; }
        });
        binding.webtoonRecycler.setOnTouchListener((v, e) -> { gd.onTouchEvent(e); return false; });
    }

    // ── Shared ────────────────────────────────────────────────────────────────

    private void onLogicalPageChanged(int logical) {
        currentLogical = logical;
        vm.updatePage(logical);
        updatePageIndicator(logical + 1, pages.size());
        if (!updatingUi) {
            updatingUi = true;
            binding.pageSlider.setValue(Math.min(logical, Math.max(1, pages.size() - 1)));
            updatingUi = false;
        }
    }

    /** A setting changed: re-apply everything in place (page, rotation lock and the open settings sheet are untouched). */
    private void rebuild() {
        if (!isAdded() || binding == null) return;
        pendingPage = currentLogical;
        applyReaderPrefs();
        if (!pages.isEmpty()) showPages(new ArrayList<>(pages));
    }

    private void openReaderSettings() {
        ReaderSettingsSheet sheet = ReaderSettingsSheet.newInstance();
        // every change is applied immediately, in place
        sheet.setCb(this::rebuild);
        sheet.show(getChildFragmentManager(), "reader_settings");
    }

    private void setupControls() {
        binding.readerBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.readerChapterPill.setOnClickListener(v -> openChapterSheet());
        binding.readerSourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.readerSettingsBtn.setOnClickListener(v -> openReaderSettings());
        binding.readerModeBtn.setOnClickListener(v -> openReaderSettings());
        binding.readerCropBtn.setOnClickListener(v -> {
            prefs.setCropBorders(!prefs.isCropBorders());
            com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext(),
                prefs.isCropBorders() ? "Crop borders: on" : "Crop borders: off");
            rebuild();
        });
        binding.readerRotateBtn.setOnClickListener(v -> {
            int cur = requireActivity().getRequestedOrientation();
            int next = cur == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
                ? android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                : cur == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                    ? android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
                    : android.content.pm.ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED;
            requireActivity().setRequestedOrientation(next);
            com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext(),
                next == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT ? "Locked: portrait"
                : next == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE ? "Locked: landscape" : "Rotation: automatic");
        });
        binding.readerPrevChapter.setOnClickListener(v -> openAdjacentChapter(-1));
        binding.readerNextChapter.setOnClickListener(v -> openAdjacentChapter(+1));
        binding.pageSlider.addOnChangeListener((s, val, fromUser) -> {
            if (!fromUser || updatingUi) return;
            updatingUi = true;
            goToLogical((int) val, false);
            updatingUi = false;
            restartAutoHide();
        });
    }

    private void observeViewModel() {
        vm.pages.observe(getViewLifecycleOwner(), this::showPages);
        observeRest();
    }

    private void showPages(List<Page> list) {
        {
            if (list == null || list.isEmpty()) return;
            pages = new ArrayList<>(list);
            int total = pages.size();
            binding.pageSlider.setValue(0);      // must be inside the new range before it changes
            binding.pageSlider.setValueFrom(0);
            binding.pageSlider.setValueTo(Math.max(1, total - 1));

            if (webtoon) {
                webtoonAdapter.setPages(pages);
            } else {
                List<Page> shown = new ArrayList<>(pages);
                if (rtl) Collections.reverse(shown);
                pagerAdapter.setPages(shown);
            }
            int resume = vm.takeResume();
            int start = Math.max(0, Math.min(total - 1, pendingPage > 0 ? pendingPage : resume));
            pendingPage = 0;
            binding.getRoot().post(() -> {
                if (binding == null) return;
                updatingUi = true;
                goToLogical(start, false);
                binding.pageSlider.setValue(Math.min(start, Math.max(1, total - 1)));
                updatingUi = false;
                currentLogical = start;
                updatePageIndicator(start + 1, total);
            });
        }
    }

    private void observeRest() {
        vm.chapter.observe(getViewLifecycleOwner(), c -> {
            if (c != null) binding.readerChapterTitle.setText(c.displayName());
        });
        vm.usedSource.observe(getViewLifecycleOwner(), name -> {
            if (name != null) binding.readerChapterSubtitle.setText(name + " · " + modeLabel());
        });
        vm.loading.observe(getViewLifecycleOwner(), loading ->
            binding.readerProgress.setVisibility(Boolean.TRUE.equals(loading) ? View.VISIBLE : View.GONE));
        vm.error.observe(getViewLifecycleOwner(), err -> {
            if (err == null || err.isEmpty()) return;
            ToastManager.showLong(requireContext(), err);
            showBars();                 // keep the controls reachable so the user can pick another source
        });
    }

    private String modeLabel() {
        switch (prefs.getReadingMode()) {
            case "ltr": return "Left to right";
            case "vertical": return "Vertical";
            case "webtoon": return "Webtoon";
            case "vertical-gaps": return "Webtoon + gaps";
            default: return "Right to left";
        }
    }

    /** Called by MainActivity for the volume keys; true = handled. */
    public boolean onVolumeKey(boolean up) {
        if (prefs == null || !prefs.isVolumeKeys() || pages.isEmpty()) return false;
        if (webtoon) {
            int dy = (int) (binding.webtoonRecycler.getHeight() * 0.85f) * (up ? -1 : 1);
            binding.webtoonRecycler.smoothScrollBy(0, dy);
        } else if (up) goPrevPage(); else goNextPage();
        return true;
    }

    // ── Chapters ──────────────────────────────────────────────────────────────

    private void openChapterSheet() {
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null || list.isEmpty()) return;
        int cur = indexOfCurrent(list);
        ChapterListSheet sheet = ChapterListSheet.newInstance();
        sheet.setData(list, Math.max(0, cur), (c, i) -> switchChapter(c, 0));
        sheet.show(getChildFragmentManager(), "chapters");
    }

    private int indexOfCurrent(List<Chapter> list) {
        for (int i = 0; i < list.size(); i++) if (list.get(i).id.equals(vm.getChapterId())) return i;
        return -1;
    }

    /** direction +1 = next (newer) chapter. The list is newest-first. */
    private void openAdjacentChapter(int direction) {
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null) return;
        int i = indexOfCurrent(list);
        if (i < 0) return;
        int target = i - direction;
        if (target < 0 || target >= list.size()) {
            ToastManager.show(requireContext(), direction > 0 ? "This is the latest chapter" : "This is the first chapter");
            return;
        }
        switchChapter(list.get(target), 0);
    }

    private void switchChapter(Chapter c, int startPage) {
        chapterId = c.id;
        pendingPage = startPage;
        pages = new ArrayList<>();
        if (webtoon) webtoonAdapter.setPages(new ArrayList<>()); else pagerAdapter.setPages(new ArrayList<>());
        binding.readerChapterTitle.setText(c.displayName());
        // keep the user's source choice only when they picked one explicitly
        vm.load(mangaId, c.id, forcedSource);
        showBars();
    }

    // ── Source switching ("servers") ──────────────────────────────────────────

    private void showSourcePicker() {
        vm.loadSourceOptions(mangaId, options -> {
            if (!isAdded()) return;
            if (options.isEmpty()) {
                ToastManager.show(requireContext(), "Only one source for this title");
                return;
            }
            String usedId = vm.usedSourceId.getValue();
            // "Auto" first, then every source carrying the title; sources without this chapter are greyed out
            List<ReaderViewModel.SourceOption> rows = new ArrayList<>(options);
            android.widget.ArrayAdapter<ReaderViewModel.SourceOption> ad =
                new android.widget.ArrayAdapter<ReaderViewModel.SourceOption>(requireContext(),
                    android.R.layout.simple_list_item_1, rows) {
                    @NonNull @Override public View getView(int pos, View cv, @NonNull ViewGroup parent) {
                        android.widget.TextView tv = (android.widget.TextView) super.getView(pos, cv, parent);
                        ReaderViewModel.SourceOption o = getItem(pos);
                        StringBuilder sb = new StringBuilder();
                        if (o.sourceId.equals(usedId)) sb.append("▶ ");
                        sb.append(o.name);
                        if (!o.lang.isEmpty()) sb.append("  [").append(o.lang).append("]");
                        if (!o.found) sb.append("  — title not found here");
                        else if (!o.availableForChapter) sb.append("  — not available for this chapter");
                        else if (o.failed) sb.append("  — was unavailable recently");
                        tv.setText(sb);
                        tv.setAlpha(o.availableForChapter ? 1f : 0.45f);
                        return tv;
                    }
                    @Override public boolean isEnabled(int pos) { return getItem(pos).availableForChapter; }
                    @Override public boolean areAllItemsEnabled() { return false; }
                };
            new AlertDialog.Builder(requireContext())
                .setTitle("Read this chapter from…")
                .setAdapter(ad, (d, which) -> {
                    ReaderViewModel.SourceOption o = rows.get(which);
                    forcedSource = o.sourceId;
                    pendingPage = currentLogical;        // stay on the same page after switching
                    pages = new ArrayList<>();
                    vm.load(mangaId, chapterId, forcedSource);
                })
                .setNeutralButton("Auto", (d, w) -> {
                    forcedSource = null;
                    pendingPage = currentLogical;
                    vm.load(mangaId, chapterId, null);
                })
                .setNegativeButton("Cancel", null)
                .show();
        });
    }

    // ── Bars ──────────────────────────────────────────────────────────────────

    private void updatePageIndicator(int current, int total) {
        if (binding == null) return;
        binding.pageIndicator.setVisibility(prefs == null || prefs.isShowPageNumber() ? View.VISIBLE : View.GONE);
        binding.pageIndicator.setText(current + " / " + total);
    }

    private void toggleBars() { if (barsVisible) hideBars(); else showBars(); }

    private void restartAutoHide() {
        handler.removeCallbacks(autoHide);
        handler.postDelayed(autoHide, AUTO_HIDE_MS);
    }

    private void showBars() {
        if (binding == null) return;
        barsVisible = true;
        restartAutoHide();
        binding.readerTopBar.animate().cancel();
        binding.readerBottomBar.animate().cancel();
        binding.readerTopBar.setVisibility(View.VISIBLE);
        binding.readerTopBar.animate().alpha(1).setDuration(180).start();
        binding.readerBottomBar.setVisibility(View.VISIBLE);
        binding.readerBottomBar.animate().alpha(1).setDuration(180).start();
    }

    private void hideBars() {
        if (binding == null) return;
        barsVisible = false;
        handler.removeCallbacks(autoHide);
        binding.readerTopBar.animate().cancel();
        binding.readerBottomBar.animate().cancel();
        binding.readerTopBar.animate().alpha(0).setDuration(180)
            .withEndAction(() -> { if (binding != null && !barsVisible) binding.readerTopBar.setVisibility(View.GONE); }).start();
        binding.readerBottomBar.animate().alpha(0).setDuration(180)
            .withEndAction(() -> { if (binding != null && !barsVisible) binding.readerBottomBar.setVisibility(View.GONE); }).start();
    }

    @Override
    public void onPause() {
        super.onPause();
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).showSystemBars();
        requireActivity().getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        WindowManager.LayoutParams wp = requireActivity().getWindow().getAttributes();
        wp.screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE;
        requireActivity().getWindow().setAttributes(wp);
        requireActivity().setRequestedOrientation(android.content.pm.ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED);
    }

    @Override public void onResume() {
        super.onResume();
        if (prefs != null && prefs.isCustomBrightness()) {
            WindowManager.LayoutParams wp = requireActivity().getWindow().getAttributes();
            wp.screenBrightness = Math.max(0.01f, prefs.getBrightness() / 100f);
            requireActivity().getWindow().setAttributes(wp);
        }
        if (prefs != null && prefs.isFullscreen() && getActivity() instanceof MainActivity)
            ((MainActivity) getActivity()).hideSystemBars();
    }

    @Override public void onDestroyView() { handler.removeCallbacks(autoHide); super.onDestroyView(); binding = null; }
}
CF_EOF_25
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderSettingsSheet.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderSettingsSheet.java' <<'CF_EOF_26'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import com.google.android.material.tabs.TabLayout;

/**
 * Mihon-style reader settings: three tabs (Reading mode, General, Custom filter).
 * Settings that only apply when the reader is built call the callback (the reader rebuilds itself);
 * the rest are applied live so the sheet stays open.
 */
public class ReaderSettingsSheet extends BottomSheetDialogFragment {
    public interface Cb { void onChange(); }
    private Cb cb;
    public static ReaderSettingsSheet newInstance() { return new ReaderSettingsSheet(); }
    public void setCb(Cb c) { this.cb = c; }
    private static int lastTab = 0;

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        android.content.Context c = requireContext();
        LinearLayout root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);

        TabLayout tabs = new TabLayout(c);
        tabs.setTabMode(TabLayout.MODE_FIXED);
        tabs.addTab(tabs.newTab().setText("Reading mode"));
        tabs.addTab(tabs.newTab().setText("General"));
        tabs.addTab(tabs.newTab().setText("Custom filter"));
        root.addView(tabs, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        ScrollView sv = new ScrollView(c);
        LinearLayout body = new LinearLayout(c);
        body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(0, 0, 0, SettingsKit.dp(c, 16));
        sv.addView(body);
        root.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, SettingsKit.dp(c, 380)));

        tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(TabLayout.Tab t) { lastTab = t.getPosition(); fill(body, lastTab); }
            @Override public void onTabUnselected(TabLayout.Tab t) { }
            @Override public void onTabReselected(TabLayout.Tab t) { }
        });
        TabLayout.Tab first = tabs.getTabAt(lastTab);
        if (first != null) first.select();
        fill(body, lastTab);
        return root;
    }

    private void fill(LinearLayout body, int tab) {
        body.removeAllViews();
        android.content.Context c = requireContext();
        AppPreferences p = AppPreferences.getInstance(c);
        Runnable rebuild = () -> { if (cb != null) cb.onChange(); };
        if (tab == 0) {
            SettingsKit.choice(c, body, "Reading mode",
                new String[]{"Right to left (manga)", "Left to right", "Vertical pages", "Webtoon", "Webtoon with gaps"},
                new String[]{"rtl", "ltr", "vertical", "webtoon", "vertical-gaps"},
                p::getReadingMode, p::setReadingMode, rebuild);
            SettingsKit.toggle(c, body, "Crop borders", "Trim blank margins around pages", p.isCropBorders(), v -> { p.setCropBorders(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Page transitions", "Animate page turns", p.isPageAnim(), v -> { p.setPageAnim(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Invert tap zones", "Left tap = next page", p.isInvertTaps(), v -> { p.setInvertTaps(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Double-tap to zoom", null, p.isDoubleTapZoom(), v -> { p.setDoubleTapZoom(v); rebuild.run(); });
        } else if (tab == 1) {
            SettingsKit.choice(c, body, "Background colour", new String[]{"Black", "Dark gray", "White"},
                new String[]{"black", "gray", "white"}, p::getBgColor, p::setBgColor, rebuild);
            SettingsKit.toggle(c, body, "Fullscreen", "Hide the status and navigation bars", p.isFullscreen(), v -> { p.setFullscreen(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Keep screen on", null, p.isKeepScreen(), v -> { p.setKeepScreen(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Show page number", null, p.isShowPageNumber(), v -> { p.setShowPageNumber(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Volume keys", "Up = previous, down = next page", p.isVolumeKeys(), p::setVolumeKeys);
        } else {
            SettingsKit.toggle(c, body, "Custom brightness", "Overrides the system brightness while reading", p.isCustomBrightness(), v -> {
                p.setCustomBrightness(v); rebuild.run(); });
            SettingsKit.slider(c, body, "Brightness", 1, 100, 1, p::getBrightness, v -> { p.setBrightness(v); rebuild.run(); }, " %");
            SettingsKit.toggle(c, body, "Grayscale", null, p.isGrayscale(), v -> { p.setGrayscale(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Invert colours", null, p.isInvert(), v -> { p.setInvert(v); rebuild.run(); });
        }
    }

    private void applyBrightness(AppPreferences p) {
        if (getActivity() == null) return;
        WindowManager.LayoutParams wp = getActivity().getWindow().getAttributes();
        wp.screenBrightness = p.isCustomBrightness() ? Math.max(0.01f, p.getBrightness() / 100f)
                                                     : WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE;
        getActivity().getWindow().setAttributes(wp);
    }
}
CF_EOF_26
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderViewModel.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderViewModel.java' <<'CF_EOF_27'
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

    public void load(String mangaId, String chapterId, String forcedSourceId) {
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
            Chapter ch = chapter.getValue();
            if (ch != null && chapterId.equals(ch.id)) com.fountainpdl.comifountain.track.TrackerStore.onChapterRead(getApplication(), mangaIdCur, ch.number);
        }
    }

    public int getTotalPages() {
        List<Page> p = pages.getValue();
        return p != null ? p.size() : 0;
    }

    @Override protected void onCleared() { exec.shutdownNow(); }
}
CF_EOF_27
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/search/SearchFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/search/SearchFragment.java' <<'CF_EOF_28'
package com.fountainpdl.comifountain.ui.search;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.widget.SearchView;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.GridLayoutManager;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.databinding.FragmentSearchBinding;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.ui.detail.MangaDetailFragment;

public class SearchFragment extends Fragment {

    private FragmentSearchBinding binding;
    private SearchViewModel vm;
    private SearchResultAdapter adapter;

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSearchBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(requireActivity()).get(SearchViewModel.class);

        binding.searchBack.setOnClickListener(x -> requireActivity().onBackPressed());
        adapter = new SearchResultAdapter(vm::open);
        binding.searchRecycler.setLayoutManager(new GridLayoutManager(requireContext(), 2));
        binding.searchRecycler.setAdapter(adapter);

        boolean adult = AppPreferences.getInstance(requireContext()).isShow18Plus()
            && com.fountainpdl.comifountain.security.PinManager.galleriesVisible();
        binding.chipGallery.setVisibility(adult ? View.VISIBLE : View.GONE);

        binding.typeChips.setOnCheckedStateChangeListener((g, ids) -> {
            int id = ids.isEmpty() ? binding.chipAll.getId() : ids.get(0);
            String t = "";
            if (id == binding.chipManga.getId()) t = ContentType.MANGA;
            else if (id == binding.chipGallery.getId()) t = ContentType.GALLERY;
            else if (id == binding.chipNovel.getId()) t = ContentType.NOVEL;
            vm.setTypeFilter(t);
        });

        binding.searchView.setOnQueryTextListener(new SearchView.OnQueryTextListener() {
            @Override public boolean onQueryTextSubmit(String q) { vm.search(q); binding.searchView.clearFocus(); return true; }
            @Override public boolean onQueryTextChange(String t) { if (t.isEmpty() && !vm.getCurrentQuery().isEmpty()) vm.search(""); return false; }
        });
        String existing = vm.getCurrentQuery();
        if (!existing.isEmpty()) binding.searchView.setQuery(existing, false);

        vm.results.observe(getViewLifecycleOwner(), list -> {
            adapter.submitList(list == null ? null : new java.util.ArrayList<>(list));
            boolean empty = list == null || list.isEmpty();
            boolean busy = Boolean.TRUE.equals(vm.loading.getValue());
            binding.emptySearch.setVisibility(empty && !busy ? View.VISIBLE : View.GONE);
        });
        vm.loading.observe(getViewLifecycleOwner(), b ->
                binding.progressBar.setVisibility(Boolean.TRUE.equals(b) ? View.VISIBLE : View.GONE));
        vm.status.observe(getViewLifecycleOwner(), s -> binding.statusLine.setText(s));

        vm.openedTitle.observe(getViewLifecycleOwner(), id -> {
            if (id == null) return;
            vm.openedTitle.setValue(null);
            if (getActivity() instanceof MainActivity)
                ((MainActivity) getActivity()).pushFragment(MangaDetailFragment.newInstance(id), "detail_" + id);
        });

        if (vm.results.getValue() == null || vm.results.getValue().isEmpty()) vm.search(existing);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_28
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsFragment.java' <<'CF_EOF_29'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;

/** Mihon-style settings hub: back bar and a plain list of categories, each with icon, title and a one-line summary. */
public class SettingsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Settings"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        SettingsKit.action(ctx, c, "Appearance", "Theme, accent colours, cards", R.drawable.ic_palette, x -> open(new SettingsAppearanceFragment(), "s_appearance"));
        SettingsKit.action(ctx, c, "Library", "Layout, chapter list, updates, 18+", R.drawable.ic_library, x -> open(new SettingsLibraryFragment(), "s_library"));
        SettingsKit.action(ctx, c, "Reader", "Reading mode, display, colour filter", R.drawable.ic_reader, x -> open(new SettingsReaderFragment(), "s_reader"));
        SettingsKit.action(ctx, c, "Downloads", "Quality, Wi-Fi only, auto-delete", R.drawable.ic_download, x -> open(new SettingsDownloadsFragment(), "s_downloads"));
        SettingsKit.action(ctx, c, "General", "Start screen, text size, navigation bar", R.drawable.ic_tune, x -> open(new SettingsGeneralFragment(), "s_general"));
        SettingsKit.action(ctx, c, "Security and privacy", "PIN, hidden galleries", R.drawable.ic_lock, x -> open(new SettingsSecurityFragment(), "s_security"));
        SettingsKit.action(ctx, c, "Data and storage", "Backup, restore, cache", R.drawable.ic_storage, x -> open(new SettingsDataFragment(), "s_data"));
        SettingsKit.action(ctx, c, "About", "Version, credits, crash log", R.drawable.ic_info, x -> open(new SettingsAboutFragment(), "s_about"));
    }

    private void open(Fragment target, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(target, tag);
    }
}
CF_EOF_29
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsSecurityFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsSecurityFragment.java' <<'CF_EOF_30'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.security.PinDialog;
import com.fountainpdl.comifountain.security.PinManager;
import com.fountainpdl.comifountain.ui.common.ToastManager;

/** Security and privacy: PIN, hiding galleries behind it. */
public class SettingsSecurityFragment extends BaseSettingsSubFragment {
    private LinearLayout content;

    @Override protected String getTitle() { return "Security and privacy"; }

    @Override protected void buildContent(LinearLayout c) { content = c; render(); }

    private void render() {
        if (content == null) return;
        content.removeAllViews();
        android.content.Context ctx = requireContext();
        boolean hasPin = PinManager.hasPin(ctx);
        boolean hiding = PinManager.isHidingGalleries(ctx);

        LinearLayout pin = SettingsKit.section(ctx, content, "PIN");
        SettingsKit.action(ctx, pin, hasPin ? "Change PIN" : "Set a PIN", hasPin ? "4-digit PIN is set" : "Needed to unlock hidden galleries",
            R.drawable.ic_lock, v -> {
                if (hasPin) PinDialog.show(getParentFragmentManager(), PinDialog.Mode.CHANGE, null, ok("PIN changed"));
                else PinDialog.show(getParentFragmentManager(), PinDialog.Mode.SETUP, null, ok("PIN set"));
            });
        if (hasPin) {
            SettingsKit.action(ctx, pin, "Remove PIN", "Also stops hiding galleries", R.drawable.ic_close, v ->
                PinDialog.show(getParentFragmentManager(), PinDialog.Mode.VERIFY, "Enter PIN to remove it", new PinDialog.Callback() {
                    @Override public void onSuccess() { PinManager.clearPin(requireContext()); ToastManager.show(requireContext(), "PIN removed"); render(); }
                }));
        }

        LinearLayout priv = SettingsKit.section(ctx, content, "Hidden galleries");
        SettingsKit.action(ctx, priv, "Hide galleries behind PIN",
            hiding ? "On: galleries are hidden from the library, history, updates, downloads and search until you enter your PIN"
                   : hasPin ? "Off" : "Off (you will be asked to create a PIN first)",
            R.drawable.ic_incognito, v -> {
                if (PinManager.isHidingGalleries(requireContext())) {
                    PinDialog.show(getParentFragmentManager(), PinDialog.Mode.VERIFY, "Enter PIN to show galleries", new PinDialog.Callback() {
                        @Override public void onSuccess() { PinManager.setHidingGalleries(requireContext(), false); render(); }
                    });
                } else if (!PinManager.hasPin(requireContext())) {
                    PinDialog.show(getParentFragmentManager(), PinDialog.Mode.SETUP, null, new PinDialog.Callback() {
                        @Override public void onSuccess() { PinManager.setHidingGalleries(requireContext(), true); render(); }
                    });
                } else {
                    PinManager.setHidingGalleries(requireContext(), true); render();
                }
            });
        if (hiding) {
            boolean locked = PinManager.isLocked(ctx);
            SettingsKit.action(ctx, priv, locked ? "Unlock galleries now" : "Lock galleries now",
                locked ? "Enter your PIN to show them until the app is closed" : "They lock automatically when you leave the app",
                R.drawable.ic_lock, v -> {
                    if (PinManager.isLocked(requireContext()))
                        PinDialog.show(getParentFragmentManager(), PinDialog.Mode.VERIFY, "Unlock galleries", new PinDialog.Callback() {
                            @Override public void onSuccess() { PinManager.unlock(); render(); }
                        });
                    else { PinManager.lock(); render(); }
                });
        }
        SettingsKit.action(ctx, priv, "Reminder", "Galleries only appear at all when \"Show 18+ content\" is on in Library settings", 0, null);
    }

    private PinDialog.Callback ok(String msg) {
        return new PinDialog.Callback() {
            @Override public void onSuccess() { if (isAdded()) { ToastManager.show(requireContext(), msg); render(); } }
        };
    }
}
CF_EOF_30
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/stats/StatsFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/stats/StatsFragment.java' <<'CF_EOF_31'
package com.fountainpdl.comifountain.ui.stats;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.db.AppDatabase;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.security.PinManager;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.ui.settings.BaseSettingsSubFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import java.io.File;
import java.util.ArrayList;
import java.util.List;

/** Mihon-style statistics: library, reading and storage numbers, computed from the local database. */
public class StatsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Statistics"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        SettingsKit.action(ctx, c, "Calculating…", null, 0, null);
        final android.content.Context app = ctx.getApplicationContext();
        new Thread(() -> {
            try {
                AppDatabase db = AppDatabase.getInstance(app);
                List<String> types = new ArrayList<>();
                types.add(ContentType.MANGA);
                if (AppPreferences.getInstance(app).isShow18Plus() && PinManager.galleriesVisible()) types.add(ContentType.GALLERY);
                types.add(ContentType.NOVEL);
                int titles = 0, unreadTitles = 0, chapters = 0, read = 0, downloaded = 0, history = 0, days = 0;
                long bytes = 0;
                List<String> perType = new ArrayList<>();
                for (String t : types) {
                    int n = db.mangaDao().countLibraryByType(t);
                    titles += n;
                    unreadTitles += db.mangaDao().countUnreadTitlesByType(t);
                    chapters += db.chapterDao().countLibraryChapters(t);
                    read += db.chapterDao().countReadChapters(t);
                    downloaded += db.chapterDao().countDownloaded(t);
                    history += db.historyDao().countByType(t);
                    days = Math.max(days, db.historyDao().readingDaysByType(t));
                    List<String> paths = db.chapterDao().downloadPaths(t);
                    if (paths != null) for (String p : paths) bytes += size(new File(p));
                    if (n > 0) perType.add(ContentType.label(t) + ": " + n);
                }
                final int fTitles = titles, fUnread = unreadTitles, fCh = chapters, fRead = read, fDl = downloaded, fHist = history, fDays = days;
                final long fBytes = bytes;
                final String split = perType.isEmpty() ? "No titles yet" : android.text.TextUtils.join("   ·   ", perType);
                if (getActivity() == null) return;
                getActivity().runOnUiThread(() -> {
                    if (binding == null) return;
                    c.removeAllViews();
                    LinearLayout lib = SettingsKit.section(ctx, c, "Library");
                    SettingsKit.action(ctx, lib, "Titles in library", fTitles + "   (" + split + ")", 0, null);
                    SettingsKit.action(ctx, lib, "Titles with unread chapters", String.valueOf(fUnread), 0, null);
                    SettingsKit.action(ctx, lib, "Chapters", fCh + " total, " + fRead + " read, " + Math.max(0, fCh - fRead) + " unread", 0, null);
                    int pct = fCh == 0 ? 0 : Math.round(fRead * 100f / fCh);
                    SettingsKit.action(ctx, lib, "Completion", pct + "% of your library chapters are read", 0, null);
                    LinearLayout rd = SettingsKit.section(ctx, c, "Reading");
                    SettingsKit.action(ctx, rd, "History entries", String.valueOf(fHist), 0, null);
                    SettingsKit.action(ctx, rd, "Days you read", String.valueOf(fDays), 0, null);
                    LinearLayout st = SettingsKit.section(ctx, c, "Storage");
                    SettingsKit.action(ctx, st, "Downloaded chapters", String.valueOf(fDl), 0, null);
                    SettingsKit.action(ctx, st, "Downloads size", android.text.format.Formatter.formatFileSize(ctx, fBytes), 0, null);
                });
            } catch (Throwable t) {
                if (getActivity() != null) getActivity().runOnUiThread(() -> {
                    if (binding == null) return;
                    c.removeAllViews();
                    SettingsKit.action(ctx, c, "Could not calculate statistics", String.valueOf(t.getMessage()), 0, null);
                });
            }
        }, "stats").start();
    }

    private static long size(File f) {
        if (f == null || !f.exists()) return 0;
        if (f.isFile()) return f.length();
        long s = 0;
        File[] kids = f.listFiles();
        if (kids != null) for (File k : kids) s += size(k);
        return s;
    }
}
CF_EOF_31
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/updates/RecentsFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/updates/RecentsFragment.java' <<'CF_EOF_32'
package com.fountainpdl.comifountain.ui.updates;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.databinding.FragmentRecentsBinding;
import com.fountainpdl.comifountain.search.LibraryUpdater;
import com.fountainpdl.comifountain.ui.history.HistoryFragment;

/** Bottom-bar "Recents" tab: Updates | History switch above one shared list area. */
public class RecentsFragment extends Fragment {

    private FragmentRecentsBinding b;
    private boolean showHistory = false;

    /** One screen for each bottom-bar tab: Updates or History. */
    public static RecentsFragment of(boolean history) {
        RecentsFragment f = new RecentsFragment();
        Bundle a = new Bundle(); a.putBoolean("history", history); f.setArguments(a);
        return f;
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        b = FragmentRecentsBinding.inflate(i, c, false);
        return b.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        showHistory = getArguments() != null && getArguments().getBoolean("history", false);
        b.recentsToggle.setVisibility(View.GONE);
        b.recentsCalendar.setVisibility(showHistory ? View.GONE : View.VISIBLE);
        b.recentsCalendar.setOnClickListener(x -> {
            if (getActivity() instanceof com.fountainpdl.comifountain.MainActivity)
                ((com.fountainpdl.comifountain.MainActivity) getActivity()).pushFragment(new UpcomingFragment(), "upcoming");
        });
        b.recentsTitle.setText(showHistory ? "History" : "Updates");
        b.recentsRefresh.setOnClickListener(x -> refresh());
        if (getChildFragmentManager().findFragmentById(R.id.recents_container) == null) show();
        updateStatus();
    }

    private void show() {
        if (b == null) return;
        b.recentsRefresh.setVisibility(showHistory ? View.INVISIBLE : View.VISIBLE);
        getChildFragmentManager().beginTransaction()
            .replace(R.id.recents_container, showHistory ? new HistoryFragment() : new UpdatesFragment())
            .commitAllowingStateLoss();
        updateStatus();
    }

    private void updateStatus() {
        if (b == null) return;
        if (showHistory) { b.recentsStatus.setText(""); return; }
        long last = requireContext().getSharedPreferences("cf_meta", android.content.Context.MODE_PRIVATE).getLong("library_updated_at", 0);
        b.recentsStatus.setText(last == 0 ? "Library not updated yet"
            : "Library last updated: " + android.text.format.DateUtils.getRelativeTimeSpanString(last, System.currentTimeMillis(), android.text.format.DateUtils.MINUTE_IN_MILLIS));
    }

    private void refresh() {
        b.recentsProgress.setVisibility(View.VISIBLE);
        b.recentsProgress.setIndeterminate(true);
        b.recentsRefresh.setEnabled(false);
        new LibraryUpdater(requireContext(), ComiFountainApp.getInstance().getRepository()).runWithProgress((done, total, finished, added) -> {
            if (b == null) return;
            if (!finished) {
                b.recentsProgress.setIndeterminate(false);
                b.recentsProgress.setProgressCompat(total == 0 ? 0 : done * 100 / total, true);
                b.recentsStatus.setText("Updating " + done + " / " + total + "…");
                return;
            }
            b.recentsProgress.setVisibility(View.GONE);
            b.recentsRefresh.setEnabled(true);
            updateStatus();
            com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext().getApplicationContext(),
                added > 0 ? added + " new chapter" + (added == 1 ? "" : "s") : "Library is up to date");
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); b = null; }
}
CF_EOF_32
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/updates/UpcomingFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/updates/UpcomingFragment.java' <<'CF_EOF_33'
package com.fountainpdl.comifountain.ui.updates;

import android.view.*;
import android.widget.*;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.data.db.AppDatabase;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.security.PinManager;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.fountainpdl.comifountain.ui.detail.MangaDetailFragment;
import com.fountainpdl.comifountain.ui.settings.BaseSettingsSubFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import java.util.*;

/**
 * Upcoming releases: a month calendar with a dot on each day a library title is expected to update.
 * The date is a guess from the gaps between a title's last few chapter dates (median gap, titles with fewer than
 * three dated chapters, or an irregular or stalled schedule, are left out).
 */
public class UpcomingFragment extends BaseSettingsSubFragment {
    private static class Guess { Manga manga; long when; }

    private final Map<Integer, List<Guess>> byDay = new HashMap<>();   // key = yyyyMMdd
    private Calendar month = Calendar.getInstance();
    private int selectedKey = key(Calendar.getInstance());
    private LinearLayout host;
    private TextView status;

    @Override protected String getTitle() { return "Upcoming"; }

    @Override protected void buildContent(LinearLayout c) {
        host = c;
        month.set(Calendar.DAY_OF_MONTH, 1);
        status = new TextView(requireContext());
        status.setPadding(SettingsKit.dp(requireContext(), 16), SettingsKit.dp(requireContext(), 12), SettingsKit.dp(requireContext(), 16), 0);
        status.setText("Working out release dates…");
        c.addView(status);
        final android.content.Context app = requireContext().getApplicationContext();
        new Thread(() -> {
            Map<Integer, List<Guess>> result = new HashMap<>();
            try {
                AppDatabase db = AppDatabase.getInstance(app);
                boolean galleries = PinManager.galleriesVisible();
                long today = startOfDay(System.currentTimeMillis());
                for (Manga m : db.mangaDao().getLibraryMangaSync()) {
                    if (!galleries && ContentType.GALLERY.equals(m.contentType)) continue;
                    List<Long> dates = db.chapterDao().recentDates(m.id);
                    Long next = predict(dates, today);
                    if (next == null) continue;
                    Guess g = new Guess(); g.manga = m; g.when = next;
                    List<Guess> l = result.get(key(next)); if (l == null) { l = new ArrayList<>(); result.put(key(next), l); }
                    l.add(g);
                }
            } catch (Throwable ignored) { }
            if (getActivity() != null) getActivity().runOnUiThread(() -> {
                if (binding == null) return;
                byDay.clear(); byDay.putAll(result);
                render();
            });
        }, "upcoming").start();
    }

    /** Next expected release in millis, or null when the title has no usable rhythm. */
    private static Long predict(List<Long> datesDesc, long today) {
        if (datesDesc == null || datesDesc.size() < 3) return null;
        List<Long> gaps = new ArrayList<>();
        for (int i = 0; i + 1 < datesDesc.size(); i++) {
            long g = (datesDesc.get(i) - datesDesc.get(i + 1)) / 86_400_000L;
            if (g >= 1) gaps.add(g);
        }
        if (gaps.size() < 2) return null;
        Collections.sort(gaps);
        long median = gaps.get(gaps.size() / 2);
        if (median < 1 || median > 45) return null;
        long last = startOfDay(datesDesc.get(0));
        long step = median * 86_400_000L;
        if (today - last > step * 4) return null;                    // stalled: no longer on a schedule
        long next = last + step;
        while (next < today) next += step;
        if (next - today > 90L * 86_400_000L) return null;
        return next;
    }

    private void render() {
        android.content.Context ctx = requireContext();
        host.removeAllViews();
        int fg = ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorOnSurface);
        int dim = ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorOnSurfaceVariant);
        int primary = ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorPrimary);

        LinearLayout nav = new LinearLayout(ctx);
        nav.setGravity(Gravity.CENTER_VERTICAL);
        nav.setPadding(SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8), 0);
        nav.addView(arrow(ctx, com.fountainpdl.comifountain.R.drawable.ic_back, "Previous month", -1));
        TextView title = new TextView(ctx);
        title.setText(new java.text.SimpleDateFormat("MMMM yyyy", Locale.getDefault()).format(month.getTime()));
        title.setTextSize(18); title.setTypeface(null, android.graphics.Typeface.BOLD); title.setTextColor(fg);
        title.setGravity(Gravity.CENTER);
        nav.addView(title, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        ImageButton next = arrow(ctx, com.fountainpdl.comifountain.R.drawable.ic_back, "Next month", +1);
        next.setRotation(180);
        nav.addView(next);
        host.addView(nav);

        GridLayout grid = new GridLayout(ctx);
        grid.setColumnCount(7);
        grid.setPadding(SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8));
        Calendar first = (Calendar) month.clone();
        int firstDow = first.getFirstDayOfWeek();
        String[] names = {"S", "M", "T", "W", "T", "F", "S"};
        for (int i = 0; i < 7; i++) grid.addView(cell(ctx, names[(firstDow - 1 + i) % 7], dim, false, false, primary));
        int lead = (first.get(Calendar.DAY_OF_WEEK) - firstDow + 7) % 7;
        for (int i = 0; i < lead; i++) grid.addView(cell(ctx, "", dim, false, false, primary));
        int days = first.getActualMaximum(Calendar.DAY_OF_MONTH);
        int todayKey = key(Calendar.getInstance());
        for (int d = 1; d <= days; d++) {
            Calendar day = (Calendar) first.clone(); day.set(Calendar.DAY_OF_MONTH, d);
            final int k = key(day);
            boolean has = byDay.containsKey(k);
            TextView cell = cell(ctx, String.valueOf(d), k == todayKey ? primary : fg, has, k == selectedKey, primary);
            cell.setOnClickListener(v -> { selectedKey = k; render(); });
            grid.addView(cell);
        }
        host.addView(grid);

        List<Guess> list = byDay.get(selectedKey);
        TextView head = new TextView(ctx);
        head.setPadding(SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 4));
        head.setTextColor(primary); head.setTypeface(null, android.graphics.Typeface.BOLD);
        head.setText(byDay.isEmpty() ? "No predictions yet" : "Expected on this day");
        host.addView(head);
        if (list == null || list.isEmpty()) {
            SettingsKit.action(ctx, host, byDay.isEmpty() ? "Nothing to predict yet"
                : "No titles expected on this day",
                byDay.isEmpty() ? "Needs library titles with at least three dated chapters. Update your library first." : "Days with a dot have releases.", 0, null);
        } else {
            for (Guess g : list) {
                SettingsKit.action(ctx, host, g.manga.title, g.manga.sourceName, 0, v -> {
                    if (getActivity() instanceof MainActivity)
                        ((MainActivity) getActivity()).pushFragment(MangaDetailFragment.newInstance(g.manga.id), "detail_" + g.manga.id);
                });
            }
        }
        TextView note = new TextView(ctx);
        note.setPadding(SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 16));
        note.setTextColor(dim); note.setTextSize(12);
        note.setText("Dates are estimates based on how often each title has updated lately; they are not announced release dates.");
        host.addView(note);
    }

    private ImageButton arrow(android.content.Context c, int icon, String desc, int delta) {
        ImageButton b = new ImageButton(c);
        b.setImageResource(icon);
        b.setBackgroundResource(android.R.color.transparent);
        b.setContentDescription(desc); b.setTooltipText(desc);
        b.setLayoutParams(new LinearLayout.LayoutParams(SettingsKit.dp(c, 44), SettingsKit.dp(c, 44)));
        b.setOnClickListener(v -> { month.add(Calendar.MONTH, delta); render(); });
        return b;
    }

    private TextView cell(android.content.Context c, String text, int color, boolean dot, boolean selected, int primary) {
        TextView t = new TextView(c);
        t.setText(dot ? text + "\n●" : text);
        t.setGravity(Gravity.CENTER);
        t.setTextColor(color);
        t.setTextSize(14);
        GridLayout.LayoutParams lp = new GridLayout.LayoutParams(GridLayout.spec(GridLayout.UNDEFINED, 1f), GridLayout.spec(GridLayout.UNDEFINED, 1f));
        lp.width = 0; lp.height = SettingsKit.dp(c, 48);
        t.setLayoutParams(lp);
        if (selected) {
            android.graphics.drawable.GradientDrawable g = new android.graphics.drawable.GradientDrawable();
            g.setShape(android.graphics.drawable.GradientDrawable.RECTANGLE);
            g.setCornerRadius(SettingsKit.dp(c, 12));
            g.setStroke(SettingsKit.dp(c, 2), primary);
            t.setBackground(g);
        }
        return t;
    }

    private static int key(Calendar c) { return c.get(Calendar.YEAR) * 10000 + (c.get(Calendar.MONTH) + 1) * 100 + c.get(Calendar.DAY_OF_MONTH); }
    private static int key(long ms) { Calendar c = Calendar.getInstance(); c.setTimeInMillis(ms); return key(c); }
    private static long startOfDay(long ms) {
        Calendar c = Calendar.getInstance(); c.setTimeInMillis(ms);
        c.set(Calendar.HOUR_OF_DAY, 0); c.set(Calendar.MINUTE, 0); c.set(Calendar.SECOND, 0); c.set(Calendar.MILLISECOND, 0);
        return c.getTimeInMillis();
    }
}
CF_EOF_33
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/updates/UpdatesFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/updates/UpdatesFragment.java' <<'CF_EOF_34'
package com.fountainpdl.comifountain.ui.updates;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.UpdateItem;
import com.fountainpdl.comifountain.databinding.FragmentUpdatesBinding;
import com.fountainpdl.comifountain.download.DownloadManager;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import java.text.SimpleDateFormat;
import java.util.*;

/** New chapters across the library, newest first, grouped by day (Mihon-style). */
public class UpdatesFragment extends Fragment {

    private FragmentUpdatesBinding binding;
    private static final SimpleDateFormat DAY = new SimpleDateFormat("dd MMM yyyy", Locale.getDefault());

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentUpdatesBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        AppPreferences prefs = AppPreferences.getInstance(requireContext());
        final Map<String, UpdateItem> byChapter = new HashMap<>();

        RecentsAdapter adapter = new RecentsAdapter(new RecentsAdapter.Listener() {
            @Override public void onOpen(RecentsAdapter.Row r) {
                if (getActivity() instanceof MainActivity)
                    ((MainActivity) getActivity()).pushFragment(ReaderFragment.newInstance(r.mangaId, r.chapterId), "reader");
            }
            @Override public void onAction(RecentsAdapter.Row r) {
                UpdateItem u = byChapter.get(r.chapterId);
                if (u == null) return;
                Chapter ch = u.chapter;
                DownloadManager dm = DownloadManager.getInstance(requireContext());
                if (ch.isDownloaded()) dm.deleteDownload(ch);
                else if (!dm.isDownloading(ch.id)) {
                    final android.content.Context app = requireContext().getApplicationContext();
                    new Thread(() -> dm.enqueue(ch.mangaId, Collections.singletonList(ch), null)).start();
                    com.fountainpdl.comifountain.ui.common.ToastManager.show(app, "Queued " + ch.displayName());
                }
            }
        });
        binding.updatesRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.updatesRecycler.setAdapter(adapter);

        com.fountainpdl.comifountain.security.PinManager.observe(getViewLifecycleOwner(), repo.observeRecentUpdates(), list -> {
            if (list == null) return;
            boolean onlyUnread = prefs.isUpdatesOnlyUnread();
            List<RecentsAdapter.Row> rows = new ArrayList<>();
            byChapter.clear();
            String lastDay = null;
            for (UpdateItem u : list) {
                if (onlyUnread && u.chapter.isRead) continue;
                if (!com.fountainpdl.comifountain.security.PinManager.galleriesVisible()
                        && com.fountainpdl.comifountain.sources.ContentType.GALLERY.equals(u.contentType)) continue;
                String day = DAY.format(new Date(u.chapter.date));
                if (!day.equals(lastDay)) {
                    RecentsAdapter.Row h = new RecentsAdapter.Row(); h.header = day; rows.add(h); lastDay = day;
                }
                RecentsAdapter.Row r = new RecentsAdapter.Row();
                r.mangaId = u.chapter.mangaId; r.chapterId = u.chapter.id; r.cover = u.mangaCover;
                r.title = u.mangaTitle; r.chapter = u.chapter.displayName();
                r.unread = !u.chapter.isRead; r.downloaded = u.chapter.isDownloaded();
                r.actionIcon = u.chapter.isDownloaded() ? R.drawable.ic_download_done : R.drawable.ic_download;
                byChapter.put(r.chapterId, u);
                rows.add(r);
            }
            adapter.submit(rows);
            binding.emptyUpdates.setVisibility(rows.isEmpty() ? View.VISIBLE : View.GONE);
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_34
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_add.xml')"
cat > 'app/src/main/res/drawable/ic_add.xml' <<'CF_EOF_35'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M19,13h-6v6h-2v-6H5v-2h6V5h2v6h6v2z"/>
</vector>
CF_EOF_35
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_arrow_down.xml')"
cat > 'app/src/main/res/drawable/ic_arrow_down.xml' <<'CF_EOF_36'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M7.41,8.59L12,13.17l4.59,-4.58L18,10l-6,6 -6,-6 1.41,-1.41z"/>
</vector>
CF_EOF_36
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_arrow_up.xml')"
cat > 'app/src/main/res/drawable/ic_arrow_up.xml' <<'CF_EOF_37'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M7.41,15.41L12,10.83l4.59,4.58L18,14l-6,-6 -6,6z"/>
</vector>
CF_EOF_37
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_backspace.xml')"
cat > 'app/src/main/res/drawable/ic_backspace.xml' <<'CF_EOF_38'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M22,3H7c-0.69,0 -1.23,0.35 -1.59,0.88L0,12l5.41,8.11c0.36,0.53 0.9,0.89 1.59,0.89h15c1.1,0 2,-0.9 2,-2V5c0,-1.1 -0.9,-2 -2,-2zM19,15.59L17.59,17 14,13.41 10.41,17 9,15.59 12.59,12 9,8.41 10.41,7 14,10.59 17.59,7 19,8.41 15.41,12 19,15.59z"/>
</vector>
CF_EOF_38
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_calendar.xml')"
cat > 'app/src/main/res/drawable/ic_calendar.xml' <<'CF_EOF_39'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M19,3h-1V1h-2v2H8V1H6v2H5C3.89,3 3.01,3.9 3.01,5L3,19c0,1.1 0.89,2 2,2h14c1.1,0 2,-0.9 2,-2V5c0,-1.1 -0.9,-2 -2,-2zM19,19H5V8h14v11zM7,10h5v5H7z"/>
</vector>
CF_EOF_39
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_delete.xml')"
cat > 'app/src/main/res/drawable/ic_delete.xml' <<'CF_EOF_40'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M6,19c0,1.1 0.9,2 2,2h8c1.1,0 2,-0.9 2,-2V7H6v12zM19,4h-3.5l-1,-1h-5l-1,1H5v2h14V4z"/>
</vector>
CF_EOF_40
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_edit.xml')"
cat > 'app/src/main/res/drawable/ic_edit.xml' <<'CF_EOF_41'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M3,17.25V21h3.75L17.81,9.94l-3.75,-3.75L3,17.25zM20.71,7.04c0.39,-0.39 0.39,-1.02 0,-1.41l-2.34,-2.34c-0.39,-0.39 -1.02,-0.39 -1.41,0l-1.83,1.83 3.75,3.75 1.83,-1.83z"/>
</vector>
CF_EOF_41
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_filter.xml')"
cat > 'app/src/main/res/drawable/ic_filter.xml' <<'CF_EOF_42'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M10,18h4v-2h-4v2zM3,6v2h18V6H3zM6,13h12v-2H6v2z"/>
</vector>
CF_EOF_42
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_label.xml')"
cat > 'app/src/main/res/drawable/ic_label.xml' <<'CF_EOF_43'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M17.63,5.84C17.27,5.33 16.67,5 16,5L5,5.01C3.9,5.01 3,5.9 3,7v10c0,1.1 0.9,1.99 2,1.99L16,19c0.67,0 1.27,-0.33 1.63,-0.84L22,12l-4.37,-6.16z"/>
</vector>
CF_EOF_43
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_lock.xml')"
cat > 'app/src/main/res/drawable/ic_lock.xml' <<'CF_EOF_44'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M18,8h-1V6c0,-2.76 -2.24,-5 -5,-5S7,3.24 7,6v2H6c-1.1,0 -2,0.9 -2,2v10c0,1.1 0.9,2 2,2h12c1.1,0 2,-0.9 2,-2V10c0,-1.1 -0.9,-2 -2,-2zM12,17c-1.1,0 -2,-0.9 -2,-2s0.9,-2 2,-2 2,0.9 2,2 -0.9,2 -2,2zM15.1,8H8.9V6c0,-1.71 1.39,-3.1 3.1,-3.1 1.71,0 3.1,1.39 3.1,3.1v2z"/>
</vector>
CF_EOF_44
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_stats.xml')"
cat > 'app/src/main/res/drawable/ic_stats.xml' <<'CF_EOF_45'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M5,9.2h3V19H5zM10.6,5h2.8v14h-2.8zM16.2,13H19v6h-2.8z"/>
</vector>
CF_EOF_45
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_track.xml')"
cat > 'app/src/main/res/drawable/ic_track.xml' <<'CF_EOF_46'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M17,3H7C5.9,3 5,3.9 5,5v16l7,-3 7,3V5c0,-1.1 -0.9,-2 -2,-2zM15.5,13.5l-1.1,-1.1 -2.4,2.4 -1,-1 -1.1,1.1 2.1,2.1 3.5,-3.5z"/>
</vector>
CF_EOF_46
mkdir -p "$(dirname 'app/src/main/res/layout/fragment_library.xml')"
cat > 'app/src/main/res/layout/fragment_library.xml' <<'CF_EOF_47'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <!-- Header -->
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
        android:orientation="horizontal" android:gravity="center_vertical"
        android:padding="12dp">
        <TextView android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:text="Library" android:paddingStart="4dp"
            android:textSize="24sp" android:textStyle="bold" android:textColor="?attr/colorOnSurface"/>
        <ImageButton android:id="@+id/filter_btn"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_filter"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Filter, sort and display" android:tooltipText="Filter, sort and display"/>
        <ImageButton android:id="@+id/unlock_btn"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_lock" android:visibility="gone"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Unlock galleries" android:tooltipText="Unlock galleries"/>
        <ImageButton android:id="@+id/downloads_btn"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_download"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Downloads" android:tooltipText="Downloads"/>
        <ImageButton android:id="@+id/toggle_list"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_view_list"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="List view" android:tooltipText="List view"/>
        <ImageButton android:id="@+id/toggle_grid"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_grid_view"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Grid view" android:tooltipText="Grid view"
            android:layout_marginStart="4dp"/>
    </LinearLayout>

    <com.google.android.material.tabs.TabLayout
        android:id="@+id/library_tabs"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        app:tabMode="fixed" app:tabIndicatorColor="?attr/colorPrimary" app:tabSelectedTextColor="?attr/colorPrimary"/>

    <HorizontalScrollView android:id="@+id/category_scroll"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:scrollbars="none" android:visibility="gone">
        <com.google.android.material.chip.ChipGroup android:id="@+id/category_chips"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:paddingHorizontal="12dp" app:singleSelection="true" app:selectionRequired="true"
            app:singleLine="true"/>
    </HorizontalScrollView>

    <!-- Search -->
    <EditText android:id="@+id/search_library"
        android:layout_width="match_parent" android:layout_height="48dp"
        android:layout_marginHorizontal="12dp" android:layout_marginBottom="8dp"
        android:hint="Search library…" android:paddingHorizontal="12dp"
        android:background="@drawable/bg_search_field"
        android:imeOptions="actionSearch" android:singleLine="true"/>

    <!-- Count + category label -->
    <TextView android:id="@+id/library_count"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:paddingHorizontal="16dp" android:paddingBottom="4dp"
        android:textSize="12sp" android:alpha="0.6"/>

    <!-- List -->
    <androidx.swiperefreshlayout.widget.SwipeRefreshLayout
        android:id="@+id/swipe_refresh"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1">
        <androidx.recyclerview.widget.RecyclerView
            android:id="@+id/library_recycler"
            android:layout_width="match_parent" android:layout_height="match_parent"
            android:padding="8dp" android:clipToPadding="false"/>
    </androidx.swiperefreshlayout.widget.SwipeRefreshLayout>

    <com.fountainpdl.comifountain.ui.common.EmptyStateView android:id="@+id/empty_state"
        android:tag="logo" android:text="Your library is empty.
Search a title and tap Add to Library."
        android:layout_width="match_parent" android:layout_height="wrap_content" android:visibility="gone"/>

</LinearLayout>
CF_EOF_47
mkdir -p "$(dirname 'app/src/main/res/layout/fragment_manga_detail.xml')"
cat > 'app/src/main/res/layout/fragment_manga_detail.xml' <<'CF_EOF_48'
<?xml version="1.0" encoding="utf-8"?>
<androidx.constraintlayout.widget.ConstraintLayout
    xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="?android:attr/colorBackground">

    <LinearLayout android:id="@+id/detail_top_bar"
        android:layout_width="0dp" android:layout_height="56dp"
        android:orientation="horizontal" android:gravity="center_vertical"
        android:background="?attr/colorSurface"
        app:layout_constraintTop_toTopOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent">

        <ImageButton android:id="@+id/detail_back_btn"
            android:layout_width="48dp" android:layout_height="48dp"
            android:src="@drawable/ic_back"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Back"/>

        <TextView android:id="@+id/detail_title"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:textSize="18sp" android:textStyle="bold"
            android:singleLine="true" android:ellipsize="end" android:paddingEnd="8dp"/>

    </LinearLayout>

    <ProgressBar android:id="@+id/detail_progress"
        android:layout_width="match_parent" android:layout_height="4dp"
        android:indeterminate="true" android:visibility="gone"
        style="@style/Widget.Material3.LinearProgressIndicator"
        app:layout_constraintTop_toBottomOf="@id/detail_top_bar"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent"/>

    <androidx.core.widget.NestedScrollView
        android:layout_width="0dp" android:layout_height="0dp"
        android:clipToPadding="false" android:paddingBottom="88dp"
        app:layout_constraintTop_toBottomOf="@id/detail_progress"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent">

        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="vertical">

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:padding="16dp">

                <ImageView android:id="@+id/detail_cover"
                    android:layout_width="110dp" android:layout_height="165dp"
                    android:scaleType="centerCrop" android:background="?attr/colorSurfaceVariant"/>

                <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                    android:layout_weight="1" android:orientation="vertical" android:paddingStart="16dp">

                    <TextView android:id="@+id/detail_author"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:textSize="14sp" android:alpha="0.8"/>

                    <TextView android:id="@+id/detail_status"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:textSize="13sp" android:paddingTop="4dp" android:alpha="0.7"/>

                </LinearLayout>
            </LinearLayout>

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:paddingHorizontal="8dp">
                <com.google.android.material.button.MaterialButton android:id="@+id/library_btn"
                    android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
                    android:text="Add to library" android:textSize="12sp" android:singleLine="true" android:ellipsize="end"
                    app:icon="@drawable/ic_bookmark" app:iconGravity="top" app:iconTint="?attr/colorPrimary"
                    style="@style/Widget.Material3.Button.TextButton"/>
                <com.google.android.material.button.MaterialButton android:id="@+id/download_menu_btn"
                    android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
                    android:text="Download" android:textSize="12sp" android:singleLine="true" android:ellipsize="end"
                    app:icon="@drawable/ic_download" app:iconGravity="top" app:iconTint="?attr/colorPrimary"
                    style="@style/Widget.Material3.Button.TextButton"/>
                <com.google.android.material.button.MaterialButton android:id="@+id/source_btn"
                    android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
                    android:text="Source: Auto" android:textSize="12sp" android:singleLine="true" android:ellipsize="end"
                    app:icon="@drawable/ic_swap" app:iconGravity="top" app:iconTint="?attr/colorPrimary"
                    style="@style/Widget.Material3.Button.TextButton"/>
                <com.google.android.material.button.MaterialButton android:id="@+id/more_sources_btn"
                    android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
                    android:text="Find more" android:textSize="12sp" android:singleLine="true" android:ellipsize="end"
                    app:icon="@drawable/ic_search" app:iconGravity="top" app:iconTint="?attr/colorPrimary"
                    style="@style/Widget.Material3.Button.TextButton"/>
            </LinearLayout>

            <TextView android:id="@+id/detail_description"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:paddingHorizontal="16dp" android:paddingVertical="8dp"
                android:textSize="14sp" android:alpha="0.85" android:maxLines="4" android:ellipsize="end"/>

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:gravity="center_vertical"
                android:paddingHorizontal="16dp" android:paddingVertical="8dp">
                <TextView android:id="@+id/chapter_count"
                    android:layout_width="0dp" android:layout_height="wrap_content"
                    android:layout_weight="1" android:textStyle="bold"/>
                <com.google.android.material.button.MaterialButton android:id="@+id/track_btn"
                    android:layout_width="wrap_content" android:layout_height="wrap_content"
                    android:text="Track" android:textSize="12sp"
                    app:icon="@drawable/ic_track" app:iconSize="18dp"
                    style="@style/Widget.Material3.Button.TextButton"/>
            </LinearLayout>

            <androidx.recyclerview.widget.RecyclerView android:id="@+id/chapter_recycler"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:nestedScrollingEnabled="false"/>

        <TextView
            android:id="@+id/empty_chapters"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="No chapters found"
            android:gravity="center"
            android:padding="24dp"
            android:visibility="gone"
            android:alpha="0.6"/>

        </LinearLayout>
    </androidx.core.widget.NestedScrollView>

    <com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton
        android:id="@+id/continue_btn"
        android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:layout_margin="16dp" android:text="Start reading"
        app:icon="@drawable/ic_reader"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintEnd_toEndOf="parent"/>

</androidx.constraintlayout.widget.ConstraintLayout>
CF_EOF_48
mkdir -p "$(dirname 'app/src/main/res/layout/fragment_reader.xml')"
cat > 'app/src/main/res/layout/fragment_reader.xml' <<'CF_EOF_49'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="#000">

    <androidx.viewpager2.widget.ViewPager2
        android:id="@+id/reader_pager"
        android:layout_width="match_parent" android:layout_height="match_parent"/>

    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/webtoon_recycler"
        android:layout_width="match_parent" android:layout_height="match_parent"
        android:visibility="gone"/>

    <ProgressBar android:id="@+id/reader_progress"
        android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:layout_gravity="center" android:visibility="gone"/>

    <!-- TOP BAR (Mihon style: back, title + chapter, switch source) -->
    <LinearLayout android:id="@+id/reader_top_bar"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="top" android:orientation="horizontal"
        android:gravity="center_vertical" android:background="?attr/colorSurface"
        android:paddingHorizontal="4dp" android:paddingVertical="4dp" android:visibility="gone">
        <ImageButton android:id="@+id/reader_back_btn"
            android:layout_width="48dp" android:layout_height="48dp"
            android:src="@drawable/ic_back" android:padding="12dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Back" android:tooltipText="Back"/>

        <LinearLayout android:id="@+id/reader_chapter_pill"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:layout_marginHorizontal="4dp"
            android:orientation="vertical"
            android:background="?attr/selectableItemBackground"
            android:paddingHorizontal="8dp" android:paddingVertical="4dp"
            android:clickable="true" android:focusable="true">
            <TextView android:id="@+id/reader_chapter_title"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:text="Chapter" android:textColor="?attr/colorOnSurface"
                android:textSize="16sp" android:textStyle="bold"
                android:singleLine="true" android:ellipsize="end"/>
            <TextView android:id="@+id/reader_chapter_subtitle"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:text="" android:textColor="?attr/colorOnSurfaceVariant"
                android:textSize="12sp" android:singleLine="true" android:ellipsize="end"/>
        </LinearLayout>
        <ImageButton android:id="@+id/reader_source_btn"
            android:layout_width="48dp" android:layout_height="48dp"
            android:src="@drawable/ic_swap" android:padding="12dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Switch source" android:tooltipText="Switch source"/>

    </LinearLayout>

    <!-- BOTTOM: floating page bar + toolbar (Mihon style) -->
    <LinearLayout android:id="@+id/reader_bottom_bar"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="bottom" android:orientation="vertical"
        android:visibility="gone">

        <LinearLayout android:id="@+id/reader_page_bar"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="horizontal" android:gravity="center_vertical"
            android:layout_marginHorizontal="12dp" android:layout_marginBottom="8dp"
            android:paddingHorizontal="8dp" android:paddingVertical="4dp"
            android:background="@drawable/bg_reader_bar">
            <ImageButton android:id="@+id/reader_prev_chapter"
                android:layout_width="44dp" android:layout_height="44dp"
                android:src="@drawable/ic_prev_chapter" android:padding="10dp"
                android:background="?attr/selectableItemBackgroundBorderless"
                android:contentDescription="Previous chapter" android:tooltipText="Previous chapter"/>
            <TextView android:id="@+id/page_indicator"
                android:layout_width="wrap_content" android:layout_height="wrap_content"
                android:minWidth="56dp" android:textColor="?attr/colorOnSurface"
                android:textSize="13sp" android:gravity="center"/>
            <com.google.android.material.slider.Slider
                android:id="@+id/page_slider"
                android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:valueFrom="0" android:valueTo="1"
                android:stepSize="1" app:labelBehavior="gone"/>
            <ImageButton android:id="@+id/reader_next_chapter"
                android:layout_width="44dp" android:layout_height="44dp"
                android:src="@drawable/ic_next_chapter" android:padding="10dp"
                android:background="?attr/selectableItemBackgroundBorderless"
                android:contentDescription="Next chapter" android:tooltipText="Next chapter"/>
        </LinearLayout>

        <LinearLayout android:id="@+id/reader_toolbar"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="horizontal" android:gravity="center"
            android:background="?attr/colorSurface" android:paddingVertical="4dp">
        <ImageButton android:id="@+id/reader_rotate_btn"
            android:layout_width="0dp" android:layout_weight="1" android:layout_height="48dp"
            android:src="@drawable/ic_rotate" android:padding="12dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Rotation" android:tooltipText="Rotation"/>
        <ImageButton android:id="@+id/reader_mode_btn"
            android:layout_width="0dp" android:layout_weight="1" android:layout_height="48dp"
            android:src="@drawable/ic_reader" android:padding="12dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Reading mode" android:tooltipText="Reading mode"/>
        <ImageButton android:id="@+id/reader_crop_btn"
            android:layout_width="0dp" android:layout_weight="1" android:layout_height="48dp"
            android:src="@drawable/ic_crop" android:padding="12dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Crop borders" android:tooltipText="Crop borders"/>
        <ImageButton android:id="@+id/reader_settings_btn"
            android:layout_width="0dp" android:layout_weight="1" android:layout_height="48dp"
            android:src="@drawable/ic_settings" android:padding="12dp"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Reader settings" android:tooltipText="Reader settings"/>
        </LinearLayout>
    </LinearLayout>
</FrameLayout>
CF_EOF_49
mkdir -p "$(dirname 'app/src/main/res/layout/fragment_recents.xml')"
cat > 'app/src/main/res/layout/fragment_recents.xml' <<'CF_EOF_50'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <LinearLayout android:layout_width="match_parent" android:layout_height="64dp"
        android:orientation="horizontal" android:gravity="center_vertical" android:paddingHorizontal="16dp">
        <TextView android:id="@+id/recents_title" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="Recents" android:textSize="22sp" android:textStyle="bold"
            android:textColor="?attr/colorOnSurface"/>
        <ImageButton android:id="@+id/recents_calendar" android:layout_width="44dp" android:layout_height="44dp"
            android:src="@drawable/ic_calendar" android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Upcoming releases" android:tooltipText="Upcoming releases"/>
        <ImageButton android:id="@+id/recents_refresh" android:layout_width="44dp" android:layout_height="44dp"
            android:src="@drawable/ic_refresh" android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Update library" android:tooltipText="Update library"/>
    </LinearLayout>

    <com.google.android.material.button.MaterialButtonToggleGroup
        android:id="@+id/recents_toggle"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_marginHorizontal="16dp"
        app:singleSelection="true" app:selectionRequired="true">
        <Button android:id="@+id/recents_btn_updates" style="?attr/materialButtonOutlinedStyle"
            android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="Updates"/>
        <Button android:id="@+id/recents_btn_history" style="?attr/materialButtonOutlinedStyle"
            android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="History"/>
    </com.google.android.material.button.MaterialButtonToggleGroup>

    <com.google.android.material.progressindicator.LinearProgressIndicator
        android:id="@+id/recents_progress" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_marginTop="8dp" android:visibility="gone" android:max="100"/>

    <TextView android:id="@+id/recents_status" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:paddingHorizontal="16dp" android:paddingTop="10dp" android:paddingBottom="2dp"
        android:textSize="12sp" android:textColor="?attr/colorOnSurfaceVariant"/>

    <FrameLayout android:id="@+id/recents_container"
        android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1"/>
</LinearLayout>
CF_EOF_50
mkdir -p "$(dirname 'app/src/main/res/values/themes.xml')"
cat > 'app/src/main/res/values/themes.xml' <<'CF_EOF_51'
<?xml version="1.0" encoding="utf-8"?>
<resources>

    <!-- Base theme: follows the system light/dark setting (AppCompatDelegate also lets the user force one). -->
    <style name="Theme.ComiFountain" parent="Theme.Material3.DayNight.NoActionBar">
        <item name="colorPrimary">@color/cf_purple</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_purple_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_purple_on_container</item>
        <item name="colorSecondary">@color/cf_red</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_red_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_red_on_container</item>
        <item name="android:statusBarColor">@android:color/transparent</item>
        <item name="android:windowLayoutInDisplayCutoutMode">shortEdges</item>
        <item name="android:windowSplashScreenBackground">@color/cf_splash_bg</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/ic_launcher_foreground</item>
    </style>

    <style name="Theme.ComiFountain.Reader" parent="Theme.ComiFountain"/>

    <!-- Full-screen dialogs (PIN pad): app theme, no floating window -->
    <style name="CF_FullscreenDialog" parent="Theme.ComiFountain">
        <item name="android:windowIsFloating">false</item>
        <item name="android:windowBackground">?attr/colorSurface</item>
        <item name="android:windowFullscreen">false</item>
    </style>

    <style name="ThemeOverlay.CF.Primary.Purple" parent="">
        <item name="colorPrimary">@color/cf_purple</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_purple_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_purple_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Purple" parent="">
        <item name="colorSecondary">@color/cf_purple</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_purple_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_purple_on_container</item>
        <item name="colorTertiary">@color/cf_purple</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Red" parent="">
        <item name="colorPrimary">@color/cf_red</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_red_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_red_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Red" parent="">
        <item name="colorSecondary">@color/cf_red</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_red_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_red_on_container</item>
        <item name="colorTertiary">@color/cf_red</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Blue" parent="">
        <item name="colorPrimary">@color/cf_blue</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_blue_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_blue_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Blue" parent="">
        <item name="colorSecondary">@color/cf_blue</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_blue_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_blue_on_container</item>
        <item name="colorTertiary">@color/cf_blue</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Teal" parent="">
        <item name="colorPrimary">@color/cf_teal</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_teal_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_teal_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Teal" parent="">
        <item name="colorSecondary">@color/cf_teal</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_teal_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_teal_on_container</item>
        <item name="colorTertiary">@color/cf_teal</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Green" parent="">
        <item name="colorPrimary">@color/cf_green</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_green_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_green_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Green" parent="">
        <item name="colorSecondary">@color/cf_green</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_green_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_green_on_container</item>
        <item name="colorTertiary">@color/cf_green</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Orange" parent="">
        <item name="colorPrimary">@color/cf_orange</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_orange_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_orange_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Orange" parent="">
        <item name="colorSecondary">@color/cf_orange</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_orange_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_orange_on_container</item>
        <item name="colorTertiary">@color/cf_orange</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Pink" parent="">
        <item name="colorPrimary">@color/cf_pink</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_pink_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_pink_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Pink" parent="">
        <item name="colorSecondary">@color/cf_pink</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_pink_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_pink_on_container</item>
        <item name="colorTertiary">@color/cf_pink</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Amber" parent="">
        <item name="colorPrimary">@color/cf_amber</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_amber_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_amber_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Amber" parent="">
        <item name="colorSecondary">@color/cf_amber</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_amber_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_amber_on_container</item>
        <item name="colorTertiary">@color/cf_amber</item>
    </style>

    <!-- AMOLED: empty in light mode, pure black surfaces in dark mode (see values-night) -->
    <style name="ThemeOverlay.CF.Amoled" parent=""/>
</resources>
CF_EOF_51
echo Applied 51 files
