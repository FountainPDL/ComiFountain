#!/data/data/com.termux/files/usr/bin/bash
# ComiFountain update: downloads page, all-sources picker, alt names, settings, reader prefs, speed
set -e
mkdir -p "app/src/main/java/com/fountainpdl/comifountain"
cat > "app/src/main/java/com/fountainpdl/comifountain/MainActivity.java" << 'CF_EOF_0'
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

    @Override protected void onCreate(Bundle saved) {
        ThemeHelper.applyTheme(this);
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
                setEnabled(false);
                getOnBackPressedDispatcher().onBackPressed();
            }
        });
        if (saved == null) { showFragment(TAG_LIBRARY); autoUpdateLibrary(); }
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

    private void setupNav() {
        binding.bottomNav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == R.id.nav_library)  { showFragment(TAG_LIBRARY);  return true; }
            if (id == R.id.nav_search)   { showFragment(TAG_SEARCH);   return true; }
            if (id == R.id.nav_sources)  { showFragment(TAG_SOURCES);  return true; }
            if (id == R.id.nav_updates)  { showFragment(TAG_UPDATES);  return true; }
            if (id == R.id.nav_settings) { showFragment(TAG_SETTINGS); return true; }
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
            case TAG_UPDATES:  return new UpdatesFragment();
            case TAG_SETTINGS: return new SettingsFragment();
            case TAG_HISTORY:  return new HistoryFragment();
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
CF_EOF_0
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/MangaRepository.java" << 'CF_EOF_1'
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
    public void markAllRead(String mangaId) {
        exec.execute(() -> { chapterDao.markAllRead(mangaId); syncChapterStats(mangaId); });
    }
    public void markAllUnread(String mangaId) {
        exec.execute(() -> { chapterDao.markAllUnread(mangaId); syncChapterStats(mangaId); });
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
    public void deleteCategory(Category c) { exec.execute(() -> categoryDao.delete(c)); }

    // ── History ───────────────────────────────────────────────────────────────

    public LiveData<List<HistoryEntry>> getRecentHistory() { return historyDao.getRecent(); }
    public void recordHistory(String mangaId, String chapterId) {
        exec.execute(() -> historyDao.insert(new HistoryEntry(mangaId, chapterId)));
    }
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
CF_EOF_1
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/db"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/db/AppDatabase.java" << 'CF_EOF_2'
package com.fountainpdl.comifountain.data.db;

import android.content.Context;
import androidx.room.*;
import androidx.room.migration.Migration;
import com.fountainpdl.comifountain.data.model.*;

@Database(
    entities = {
        Manga.class, Chapter.class, Category.class,
        HistoryEntry.class, CustomSource.class, TachiyomiRepo.class,
        MangaSource.class, ChapterSource.class
    },
    version = 5,
    exportSchema = true
)
@TypeConverters(Converters.class)
public abstract class AppDatabase extends RoomDatabase {

    private static final String DB_NAME = "comifountain.db";

    public abstract MangaDao         mangaDao();
    public abstract ChapterDao       chapterDao();
    public abstract CategoryDao      categoryDao();
    public abstract HistoryDao       historyDao();
    public abstract CustomSourceDao  customSourceDao();
    public abstract TachiyomiRepoDao tachiyomiRepoDao();
    public abstract MangaSourceDao   mangaSourceDao();
    public abstract ChapterSourceDao chapterSourceDao();

    private static volatile AppDatabase INSTANCE;

    public static AppDatabase getInstance(Context context) {
        if (INSTANCE == null) synchronized (AppDatabase.class) {
            if (INSTANCE == null) {
                INSTANCE = Room.databaseBuilder(
                        context.getApplicationContext(), AppDatabase.class, DB_NAME)
                    .addMigrations(MIGRATION_1_2, MIGRATION_2_3, MIGRATION_3_4, MIGRATION_4_5)
                    .fallbackToDestructiveMigration()
                    .build();
            }
        }
        return INSTANCE;
    }

    static final Migration MIGRATION_1_2 = new Migration(1, 2) {
        @Override public void migrate(androidx.sqlite.db.SupportSQLiteDatabase db) {
            db.execSQL("CREATE TABLE IF NOT EXISTS `custom_sources` (" +
                "`id` TEXT NOT NULL PRIMARY KEY, `name` TEXT, `base_url` TEXT, " +
                "`search_path` TEXT, `lang` TEXT, `enabled` INTEGER NOT NULL DEFAULT 1, " +
                "`nsfw` INTEGER NOT NULL DEFAULT 0, `icon_url` TEXT, " +
                "`created_at` INTEGER NOT NULL DEFAULT 0, `notes` TEXT)");
        }
    };

    static final Migration MIGRATION_2_3 = new Migration(2, 3) {
        @Override public void migrate(androidx.sqlite.db.SupportSQLiteDatabase db) {
            db.execSQL("CREATE TABLE IF NOT EXISTS `tachiyomi_repos` (" +
                "`url` TEXT NOT NULL PRIMARY KEY, `name` TEXT, " +
                "`added_at` INTEGER NOT NULL DEFAULT 0)");
        }
    };

    /**
     * v4: unified titles. Adds the per-title source list and per-chapter source list, and back-fills them from the
     * existing single-source rows so current library entries keep working. SQL must match the entities exactly.
     */
    static final Migration MIGRATION_3_4 = new Migration(3, 4) {
        @Override public void migrate(androidx.sqlite.db.SupportSQLiteDatabase db) {
            db.execSQL("ALTER TABLE `manga` ADD COLUMN `title_key` TEXT");
            db.execSQL("ALTER TABLE `manga` ADD COLUMN `preferred_source` TEXT");
            db.execSQL("ALTER TABLE `manga` ADD COLUMN `content_type` TEXT");

            db.execSQL("CREATE TABLE IF NOT EXISTS `manga_sources` (" +
                "`manga_id` TEXT NOT NULL, `source_id` TEXT NOT NULL, `raw_id` TEXT, `url` TEXT, " +
                "`source_title` TEXT, `cover` TEXT, `chapter_count` INTEGER NOT NULL, " +
                "`last_sync` INTEGER NOT NULL, `failed` INTEGER NOT NULL, `priority` INTEGER NOT NULL, " +
                "PRIMARY KEY(`manga_id`, `source_id`), " +
                "FOREIGN KEY(`manga_id`) REFERENCES `manga`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )");
            db.execSQL("CREATE INDEX IF NOT EXISTS `index_manga_sources_manga_id` ON `manga_sources` (`manga_id`)");

            db.execSQL("CREATE TABLE IF NOT EXISTS `chapter_sources` (" +
                "`chapter_id` TEXT NOT NULL, `source_id` TEXT NOT NULL, `raw_chapter_id` TEXT, " +
                "`title` TEXT, `date` INTEGER NOT NULL, " +
                "PRIMARY KEY(`chapter_id`, `source_id`), " +
                "FOREIGN KEY(`chapter_id`) REFERENCES `chapters`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )");
            db.execSQL("CREATE INDEX IF NOT EXISTS `index_chapter_sources_chapter_id` ON `chapter_sources` (`chapter_id`)");

            db.execSQL("INSERT OR IGNORE INTO `manga_sources` " +
                "(`manga_id`, `source_id`, `raw_id`, `url`, `source_title`, `cover`, `chapter_count`, `last_sync`, `failed`, `priority`) " +
                "SELECT `id`, `source_id`, substr(`id`, instr(`id`, ':') + 1), `url`, `title`, `cover`, `chapter_count`, 0, 0, 0 " +
                "FROM `manga` WHERE `source_id` IS NOT NULL AND instr(`id`, ':') > 0");
            db.execSQL("INSERT OR IGNORE INTO `chapter_sources` " +
                "(`chapter_id`, `source_id`, `raw_chapter_id`, `title`, `date`) " +
                "SELECT `id`, `source_id`, substr(`id`, instr(`id`, ':') + 1), `title`, `date` " +
                "FROM `chapters` WHERE `source_id` IS NOT NULL AND instr(`id`, ':') > 0");
        }
    };

    /** v5: alternative names per title (search + cross-source matching). */
    static final Migration MIGRATION_4_5 = new Migration(4, 5) {
        @Override public void migrate(androidx.sqlite.db.SupportSQLiteDatabase db) {
            db.execSQL("ALTER TABLE `manga` ADD COLUMN `alt_titles` TEXT");
        }
    };
}
CF_EOF_2
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/db"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/db/ChapterDao.java" << 'CF_EOF_3'
package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.Chapter;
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
    @Query("UPDATE chapters SET is_read = 1 WHERE manga_id = :mangaId") void markAllRead(String mangaId);
    @Query("UPDATE chapters SET is_read = 0 WHERE manga_id = :mangaId") void markAllUnread(String mangaId);

    @Query("UPDATE chapters SET last_page_read = :page WHERE id = :id")
    void updateLastPageRead(String id, int page);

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
    @Query("SELECT chapters.*, manga.title AS manga_title FROM chapters JOIN manga ON manga.id = chapters.manga_id "
         + "WHERE chapters.downloaded_date > 0 ORDER BY manga.title COLLATE NOCASE, chapters.number")
    androidx.lifecycle.LiveData<List<com.fountainpdl.comifountain.data.model.DownloadedChapter>> observeDownloaded();

    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId AND downloaded_date > 0") int getDownloadedCount(String mangaId);
}
CF_EOF_3
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/db"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/db/MangaDao.java" << 'CF_EOF_4'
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
}
CF_EOF_4
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/model"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/model/DownloadedChapter.java" << 'CF_EOF_5'
package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** A downloaded chapter together with its title's name (query result, not a table). */
public class DownloadedChapter {
    @Embedded public Chapter chapter;
    @ColumnInfo(name = "manga_title") public String mangaTitle;
}
CF_EOF_5
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/model"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/model/Manga.java" << 'CF_EOF_6'
package com.fountainpdl.comifountain.data.model;
import androidx.annotation.NonNull;

import androidx.room.ColumnInfo;
import androidx.room.Entity;
import androidx.room.Ignore;
import androidx.room.PrimaryKey;
import java.util.ArrayList;
import java.util.List;

/**
 * Core manga model — Room entity + domain object.
 * Composite ID format: "sourceId:rawMangaId"  (e.g. "allanime:abc123")
 */
@Entity(tableName = "manga")
public class Manga {

    @PrimaryKey
    @NonNull
    @ColumnInfo(name = "id")
    public String id = "";

    @ColumnInfo(name = "title")         public String title;
    @ColumnInfo(name = "cover")         public String cover;
    @ColumnInfo(name = "description")   public String description;
    @ColumnInfo(name = "author")        public String author;
    @ColumnInfo(name = "genres")        public List<String> genres   = new ArrayList<>();
    @ColumnInfo(name = "status")        public String status;
    @ColumnInfo(name = "source_id")     public String sourceId;
    @ColumnInfo(name = "source_name")   public String sourceName;
    @ColumnInfo(name = "url")           public String url;
    @ColumnInfo(name = "added_date")    public long   addedDate;
    @ColumnInfo(name = "last_read")     public long   lastRead;
    @ColumnInfo(name = "progress")      public int    progress;
    @ColumnInfo(name = "in_library")    public boolean inLibrary;
    @ColumnInfo(name = "categories")    public List<String> categories = new ArrayList<>();
    @ColumnInfo(name = "chapter_count") public int    chapterCount;
    @ColumnInfo(name = "unread_count")  public int    unreadCount;
    @ColumnInfo(name = "last_chapter_date") public long lastChapterDate;
    /** Normalised title used to match the same work across sources (unified titles only). */
    @ColumnInfo(name = "title_key")        public String titleKey;
    /** Source the user picked to read from; null = automatic (best available, with fallback). */
    @ColumnInfo(name = "preferred_source") public String preferredSource;
    /** "manga" (default / null), "gallery" or "novel": decides the Library page. */
    @ColumnInfo(name = "content_type")     public String contentType;

    /** Other names for the work (English / romaji / native), joined with a newline. Used for matching across sources. */
    @ColumnInfo(name = "alt_titles")       public String altTitles;
    /** Filled by sources while parsing; merged into {@link #altTitles} when a unified title is saved. */
    @Ignore public List<String> altTitleList = new ArrayList<>();

    public List<String> altTitleListOrEmpty() {
        List<String> out = new ArrayList<>();
        if (altTitles != null) for (String t : altTitles.split("\n")) if (!t.trim().isEmpty()) out.add(t.trim());
        return out;
    }

    /** Loaded separately — not persisted in the manga table. */
    @Ignore public List<Chapter> chapters = new ArrayList<>();

    public Manga() {}

    @Ignore
    public Manga(String id, String title, String cover, String sourceId, String sourceName) {
        this.id         = id;
        this.title      = title;
        this.cover      = cover;
        this.sourceId   = sourceId;
        this.sourceName = sourceName;
        this.addedDate  = System.currentTimeMillis();
    }

    public static String buildId(String sourceId, String rawId) {
        return sourceId + ":" + rawId;
    }

    public String getRawId() {
        if (id == null || !id.contains(":")) return id;
        return id.substring(id.indexOf(':') + 1);
    }

    /** Unified titles ("t:<hash>") can be backed by several sources; older rows ("source:raw") have exactly one. */
    public boolean isUnified() { return id != null && id.startsWith(UNIFIED_PREFIX); }

    public static final String UNIFIED_PREFIX = "t:";

    public boolean isCompleted() { return "completed".equalsIgnoreCase(status); }

    @Override
    public String toString() {
        return "Manga{id='" + id + "', title='" + title + "', source='" + sourceName + "'}";
    }
}
CF_EOF_6
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/model"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/model/SourceHit.java" << 'CF_EOF_7'
package com.fountainpdl.comifountain.data.model;

/** A title as one source reported it (before it is merged into a unified title). */
public class SourceHit {
    public String sourceId;
    public String sourceName;
    public String rawId;
    public String title;
    public String cover;
    public String url;
    public java.util.List<String> altTitles = new java.util.ArrayList<>();

    public SourceHit() {}

    public SourceHit(String sourceId, String sourceName, String rawId, String title, String cover, String url) {
        this.sourceId = sourceId; this.sourceName = sourceName; this.rawId = rawId;
        this.title = title; this.cover = cover; this.url = url;
    }

    /** Builds a hit from a Manga returned by Source.search/browse/getMangaDetails. */
    public static SourceHit from(Manga m) {
        String raw = m.getRawId();
        SourceHit h = new SourceHit(m.sourceId, m.sourceName, raw, m.title, m.cover, m.url);
        if (m.altTitleList != null) h.altTitles.addAll(m.altTitleList);
        return h;
    }
}
CF_EOF_7
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/download"
cat > "app/src/main/java/com/fountainpdl/comifountain/download/DownloadManager.java" << 'CF_EOF_8'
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
CF_EOF_8
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/network"
cat > "app/src/main/java/com/fountainpdl/comifountain/network/GlideManager.java" << 'CF_EOF_9'
package com.fountainpdl.comifountain.network;

import android.content.Context;
import android.net.Uri;
import android.widget.ImageView;
import com.bumptech.glide.Glide;
import com.bumptech.glide.load.engine.DiskCacheStrategy;
import com.bumptech.glide.load.model.GlideUrl;
import com.bumptech.glide.load.model.LazyHeaders;
import com.fountainpdl.comifountain.R;
import java.io.File;
import java.net.URI;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Centralised image loading. Handles content:// and file paths, and attaches the Referer/Origin a site needs
 * (many CDNs refuse hot-linked images). Every source registers its host so covers and pages "come from" the
 * right site even when the CDN lives on another domain.
 */
public class GlideManager {

    private static final String UA = "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36";
    /** host (e.g. "toonily.com") -> site base URL used as Referer. */
    private static final Map<String, String> HOST_REFERERS = new ConcurrentHashMap<>();

    /** Called by SourceManager for every source so images from its host get the right Referer. */
    public static void registerSite(String baseUrl) {
        String host = hostOf(baseUrl);
        if (host != null) HOST_REFERERS.put(host, originOf(baseUrl));
    }

    public static void loadCover(Context context, String url, ImageView into) {
        loadCover(context, url, into, null);
    }

    public static void loadCover(Context context, String url, ImageView into, String referer) {
        if (url == null || url.isEmpty()) {
            into.setImageResource(R.drawable.ic_manga_placeholder);
            return;
        }
        Glide.with(context)
            .load(target(url, referer))
            .placeholder(R.drawable.ic_manga_placeholder)
            .error(R.drawable.ic_manga_placeholder)
            .diskCacheStrategy(DiskCacheStrategy.ALL)
            .override(360, 540)          // covers are thumbnails: never decode them at full size
            .format(com.bumptech.glide.load.DecodeFormat.PREFER_RGB_565)
            .centerCrop()
            .into(into);
    }

    public static void loadPage(Context context, String url, ImageView into) {
        Glide.with(context)
            .load(target(url, null))
            .diskCacheStrategy(DiskCacheStrategy.ALL)
            .fitCenter()
            .into(into);
    }

    /** What to hand to Glide for a page/cover location: Uri, File or a GlideUrl carrying the right headers. */
    public static Object target(String pathOrUrl, String referer) {
        if (pathOrUrl == null) return null;
        if (pathOrUrl.startsWith("content://")) return Uri.parse(pathOrUrl);
        if (pathOrUrl.startsWith("/"))          return new File(pathOrUrl);
        return buildUrl(pathOrUrl, referer);
    }

    private static GlideUrl buildUrl(String url, String referer) {
        LazyHeaders.Builder headers = new LazyHeaders.Builder().addHeader("User-Agent", UA);
        String ref = referer != null && !referer.isEmpty() ? originOf(referer) : refererFor(url);
        if (ref != null) {
            headers.addHeader("Referer", ref + "/");
            headers.addHeader("Origin", ref);
        }
        return new GlideUrl(url, headers.build());
    }

    private static String refererFor(String url) {
        if (url.contains("allanime") || url.contains("allanimecdn") || url.contains("cdnjs"))
            return "https://allmanga.to";
        String host = hostOf(url);
        if (host != null) {
            // exact host, then parent domains (cdn.toonily.com -> toonily.com)
            String h = host;
            while (h.contains(".")) {
                String ref = HOST_REFERERS.get(h);
                if (ref != null) return ref;
                h = h.substring(h.indexOf('.') + 1);
            }
        }
        return originOf(url); // same-origin Referer is accepted by most CDNs
    }

    private static String hostOf(String url) {
        try { return URI.create(url).getHost(); } catch (Exception e) { return null; }
    }

    private static String originOf(String url) {
        try {
            URI u = URI.create(url);
            if (u.getScheme() == null || u.getHost() == null) return null;
            return u.getScheme() + "://" + u.getHost() + (u.getPort() > 0 ? ":" + u.getPort() : "");
        } catch (Exception e) { return null; }
    }
}
CF_EOF_9
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/preference"
cat > "app/src/main/java/com/fountainpdl/comifountain/preference/AppPreferences.java" << 'CF_EOF_10'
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
    // Reader
    public String  getReadingMode()     { return p.getString(KEY_READING_MODE, "rtl"); }
    public boolean isGrayscale()        { return p.getBoolean(KEY_GRAYSCALE, false); }
    public boolean isInvert()           { return p.getBoolean(KEY_INVERT, false); }
    public boolean isCropBorders()      { return p.getBoolean(KEY_CROP_BORDERS, false); }
    public String  getBgColor()         { return p.getString(KEY_BG_COLOR, "#000000"); }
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
    public String  getDownloadQuality() { return p.getString(KEY_DOWNLOAD_QUALITY, "original"); }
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
}
CF_EOF_10
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/search"
cat > "app/src/main/java/com/fountainpdl/comifountain/search/GlobalSearch.java" << 'CF_EOF_11'
package com.fountainpdl.comifountain.search;

import android.os.Handler;
import android.os.Looper;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.SourceHit;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.sources.Source;
import com.fountainpdl.comifountain.util.TitleMatcher;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Streaming-style search: ask every enabled source at once and merge the answers so each WORK shows up once,
 * with the list of sources that carry it. Results arrive progressively (fast sources first).
 */
public class GlobalSearch {

    /** One work, possibly carried by several sources. */
    public static class Result {
        public String title;
        public String cover;
        public String contentType = ContentType.MANGA;
        public final List<SourceHit> hits = new ArrayList<>();
        /** Every name seen for this work (title + alternative names from all sources). */
        public final List<String> names = new ArrayList<>();
        /** Higher = better match for the query (used for ordering). */
        public double score;

        public boolean hasSource(String sourceId) {
            for (SourceHit h : hits) if (h.sourceId.equals(sourceId)) return true;
            return false;
        }
    }

    public interface Listener {
        /** Called on the main thread after each source answers. */
        void onResults(List<Result> merged, int sourcesDone, int sourcesTotal, List<String> failedSources);
        void onFinished(List<Result> merged, List<String> failedSources);
    }

    private static final int THREADS = 16;
    private final Handler main = new Handler(Looper.getMainLooper());
    private ExecutorService pool;
    private volatile int generation = 0;

    /** Query all sources. An empty query browses the latest titles ("featured"). */
    public synchronized void start(String query, List<Source> sources, int page, Listener listener) {
        cancel();
        final int gen = ++generation;
        final String q = query == null ? "" : query.trim();
        final Groups groups = new Groups();
        final List<String> failed = Collections.synchronizedList(new ArrayList<>());
        final AtomicInteger done = new AtomicInteger();
        final int total = sources.size();
        if (total == 0) {
            main.post(() -> listener.onFinished(new ArrayList<>(), failed));
            return;
        }
        pool = Executors.newFixedThreadPool(THREADS);
        for (Source s : sources) {
            pool.execute(() -> {
                List<Manga> found = null;
                try {
                    found = q.isEmpty() ? s.browse(page) : s.search(q, page);
                } catch (Exception e) {
                    failed.add(s.getName());
                }
                if (gen != generation) return; // a newer search replaced this one
                List<Result> snapshot;
                synchronized (groups) {
                    if (found != null) merge(groups, s, found, q);
                    snapshot = sorted(groups.list);
                }
                int d = done.incrementAndGet();
                main.post(() -> {
                    if (gen != generation) return;
                    listener.onResults(snapshot, d, total, new ArrayList<>(failed));
                    if (d == total) listener.onFinished(snapshot, new ArrayList<>(failed));
                });
            });
        }
    }

    public synchronized void cancel() {
        generation++;
        if (pool != null) { pool.shutdownNow(); pool = null; }
    }

    // ── merging ───────────────────────────────────────────────────────────────

    /** Groups + lookup tables, so a new answer is compared with a handful of candidates instead of every group. */
    static class Groups {
        final List<Result> list = new ArrayList<>();
        final Map<String, Result> byKey = new HashMap<>();             // type|key(name) -> group (exact name match)
        final Map<String, List<Result>> byToken = new HashMap<>();    // type|word -> groups containing that word

        Result find(String type, Collection<String> names) {
            for (String n : names) {
                Result r = byKey.get(type + "|" + TitleMatcher.key(n));
                if (r != null) return r;
            }
            Set<Result> seen = new HashSet<>();
            for (String n : names) {
                for (String tok : TitleMatcher.indexTokens(n)) {
                    List<Result> cands = byToken.get(type + "|" + tok);
                    if (cands == null) continue;
                    for (Result c : cands) {
                        if (!seen.add(c)) continue;
                        if (TitleMatcher.anyMatch(names, c.names)) return c;
                    }
                }
            }
            return null;
        }

        void index(Result r, String type, Collection<String> names) {
            for (String n : names) {
                String k = type + "|" + TitleMatcher.key(n);
                if (!byKey.containsKey(k)) byKey.put(k, r);
                for (String tok : TitleMatcher.indexTokens(n)) {
                    List<Result> l = byToken.get(type + "|" + tok);
                    if (l == null) { l = new ArrayList<>(); byToken.put(type + "|" + tok, l); }
                    if (!l.contains(r)) l.add(r);
                }
            }
        }
    }

    /** Adds one source's answers: same work (same type + any matching name, alternative names included) -> same group. */
    static void merge(Groups groups, Source source, List<Manga> found, String query) {
        String type = ContentType.normalize(source.getContentType());
        boolean heuristic = source.getId().startsWith("gen_");   // generic parsers also pick up sidebar links: keep only relevant ones
        for (Manga m : found) {
            if (m == null || m.title == null || m.title.trim().isEmpty()) continue;
            if (heuristic && !query.isEmpty() && !relevant(query, m.title)) continue;
            List<String> names = new ArrayList<>();
            names.add(m.title.trim());
            if (m.altTitleList != null) for (String a : m.altTitleList) if (a != null && !a.trim().isEmpty() && !names.contains(a.trim())) names.add(a.trim());
            Result target = groups.find(type, names);
            if (target == null) {
                target = new Result();
                target.title = m.title.trim();
                target.contentType = type;
                groups.list.add(target);
            }
            if (target.hasSource(source.getId())) continue; // a source listing the same work twice
            for (String n : names) if (!target.names.contains(n) && target.names.size() < 24) target.names.add(n);
            groups.index(target, type, names);
            if (target.cover == null && m.cover != null) target.cover = m.cover;
            SourceHit hit = SourceHit.from(m);
            if (hit.sourceId == null) hit.sourceId = source.getId();
            if (hit.sourceName == null) hit.sourceName = source.getName();
            target.hits.add(hit);
            double best = 0;
            if (!query.isEmpty()) for (String n : names) best = Math.max(best, TitleMatcher.similarity(query, n));
            target.score = Math.max(target.score, best);
        }
    }

    private static boolean relevant(String query, String title) {
        if (TitleMatcher.similarity(query, title) >= 0.3) return true;
        String t = TitleMatcher.normalize(title);
        for (String w : TitleMatcher.normalize(query).split(" ")) if (w.length() > 2 && t.contains(w)) return true;
        return false;
    }

    /** Best matches first; among equals, the work carried by more sources comes first. */
    static List<Result> sorted(List<Result> groups) {
        List<Result> copy = new ArrayList<>(groups.size());
        for (Result g : groups) {
            Result c = new Result();
            c.title = g.title; c.cover = g.cover; c.contentType = g.contentType; c.score = g.score;
            c.hits.addAll(g.hits); c.names.addAll(g.names);
            copy.add(c);
        }
        Collections.sort(copy, (a, b) -> {
            int byScore = Double.compare(b.score, a.score);
            if (Math.abs(a.score - b.score) > 0.05) return byScore;
            return Integer.compare(b.hits.size(), a.hits.size());
        });
        return copy;
    }
}
CF_EOF_11
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/search"
cat > "app/src/main/java/com/fountainpdl/comifountain/search/TitleSourceSync.java" << 'CF_EOF_12'
package com.fountainpdl.comifountain.search;

import android.content.Context;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.sources.Source;
import com.fountainpdl.comifountain.sources.SourceManager;
import com.fountainpdl.comifountain.util.TitleMatcher;
import java.util.*;
import java.util.concurrent.*;

/**
 * Keeps one title's sources and chapters up to date: refreshes every attached source's chapter list in
 * parallel (a dead source is only marked failed, it never blocks the others) and can look for more sources
 * that carry the same work.
 */
public class TitleSourceSync {

    private final Context ctx;
    private final MangaRepository repo;
    private final SourceManager sources;

    public TitleSourceSync(Context ctx, MangaRepository repo) {
        this.ctx = ctx.getApplicationContext();
        this.repo = repo;
        this.sources = SourceManager.getInstance(this.ctx);
    }

    /** Blocking. Refreshes chapters from all attached sources; returns the number of sources that answered. */
    public int refreshChapters(String mangaId) {
        List<MangaSource> attached = repo.getSourcesBlocking(mangaId);
        if (attached.isEmpty()) attached = synthesizeLegacy(mangaId);
        if (attached.isEmpty()) return 0;

        ExecutorService pool = Executors.newFixedThreadPool(Math.min(4, attached.size()));
        List<Future<Boolean>> futures = new ArrayList<>();
        for (MangaSource ms : attached) {
            futures.add(pool.submit(() -> {
                Source s = sources.getById(ms.sourceId);
                if (s == null) return false;
                try {
                    List<Chapter> list = s.getChapterList(ms.rawId);
                    if (list == null || list.isEmpty()) throw new Exception("no chapters");
                    repo.syncChapters(mangaId, ms.sourceId, list);
                    return true;
                } catch (Exception e) {
                    repo.markSourceFailed(mangaId, ms.sourceId);
                    return false;
                }
            }));
        }
        int ok = 0;
        for (Future<Boolean> f : futures) {
            try { if (f.get()) ok++; } catch (Exception ignored) { }
        }
        pool.shutdown();
        return ok;
    }

    /** Names to search with: the title first, then a few distinct alternative names (Latin-script ones first). */
    private static List<String> queryNames(Manga manga) {
        List<String> out = new ArrayList<>();
        Set<String> keys = new HashSet<>();
        out.add(manga.title); keys.add(TitleMatcher.key(manga.title));
        List<String> alts = manga.altTitleListOrEmpty();
        Collections.sort(alts, (x, y) -> Boolean.compare(isLatin(y), isLatin(x)));
        for (String a : alts) {
            if (out.size() >= 4) break;
            if (keys.add(TitleMatcher.key(a))) out.add(a);
        }
        return out;
    }

    private static boolean isLatin(String s) {
        for (int i = 0; i < s.length(); i++) { char c = s.charAt(i); if (c > 0x024F && Character.isLetter(c)) return false; }
        return true;
    }

    /** Looks for the title in ONE source (tries every name); attaches and returns true when found. Blocking. */
    public boolean findInSource(String mangaId, String sourceId) {
        Manga manga = repo.getMangaBlocking(mangaId);
        Source s = sources.getById(sourceId);
        if (manga == null || s == null) return false;
        SourceHit h = search(s, manga);
        if (h == null) return false;
        repo.attachSource(mangaId, h, repo.getSourcesBlocking(mangaId).size());
        if (!h.altTitles.isEmpty()) repo.mergeAltTitles(mangaId, h.altTitles);
        return true;
    }

    private SourceHit search(Source s, Manga manga) {
        List<String> names = queryNames(manga);
        List<String> known = new ArrayList<>(names);
        known.addAll(manga.altTitleListOrEmpty());
        for (String q : names) {
            try {
                for (Manga m : s.search(q, 1)) {
                    List<String> theirs = new ArrayList<>();
                    theirs.add(m.title);
                    if (m.altTitleList != null) theirs.addAll(m.altTitleList);
                    if (TitleMatcher.anyMatch(known, theirs)) {
                        SourceHit h = SourceHit.from(m);
                        if (h.sourceId == null) h.sourceId = s.getId();
                        if (h.sourceName == null) h.sourceName = s.getName();
                        return h;
                    }
                }
            } catch (Exception ignored) { }
        }
        return null;
    }

    /**
     * Blocking. Searches every enabled source of the same content type for this title (by its title and its
     * alternative names) and attaches the ones that carry it. Returns how many NEW sources were added.
     */
    public int findMoreSources(String mangaId) {
        Manga manga = repo.getMangaBlocking(mangaId);
        if (manga == null || manga.title == null) return 0;
        String type = ContentType.normalize(manga.contentType);
        Set<String> have = new HashSet<>();
        for (MangaSource ms : repo.getSourcesBlocking(mangaId)) have.add(ms.sourceId);

        List<Source> candidates = new ArrayList<>();
        for (Source s : sources.getSearchable())
            if (!have.contains(s.getId()) && type.equals(ContentType.normalize(s.getContentType()))) candidates.add(s);
        if (candidates.isEmpty()) return 0;

        ExecutorService pool = Executors.newFixedThreadPool(8);
        List<Future<SourceHit>> futures = new ArrayList<>();
        for (Source s : candidates) futures.add(pool.submit(() -> search(s, manga)));
        int added = 0;
        int priority = have.size();
        for (Future<SourceHit> f : futures) {
            try {
                SourceHit h = f.get();
                if (h != null) {
                    repo.attachSource(mangaId, h, priority++); added++;
                    if (!h.altTitles.isEmpty()) repo.mergeAltTitles(mangaId, h.altTitles);
                }
            } catch (Exception ignored) { }
        }
        pool.shutdown();
        return added;
    }

    /** Titles saved before unified titles existed have no manga_sources row: build it from the id. */
    private List<MangaSource> synthesizeLegacy(String mangaId) {
        int i = mangaId.indexOf(':');
        if (i <= 0 || mangaId.startsWith(Manga.UNIFIED_PREFIX)) return new ArrayList<>();
        Manga m = repo.getMangaBlocking(mangaId);
        Source s = sources.getById(mangaId.substring(0, i));
        if (m == null || s == null) return new ArrayList<>();
        SourceHit h = new SourceHit(s.getId(), s.getName(), mangaId.substring(i + 1), m.title, m.cover, m.url);
        repo.attachSource(mangaId, h, 0);
        return repo.getSourcesBlocking(mangaId);
    }
}
CF_EOF_12
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/sources"
cat > "app/src/main/java/com/fountainpdl/comifountain/sources/ComickSource.java" << 'CF_EOF_13'
package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import com.google.gson.*;
import java.util.*;

/** Comick through its public JSON API (api.comick.fun). Raw ids: comic slug; chapter raw id: chapter hid. */
public class ComickSource extends BaseHttpSource {
    private static final String API = "https://api.comick.fun";
    private static final String CDN = "https://meo.comick.pictures/";

    public ComickSource() { super("comick", "Comick", "https://comick.live", "en", false); }

    private JsonElement json(String url) throws Exception {
        return JsonParser.parseString(get(url, Collections.singletonMap("Accept", "application/json")));
    }

    private static String str(JsonObject o, String k) {
        return o.has(k) && !o.get(k).isJsonNull() ? o.get(k).getAsString() : null;
    }

    private Manga fromObject(JsonObject o) {
        String slug = str(o, "slug");
        String cover = null;
        if (o.has("md_covers") && o.get("md_covers").isJsonArray() && o.getAsJsonArray("md_covers").size() > 0)
            cover = CDN + str(o.getAsJsonArray("md_covers").get(0).getAsJsonObject(), "b2key");
        else if (str(o, "default_thumbnail") != null) cover = str(o, "default_thumbnail");
        Manga m = newManga(slug, str(o, "title") == null ? slug : str(o, "title"), cover);
        m.url = baseUrl + "/comic/" + slug;
        try {
            if (o.has("md_titles") && o.get("md_titles").isJsonArray())
                for (JsonElement t : o.getAsJsonArray("md_titles")) { String v = str(t.getAsJsonObject(), "title"); if (v != null) m.altTitleList.add(v); }
        } catch (Exception ignored) { }
        return m;
    }

    private List<Manga> parseArray(JsonElement e) {
        List<Manga> out = new ArrayList<>();
        if (e == null || !e.isJsonArray()) return out;
        for (JsonElement x : e.getAsJsonArray()) {
            JsonObject o = x.getAsJsonObject();
            if (str(o, "slug") != null) out.add(fromObject(o));
        }
        return out;
    }

    @Override public List<Manga> browse(int page) throws Exception {
        return parseArray(json(API + "/v1.0/search?sort=follow&limit=24&page=" + page + "&tachiyomi=true"));
    }

    @Override public List<Manga> search(String q, int page) throws Exception {
        return parseArray(json(API + "/v1.0/search?q=" + enc(q) + "&limit=24&page=" + page + "&tachiyomi=true"));
    }

    @Override public Manga getMangaDetails(String slug) throws Exception {
        JsonObject root = json(API + "/comic/" + slug + "/").getAsJsonObject();
        JsonObject c = root.getAsJsonObject("comic");
        Manga m = fromObject(c);
        m.description = str(c, "desc");
        int st = c.has("status") && !c.get("status").isJsonNull() ? c.get("status").getAsInt() : 0;
        m.status = st == 1 ? "ongoing" : st == 2 ? "completed" : st == 3 ? "cancelled" : st == 4 ? "on-hold" : "unknown";
        if (root.has("authors") && root.get("authors").isJsonArray() && root.getAsJsonArray("authors").size() > 0)
            m.author = str(root.getAsJsonArray("authors").get(0).getAsJsonObject(), "name");
        return m;
    }

    @Override public List<Chapter> getChapterList(String slug) throws Exception {
        String hid = str(json(API + "/comic/" + slug + "/").getAsJsonObject().getAsJsonObject("comic"), "hid");
        List<Chapter> out = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        int index = 0;
        for (int page = 1; page <= 20; page++) {
            JsonObject r = json(API + "/comic/" + hid + "/chapters?lang=en&limit=300&page=" + page).getAsJsonObject();
            JsonArray arr = r.has("chapters") ? r.getAsJsonArray("chapters") : new JsonArray();
            if (arr.size() == 0) break;
            for (JsonElement e : arr) {
                JsonObject o = e.getAsJsonObject();
                String chap = str(o, "chap");
                String key = chap == null ? str(o, "hid") : chap;
                if (!seen.add(key)) continue;           // several scan groups upload the same chapter: keep the first
                String title = "Chapter " + (chap == null ? "?" : chap) + (str(o, "title") != null ? " - " + str(o, "title") : "");
                out.add(newChapter(slug, str(o, "hid"), title, chap == null ? -1f : parseFloat(chap),
                        parseDate(str(o, "created_at") == null ? null : str(o, "created_at").substring(0, 10)), index++));
            }
            if (arr.size() < 300) break;
        }
        return out;
    }

    @Override public List<Page> getPageList(String slug, String hid) throws Exception {
        JsonObject ch = json(API + "/chapter/" + hid + "/").getAsJsonObject().getAsJsonObject("chapter");
        List<Page> pages = new ArrayList<>();
        JsonArray imgs = ch.getAsJsonArray("md_images");
        for (int i = 0; i < imgs.size(); i++) {
            Page p = new Page(i, CDN + str(imgs.get(i).getAsJsonObject(), "b2key"), null);
            p.referer = baseUrl + "/";
            pages.add(p);
        }
        return pages;
    }
}
CF_EOF_13
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/sources"
cat > "app/src/main/java/com/fountainpdl/comifountain/sources/MangaDexSource.java" << 'CF_EOF_14'
package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import java.text.SimpleDateFormat;
import java.util.*;

/** MangaDex through its official public API (no scraping, so no Cloudflare trouble). */
public class MangaDexSource extends BaseHttpSource {

    public static final String ID = "mangadex";
    private static final String API    = "https://api.mangadex.org";
    private static final String COVERS = "https://uploads.mangadex.org/covers";
    private static final int PAGE_SIZE = 20;

    public MangaDexSource() { super(ID, "MangaDex", "https://mangadex.org", "en", false); }

    /** Erotica/pornographic ratings are only requested when "Show 18+ content" is enabled. */
    private String rating() {
        boolean adult = false;
        try { adult = AppPreferences.getInstance(ComiFountainApp.getInstance()).isShow18Plus(); }
        catch (Exception ignored) { }
        return "&contentRating[]=safe&contentRating[]=suggestive"
            + (adult ? "&contentRating[]=erotica&contentRating[]=pornographic" : "");
    }

    @Override public List<Manga> browse(int page) throws Exception {
        return list(API + "/manga?limit=" + PAGE_SIZE + "&offset=" + (page - 1) * PAGE_SIZE
            + "&includes[]=cover_art&order[latestUploadedChapter]=desc&hasAvailableChapters=true"
            + "&availableTranslatedLanguage[]=en" + rating());
    }

    @Override public List<Manga> search(String query, int page) throws Exception {
        return list(API + "/manga?limit=" + PAGE_SIZE + "&offset=" + (page - 1) * PAGE_SIZE
            + "&includes[]=cover_art&title=" + enc(query) + "&order[relevance]=desc"
            + "&availableTranslatedLanguage[]=en" + rating());
    }

    private List<Manga> list(String url) throws Exception {
        JsonObject json = JsonParser.parseString(get(url)).getAsJsonObject();
        List<Manga> out = new ArrayList<>();
        JsonArray data = json.has("data") ? json.getAsJsonArray("data") : new JsonArray();
        for (JsonElement e : data) {
            JsonObject o = e.getAsJsonObject();
            String mid = o.get("id").getAsString();
            JsonObject attrs = o.getAsJsonObject("attributes");
            String file = coverFile(o);
            Manga m = newManga(mid, title(attrs), file.isEmpty() ? null : COVERS + "/" + mid + "/" + file + ".256.jpg");
            m.altTitleList = altTitles(attrs);
            m.url = baseUrl + "/title/" + mid;
            out.add(m);
        }
        return out;
    }

    @Override public Manga getMangaDetails(String mid) throws Exception {
        JsonObject o = JsonParser.parseString(
            get(API + "/manga/" + mid + "?includes[]=cover_art&includes[]=author&includes[]=artist"))
            .getAsJsonObject().getAsJsonObject("data");
        JsonObject attrs = o.getAsJsonObject("attributes");
        String file = coverFile(o);
        Manga m = newManga(mid, title(attrs), file.isEmpty() ? null : COVERS + "/" + mid + "/" + file + ".512.jpg");
        m.altTitleList = altTitles(attrs);
        m.url = baseUrl + "/title/" + mid;
        if (attrs.has("description") && attrs.get("description").isJsonObject()) {
            JsonObject d = attrs.getAsJsonObject("description");
            m.description = d.has("en") ? d.get("en").getAsString() : "";
        }
        m.status = str(attrs, "status");
        if (m.status == null) m.status = "unknown";
        else if (m.status.equals("cancelled")) m.status = "cancelled";
        List<String> genres = new ArrayList<>();
        if (attrs.has("tags") && attrs.get("tags").isJsonArray()) {
            for (JsonElement t : attrs.getAsJsonArray("tags")) {
                JsonObject n = t.getAsJsonObject().getAsJsonObject("attributes").getAsJsonObject("name");
                if (n != null && n.has("en")) genres.add(n.get("en").getAsString());
            }
        }
        m.genres = genres;
        JsonObject author = relationship(o, "author");
        if (author != null && author.has("attributes"))
            m.author = str(author.getAsJsonObject("attributes"), "name");
        return m;
    }

    @Override public List<Chapter> getChapterList(String mid) throws Exception {
        SimpleDateFormat df = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US);
        List<Chapter> out = new ArrayList<>();
        int offset = 0, limit = 500;
        while (true) {
            String url = API + "/manga/" + mid + "/feed?limit=" + limit + "&offset=" + offset
                + "&translatedLanguage[]=en&order[chapter]=asc&includeFuturePublishAt=0&includeEmptyPages=0"
                + "&contentRating[]=safe&contentRating[]=suggestive&contentRating[]=erotica&contentRating[]=pornographic";
            JsonObject json = JsonParser.parseString(get(url)).getAsJsonObject();
            JsonArray data = json.has("data") ? json.getAsJsonArray("data") : new JsonArray();
            for (JsonElement e : data) {
                JsonObject o = e.getAsJsonObject();
                JsonObject attrs = o.getAsJsonObject("attributes");
                if (attrs.has("externalUrl") && !attrs.get("externalUrl").isJsonNull()) continue; // hosted elsewhere
                String ch = str(attrs, "chapter"), t = str(attrs, "title");
                String name = ch != null ? "Chapter " + ch : (t != null ? t : "Oneshot");
                if (ch != null && t != null) name += " - " + t;
                long date = 0;
                try { String p = str(attrs, "publishAt"); if (p != null) date = df.parse(p).getTime(); }
                catch (Exception ignored) { }
                float num = ch != null ? parseFloat(ch) : 0f;
                out.add(newChapter(mid, o.get("id").getAsString(), name, num < 0 ? 0 : num, date, out.size()));
            }
            int total = json.has("total") ? json.get("total").getAsInt() : 0;
            offset += limit;
            if (offset >= total || data.size() == 0) break;
        }
        return out;
    }

    @Override public List<Page> getPageList(String mangaRaw, String chapterRaw) throws Exception {
        JsonObject json = JsonParser.parseString(get(API + "/at-home/server/" + chapterRaw)).getAsJsonObject();
        String base = json.get("baseUrl").getAsString();
        JsonObject ch = json.getAsJsonObject("chapter");
        String hash = ch.get("hash").getAsString();
        JsonArray files = ch.getAsJsonArray("data");
        List<Page> pages = new ArrayList<>();
        for (int i = 0; i < files.size(); i++)
            pages.add(new Page(i, base + "/data/" + hash + "/" + files.get(i).getAsString()));
        return pages;
    }

    // ── helpers ───────────────────────────────────────────────────────────────

    private static String str(JsonObject o, String key) {
        return o.has(key) && !o.get(key).isJsonNull() ? o.get(key).getAsString() : null;
    }

    /** Every other name MangaDex knows (all languages, incl. the primary title in other languages). */
    private static List<String> altTitles(JsonObject attrs) {
        List<String> out = new ArrayList<>();
        try {
            if (attrs.has("title") && attrs.get("title").isJsonObject())
                for (Map.Entry<String, JsonElement> e : attrs.getAsJsonObject("title").entrySet())
                    if (e.getValue().isJsonPrimitive()) out.add(e.getValue().getAsString());
            if (attrs.has("altTitles") && attrs.get("altTitles").isJsonArray())
                for (JsonElement a : attrs.getAsJsonArray("altTitles"))
                    for (Map.Entry<String, JsonElement> e : a.getAsJsonObject().entrySet())
                        if (e.getValue().isJsonPrimitive()) out.add(e.getValue().getAsString());
        } catch (Exception ignored) { }
        return out;
    }

    private static String title(JsonObject attrs) {
        JsonObject t = attrs.has("title") && attrs.get("title").isJsonObject() ? attrs.getAsJsonObject("title") : null;
        if (t != null) {
            if (t.has("en")) return t.get("en").getAsString();
            for (Map.Entry<String, JsonElement> e : t.entrySet())
                if (e.getValue().isJsonPrimitive() && !e.getValue().getAsString().isEmpty()) return e.getValue().getAsString();
        }
        if (attrs.has("altTitles") && attrs.get("altTitles").isJsonArray())
            for (JsonElement e : attrs.getAsJsonArray("altTitles"))
                if (e.getAsJsonObject().has("en")) return e.getAsJsonObject().get("en").getAsString();
        return "Untitled";
    }

    private static JsonObject relationship(JsonObject o, String type) {
        if (!o.has("relationships")) return null;
        for (JsonElement e : o.getAsJsonArray("relationships")) {
            JsonObject r = e.getAsJsonObject();
            if (type.equals(str(r, "type"))) return r;
        }
        return null;
    }

    private static String coverFile(JsonObject o) {
        JsonObject r = relationship(o, "cover_art");
        if (r == null || !r.has("attributes")) return "";
        String f = str(r.getAsJsonObject("attributes"), "fileName");
        return f == null ? "" : f;
    }
}
CF_EOF_14
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/detail"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/detail/ChapterListAdapter.java" << 'CF_EOF_15'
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
    public interface Listener { void onRead(Chapter c); void onDownload(Chapter c); default void onPickSource(Chapter c) {} }

    private java.util.Map<String, Integer> sourceCounts = new java.util.HashMap<>();
    public void setSourceCounts(java.util.Map<String, Integer> m) { sourceCounts = m; notifyDataSetChanged(); }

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
        if (!payloads.isEmpty()) { bindDownload(h, getItem(pos)); return; }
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
        h.date.setText(c.date > 0 ? FMT.format(new Date(c.date)) : "");
        h.bookmark.setVisibility(c.bookmarked ? View.VISIBLE : View.GONE);
        h.downloaded.setVisibility(View.GONE);
        Integer n = sourceCounts.get(c.id);
        // always offer the per-episode source picker (like choosing a server)
        h.sources.setVisibility(View.VISIBLE);
        h.sources.setText((n == null ? 1 : n) + ((n == null || n == 1) ? " source ▾" : " sources ▾"));
        h.sources.setOnClickListener(v -> listener.onPickSource(c));
        h.itemView.setOnClickListener(v -> listener.onRead(c));
        h.itemView.setOnLongClickListener(v -> { listener.onPickSource(c); return true; });
        h.downloadBtn.setOnClickListener(v -> listener.onDownload(c));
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
            return a.isRead == b.isRead && a.bookmarked == b.bookmarked && a.isDownloaded() == b.isDownloaded(); }
    };
}
CF_EOF_15
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/detail"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailFragment.java" << 'CF_EOF_16'
package com.fountainpdl.comifountain.ui.detail;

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
            @Override public void onRead(Chapter c)       { openReader(c, vm.sourceFilter.getValue()); }
            @Override public void onDownload(Chapter c)   { download(c); }
            @Override public void onPickSource(Chapter c) { pickSourceForChapter(c); }
        });
        binding.chapterRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.chapterRecycler.setAdapter(adapter);
        binding.downloadMenuBtn.setOnClickListener(v -> showDownloadMenu());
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
            binding.libraryBtn.setText(m.inLibrary ? "✓ In Library" : "Add to Library");
        });

        vm.chapters.observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            currentChapters = list;
            adapter.submitList(new ArrayList<>(list));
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

    /** limit > 0: next N unread; -2: all unread; -1: everything. */
    private void downloadBatch(int limit) {
        if (ContentType.NOVEL.equals(contentType)) { ToastManager.show(requireContext(), "Novel downloads aren't supported yet"); return; }
        java.util.List<Chapter> list = new java.util.ArrayList<>(adapter.getCurrentList());
        java.util.Collections.reverse(list); // oldest first
        java.util.List<Chapter> pick = new java.util.ArrayList<>();
        for (Chapter c : list) {
            if (c.isDownloaded()) continue;
            if (limit != -1 && c.isRead) continue;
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

    private void showDownloadMenu() {
        String[] o = {"Next 5 unread", "Next 10 unread", "All unread", "All chapters", "Open Downloads"};
        new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
            .setTitle("Download").setItems(o, (d, w) -> {
                if (w == 0) downloadBatch(5); else if (w == 1) downloadBatch(10);
                else if (w == 2) downloadBatch(-2); else if (w == 3) downloadBatch(-1);
                else ((com.fountainpdl.comifountain.MainActivity) requireActivity()).pushFragment(
                    new com.fountainpdl.comifountain.ui.downloads.DownloadsFragment(), "downloads");
            }).show();
    }

    private void continueReading() {
        Chapter target = null;
        // list is newest-first; the first unread from the oldest end is the "continue" chapter
        for (int i = currentChapters.size() - 1; i >= 0; i--) {
            if (!currentChapters.get(i).isRead) { target = currentChapters.get(i); break; }
        }
        if (target == null && !currentChapters.isEmpty()) target = currentChapters.get(0);
        if (target != null) openReader(target, vm.sourceFilter.getValue());
    }

    private void updateContinueLabel() {
        boolean any = false, all = !currentChapters.isEmpty();
        for (Chapter c : currentChapters) { if (c.isRead) any = true; else all = false; }
        binding.continueBtn.setVisibility(currentChapters.isEmpty() ? View.GONE : View.VISIBLE);
        binding.continueBtn.setText(all ? "Read again" : any ? "Continue reading" : "Start reading");
    }

    private void openReader(Chapter chapter, @Nullable String forcedSource) {
        if (!(getActivity() instanceof MainActivity)) return;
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
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/detail"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailViewModel.java" << 'CF_EOF_17'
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
CF_EOF_17
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/downloads"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/downloads/DownloadsFragment.java" << 'CF_EOF_18'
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
        ComiFountainApp.getInstance().getRepository().observeDownloaded().observe(getViewLifecycleOwner(), list -> {
            done.clear();
            if (list != null) done.addAll(list);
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
                    h.action.setImageResource(R.drawable.ic_updates);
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
CF_EOF_18
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/library"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/library/LibraryFragment.java" << 'CF_EOF_19'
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
        boolean adult = prefs.isShow18Plus();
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
                "Mark all unread", "Move to category"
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
                    .show(requireContext(), "No categories yet. Create one in Settings.");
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

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_19
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/library"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/library/MangaGridAdapter.java" << 'CF_EOF_20'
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
        fullList    = list != null ? list : new ArrayList<>();
        displayList = new ArrayList<>(fullList);
        notifyDataSetChanged();
    }

    public void submitList(List<Manga> list) { setFullList(list); }

    public void filter(String query) {
        if (query == null || query.isEmpty()) {
            displayList = new ArrayList<>(fullList);
        } else {
            String q = query.toLowerCase();
            displayList = new ArrayList<>();
            for (Manga m : fullList)
                if (m.title != null && m.title.toLowerCase().contains(q)) displayList.add(m);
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
CF_EOF_20
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/CropBordersTransformation.java" << 'CF_EOF_21'
package com.fountainpdl.comifountain.ui.reader;

import android.graphics.Bitmap;
import androidx.annotation.NonNull;
import com.bumptech.glide.load.engine.bitmap_recycle.BitmapPool;
import com.bumptech.glide.load.resource.bitmap.BitmapTransformation;
import java.nio.charset.Charset;
import java.security.MessageDigest;

/** Trims near-uniform margins (white or black) around a page; never removes more than 22% per side. */
public class CropBordersTransformation extends BitmapTransformation {
    private static final String ID = "com.fountainpdl.comifountain.CropBorders.v1";
    private static final int TOLERANCE = 28, STEP = 3;

    @Override
    protected Bitmap transform(@NonNull BitmapPool pool, @NonNull Bitmap src, int outW, int outH) {
        int w = src.getWidth(), h = src.getHeight();
        if (w < 60 || h < 60) return src;
        int bg = src.getPixel(2, 2);
        int maxX = (int) (w * 0.22f), maxY = (int) (h * 0.22f);

        int top = 0;
        while (top < maxY && rowIsBlank(src, top, bg)) top++;
        int bottom = 0;
        while (bottom < maxY && rowIsBlank(src, h - 1 - bottom, bg)) bottom++;
        int left = 0;
        while (left < maxX && colIsBlank(src, left, bg)) left++;
        int right = 0;
        while (right < maxX && colIsBlank(src, w - 1 - right, bg)) right++;

        if (top + bottom + left + right < 6) return src;
        int nw = w - left - right, nh = h - top - bottom;
        if (nw < 40 || nh < 40) return src;
        return Bitmap.createBitmap(src, left, top, nw, nh);
    }

    private static boolean rowIsBlank(Bitmap b, int y, int bg) {
        for (int x = 0; x < b.getWidth(); x += STEP) if (differs(b.getPixel(x, y), bg)) return false;
        return true;
    }

    private static boolean colIsBlank(Bitmap b, int x, int bg) {
        for (int y = 0; y < b.getHeight(); y += STEP) if (differs(b.getPixel(x, y), bg)) return false;
        return true;
    }

    private static boolean differs(int a, int b) {
        return Math.abs(((a >> 16) & 255) - ((b >> 16) & 255)) > TOLERANCE
            || Math.abs(((a >> 8) & 255) - ((b >> 8) & 255)) > TOLERANCE
            || Math.abs((a & 255) - (b & 255)) > TOLERANCE;
    }

    @Override public boolean equals(Object o) { return o instanceof CropBordersTransformation; }
    @Override public int hashCode() { return ID.hashCode(); }
    @Override public void updateDiskCacheKey(@NonNull MessageDigest md) { md.update(ID.getBytes(Charset.forName("UTF-8"))); }
}
CF_EOF_21
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/PageAdapter.java" << 'CF_EOF_22'
package com.fountainpdl.comifountain.ui.reader;

import android.view.*;
import android.widget.ProgressBar;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.recyclerview.widget.RecyclerView;
import com.bumptech.glide.Glide;
import com.bumptech.glide.load.DataSource;
import com.bumptech.glide.load.engine.DiskCacheStrategy;
import com.bumptech.glide.load.engine.GlideException;
import com.bumptech.glide.request.RequestListener;
import com.bumptech.glide.request.target.Target;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.*;

/** One zoomable page per ViewPager2 item (left-to-right, right-to-left and vertical paged modes). */
public class PageAdapter extends RecyclerView.Adapter<PageAdapter.VH> {

    public interface TapListener { void onTap(float xFraction, float yFraction); }

    private List<Page> pages = new ArrayList<>();
    private boolean grayscale, invert, crop;
    private TapListener tapListener;

    public void setCrop(boolean c) { crop = c; }
    public void setPages(List<Page> p)   { pages = p != null ? p : new ArrayList<>(); notifyDataSetChanged(); }
    public void setFilters(boolean gray, boolean inv) { grayscale = gray; invert = inv; notifyDataSetChanged(); }
    public void setTapListener(TapListener l) { tapListener = l; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_reader_page, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Page page = pages.get(pos);
        h.progress.setVisibility(View.VISIBLE);
        h.error.setVisibility(View.GONE);
        h.image.setScale(1f, false);
        ReaderFilters.apply(h.image, grayscale, invert);

        // PhotoView swallows touches, so taps have to come from it (a parent touch listener never sees them)
        h.image.setOnViewTapListener((v, x, y) -> {
            if (tapListener != null && v.getWidth() > 0 && v.getHeight() > 0)
                tapListener.onTap(x / v.getWidth(), y / v.getHeight());
        });
        h.error.setOnClickListener(v -> onBindViewHolder(h, h.getBindingAdapterPosition() >= 0 ? h.getBindingAdapterPosition() : pos));

        com.bumptech.glide.RequestBuilder<android.graphics.drawable.Drawable> rb = Glide.with(h.image.getContext())
            .load(GlideManager.target(page.getLoadPath(), page.referer))
            .diskCacheStrategy(DiskCacheStrategy.ALL);
        if (crop) rb = rb.transform(new CropBordersTransformation());
        rb.listener(new RequestListener<android.graphics.drawable.Drawable>() {
                @Override public boolean onLoadFailed(@Nullable GlideException e, Object m,
                        Target<android.graphics.drawable.Drawable> t, boolean f) {
                    h.progress.setVisibility(View.GONE); h.error.setVisibility(View.VISIBLE); return false; }
                @Override public boolean onResourceReady(android.graphics.drawable.Drawable r, Object m,
                        Target<android.graphics.drawable.Drawable> t, DataSource d, boolean f) {
                    h.progress.setVisibility(View.GONE); return false; }
            }).into(h.image);
    }

    @Override public void onViewRecycled(@NonNull VH h) {
        Glide.with(h.image.getContext()).clear(h.image);
    }

    @Override public int getItemCount() { return pages.size(); }

    static class VH extends RecyclerView.ViewHolder {
        final com.github.chrisbanes.photoview.PhotoView image;
        final ProgressBar progress; final View error;
        VH(View v) { super(v);
            image    = v.findViewById(R.id.page_image);
            progress = v.findViewById(R.id.page_progress);
            error    = v.findViewById(R.id.page_error); }
    }
}
CF_EOF_22
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderFragment.java" << 'CF_EOF_23'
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
        animate = prefs.isPageAnim();
        try { binding.getRoot().setBackgroundColor(android.graphics.Color.parseColor(prefs.getBgColor())); }
        catch (Exception ignored) { }

        if (prefs.isKeepScreen())
            requireActivity().getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (prefs.isFullscreen() && getActivity() instanceof MainActivity) ((MainActivity) getActivity()).hideSystemBars();

        String mode = prefs.getReadingMode();
        webtoon  = "webtoon".equals(mode) || "vertical-gaps".equals(mode);
        rtl      = "rtl".equals(mode);
        vertical = "vertical".equals(mode);

        if (webtoon) setupWebtoon(prefs, "vertical-gaps".equals(mode) ? 8 : 0);
        else         setupPager(prefs);

        setupControls();
        observeViewModel();

        // a freshly opened chapter always starts at the top; resume point is applied once pages arrive
        vm.load(mangaId, chapterId, forcedSource);
        showBars(); // show controls briefly so the user can always find Back / Source / Settings
    }

    // ── Paged modes ───────────────────────────────────────────────────────────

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
        binding.readerPager.registerOnPageChangeCallback(new ViewPager2.OnPageChangeCallback() {
            @Override public void onPageSelected(int position) {
                if (pages.isEmpty()) return;
                onLogicalPageChanged(toLogical(position));
            }
            @Override public void onPageScrollStateChanged(int state) {
                if (state == ViewPager2.SCROLL_STATE_DRAGGING && barsVisible) hideBars();
            }
        });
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

        binding.webtoonRecycler.addOnScrollListener(new RecyclerView.OnScrollListener() {
            @Override public void onScrolled(@NonNull RecyclerView rv, int dx, int dy) {
                if (pages.isEmpty()) return;
                int pos = webtoonLayout.findFirstVisibleItemPosition();
                int last = webtoonLayout.findLastVisibleItemPosition();
                if (last == pages.size() - 1) pos = last; // bottom of the strip counts as the last page
                if (pos >= 0) onLogicalPageChanged(pos);
                if (Math.abs(dy) > 8 && barsVisible) hideBars();
            }
        });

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

    private void setupControls() {
        binding.readerBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.readerChapterPill.setOnClickListener(v -> openChapterSheet());
        binding.readerSourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.readerSettingsBtn.setOnClickListener(v -> {
            ReaderSettingsSheet sheet = ReaderSettingsSheet.newInstance();
            // mode and filters are applied at setup time, so rebuild this screen when something changes
            sheet.setCb(() -> {
                if (!isAdded()) return;
                getParentFragmentManager().beginTransaction().detach(this).attach(this).commit();
            });
            sheet.show(getChildFragmentManager(), "reader_settings");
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
        vm.pages.observe(getViewLifecycleOwner(), list -> {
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
            int start = Math.max(0, Math.min(total - 1, pendingPage));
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
        });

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
        if (binding != null) binding.pageIndicator.setText(current + " / " + total);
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
    }

    @Override public void onResume() {
        super.onResume();
        if (prefs != null && prefs.isFullscreen() && getActivity() instanceof MainActivity)
            ((MainActivity) getActivity()).hideSystemBars();
    }

    @Override public void onDestroyView() { handler.removeCallbacks(autoHide); super.onDestroyView(); binding = null; }
}
CF_EOF_23
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderSettingsSheet.java" << 'CF_EOF_24'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;

/** In-reader settings. Every change is saved at once and the reader rebuilds itself via the callback. */
public class ReaderSettingsSheet extends BottomSheetDialogFragment {
    public interface Cb { void onChange(); }
    private Cb cb;
    public static ReaderSettingsSheet newInstance() { return new ReaderSettingsSheet(); }
    public void setCb(Cb c) { this.cb = c; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        android.content.Context c = requireContext();
        AppPreferences p = AppPreferences.getInstance(c);
        ScrollView sv = new ScrollView(c);
        LinearLayout root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = Math.round(16 * c.getResources().getDisplayMetrics().density);
        root.setPadding(pad, pad / 2, pad, pad);
        sv.addView(root);

        TextView title = new TextView(c);
        title.setText("Reader settings"); title.setTextSize(18);
        title.setTypeface(title.getTypeface(), android.graphics.Typeface.BOLD);
        root.addView(title);

        Runnable fire = () -> { if (cb != null) cb.onChange(); };

        LinearLayout mode = SettingsKit.section(c, root, "Reading mode");
        SettingsKit.choice(c, mode, "Mode",
            new String[]{"Right to left", "Left to right", "Vertical pages", "Webtoon (continuous)", "Webtoon with gaps"},
            new String[]{"rtl", "ltr", "vertical", "webtoon", "vertical-gaps"},
            p::getReadingMode, p::setReadingMode, fire);

        LinearLayout disp = SettingsKit.section(c, root, "Display");
        SettingsKit.toggle(c, disp, "Crop borders", null, p.isCropBorders(), v -> { p.setCropBorders(v); fire.run(); });
        SettingsKit.toggle(c, disp, "Page animations", null, p.isPageAnim(), v -> { p.setPageAnim(v); fire.run(); });
        SettingsKit.toggle(c, disp, "Volume keys", "Up = previous, down = next page", p.isVolumeKeys(), p::setVolumeKeys);

        LinearLayout col = SettingsKit.section(c, root, "Color filter");
        SettingsKit.toggle(c, col, "Grayscale", null, p.isGrayscale(), v -> { p.setGrayscale(v); fire.run(); });
        SettingsKit.toggle(c, col, "Invert colors", null, p.isInvert(), v -> { p.setInvert(v); fire.run(); });
        return sv;
    }
}
CF_EOF_24
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderViewModel.java" << 'CF_EOF_25'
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
        if (chapterId != null) repo.updateLastPageRead(chapterId, index);
    }

    public int getTotalPages() {
        List<Page> p = pages.getValue();
        return p != null ? p.size() : 0;
    }

    @Override protected void onCleared() { exec.shutdownNow(); }
}
CF_EOF_25
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/WebtoonAdapter.java" << 'CF_EOF_26'
package com.fountainpdl.comifountain.ui.reader;

import android.graphics.*;
import android.view.*;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.recyclerview.widget.*;
import com.bumptech.glide.Glide;
import com.bumptech.glide.load.DataSource;
import com.bumptech.glide.load.engine.*;
import com.bumptech.glide.load.model.GlideUrl;
import com.bumptech.glide.load.model.LazyHeaders;
import com.bumptech.glide.request.RequestListener;
import com.bumptech.glide.request.target.Target;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Page;
import java.util.*;

/**
 * Adapter for webtoon mode — long vertical strip, no gaps by default.
 */
public class WebtoonAdapter extends RecyclerView.Adapter<WebtoonAdapter.VH> {

    private List<Page> pages = new ArrayList<>();
    private boolean grayscale = false, invert = false, crop = false;
    private int gapDp = 0;

    public void setCrop(boolean c) { crop = c; }
    public void setPages(List<Page> p)   { this.pages = p != null ? p : new ArrayList<>(); notifyDataSetChanged(); }
    public void setFilters(boolean gray, boolean inv) { grayscale = gray; invert = inv; notifyDataSetChanged(); }
    public void setGapDp(int dp)         { this.gapDp = dp; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        View v = LayoutInflater.from(p.getContext())
            .inflate(R.layout.item_webtoon_page, p, false);
        return new VH(v);
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Page page = pages.get(pos);
        h.progress.setVisibility(View.VISIBLE);
        h.error.setVisibility(View.GONE);

        // Margin gap between pages
        RecyclerView.LayoutParams lp = (RecyclerView.LayoutParams) h.itemView.getLayoutParams();
        lp.bottomMargin = (int)(gapDp * h.itemView.getContext().getResources().getDisplayMetrics().density);
        h.itemView.setLayoutParams(lp);

        ReaderFilters.apply(h.image, grayscale, invert);

        String url = page.getLoadPath();
        if (url == null) { h.progress.setVisibility(View.GONE); return; }

        Object loadTarget = com.fountainpdl.comifountain.network.GlideManager.target(url, page.referer);

        com.bumptech.glide.RequestBuilder<android.graphics.drawable.Drawable> rb = Glide.with(h.image.getContext())
            .load(loadTarget)
            .diskCacheStrategy(DiskCacheStrategy.ALL);
        if (crop) rb = rb.transform(new CropBordersTransformation());
        rb.listener(new RequestListener<android.graphics.drawable.Drawable>() {
                @Override public boolean onLoadFailed(@Nullable GlideException e,
                    Object m, Target<android.graphics.drawable.Drawable> t, boolean f) {
                    h.progress.setVisibility(View.GONE);
                    h.error.setVisibility(View.VISIBLE);
                    return false;
                }
                @Override public boolean onResourceReady(android.graphics.drawable.Drawable r,
                    Object m, Target<android.graphics.drawable.Drawable> t,
                    DataSource d, boolean f) {
                    h.progress.setVisibility(View.GONE);
                    return false;
                }
            })
            .into(h.image);
    }

    @Override public int getItemCount() { return pages.size(); }

    static class VH extends RecyclerView.ViewHolder {
        ImageView image, error; ProgressBar progress;
        VH(View v) { super(v);
            image    = v.findViewById(R.id.webtoon_image);
            progress = v.findViewById(R.id.webtoon_progress);
            error    = v.findViewById(R.id.webtoon_error); }
    }
}
CF_EOF_26
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/search"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/search/SearchViewModel.java" << 'CF_EOF_27'
package com.fountainpdl.comifountain.ui.search;

import android.app.Application;
import androidx.annotation.NonNull;
import androidx.lifecycle.*;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.search.GlobalSearch;
import com.fountainpdl.comifountain.sources.*;
import java.util.*;

/** Activity-scoped: one global search across every enabled source; each work appears once. */
public class SearchViewModel extends AndroidViewModel {

    public final MutableLiveData<List<GlobalSearch.Result>> results = new MutableLiveData<>(new ArrayList<>());
    public final MutableLiveData<String> status = new MutableLiveData<>("");
    public final MutableLiveData<Boolean> loading = new MutableLiveData<>(false);
    /** "" = all, otherwise a ContentType constant. */
    public final MutableLiveData<String> typeFilter = new MutableLiveData<>("");
    public final MutableLiveData<String> openedTitle = new MutableLiveData<>();

    private final GlobalSearch search = new GlobalSearch();
    private String currentQuery = "";
    private List<GlobalSearch.Result> all = new ArrayList<>();
    private long lastPublish = 0;

    public SearchViewModel(@NonNull Application app) { super(app); }

    public String getCurrentQuery() { return currentQuery; }

    public void search(String q) {
        currentQuery = q == null ? "" : q.trim();
        SourceManager mgr = SourceManager.getInstance(getApplication());
        List<Source> sources = mgr.getSearchable();
        if (currentQuery.isEmpty() && sources.size() > 6) sources = sources.subList(0, 6); // featured feed: keep it light
        all = new ArrayList<>();
        results.setValue(new ArrayList<>());
        loading.setValue(true);
        search.start(currentQuery, sources, 1, new GlobalSearch.Listener() {
            @Override public void onResults(List<GlobalSearch.Result> merged, int done, int total, List<String> failed) {
                all = merged;
                long now = android.os.SystemClock.uptimeMillis();
                if (now - lastPublish > 300) { lastPublish = now; publish(); }
                status.setValue("Searched " + done + "/" + total + " sources"
                        + (failed.isEmpty() ? "" : " · " + failed.size() + " unavailable"));
            }
            @Override public void onFinished(List<GlobalSearch.Result> merged, List<String> failed) {
                all = merged;
                publish();
                loading.setValue(false);
                status.setValue(merged.size() + " titles"
                        + (failed.isEmpty() ? "" : " · unavailable: " + join(failed)));
            }
        });
    }

    public void setTypeFilter(String type) { typeFilter.setValue(type == null ? "" : type); publish(); }

    private void publish() {
        String t = typeFilter.getValue();
        if (t == null || t.isEmpty()) { results.setValue(new ArrayList<>(all)); return; }
        List<GlobalSearch.Result> out = new ArrayList<>();
        for (GlobalSearch.Result r : all) if (t.equals(r.contentType)) out.add(r);
        results.setValue(out);
    }

    /** Creates (or finds) the unified title for a result off the main thread; posts its id to {@link #openedTitle}. */
    public void open(GlobalSearch.Result r) {
        ComiFountainApp.getInstance().getRepository().run(() -> {
            String id = ComiFountainApp.getInstance().getRepository()
                    .ensureUnified(r.title, r.contentType, r.cover, r.hits);
            openedTitle.postValue(id);
        });
    }

    private static String join(List<String> l) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < l.size() && i < 3; i++) { if (i > 0) sb.append(", "); sb.append(l.get(i)); }
        if (l.size() > 3) sb.append(" +").append(l.size() - 3);
        return sb.toString();
    }

    @Override protected void onCleared() { search.cancel(); }
}
CF_EOF_27
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/BaseSettingsSubFragment.java" << 'CF_EOF_28'
package com.fountainpdl.comifountain.ui.settings;

import android.os.Bundle;
import android.view.*;
import android.widget.LinearLayout;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.databinding.FragmentSettingsSubBinding;

/** A settings sub-page: back bar + a column that subclasses fill with SettingsKit cards. */
public abstract class BaseSettingsSubFragment extends Fragment {
    protected FragmentSettingsSubBinding binding;
    protected abstract String getTitle();
    protected abstract void buildContent(LinearLayout c);

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSettingsSubBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        binding.subTitle.setText(getTitle());
        binding.subBack.setOnClickListener(x -> requireActivity().onBackPressed());
        buildContent(binding.subContent);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_28
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsAboutFragment.java" << 'CF_EOF_29'
package com.fountainpdl.comifountain.ui.settings;

import android.view.Gravity;
import android.widget.*;
import com.fountainpdl.comifountain.R;

public class SettingsAboutFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "About"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        ImageView logo = new ImageView(ctx);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setAdjustViewBounds(true);
        int h = Math.round(180 * ctx.getResources().getDisplayMetrics().density);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, h);
        lp.gravity = Gravity.CENTER;
        c.addView(logo, lp);
        LinearLayout card = SettingsKit.section(ctx, c, "ComiFountain");
        SettingsKit.action(ctx, card, "Version", "1.0.0", null);
        SettingsKit.action(ctx, card, "Developer", "FountainPDL Ministry", null);
        SettingsKit.action(ctx, card, "Sources", "Full list in docs/SOURCES.md on GitHub", null);
    }
}
CF_EOF_29
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsAppearanceFragment.java" << 'CF_EOF_30'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.EditText;
import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ToastManager;

public class SettingsAppearanceFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Appearance"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout theme = SettingsKit.section(ctx, c, "Theme");
        SettingsKit.choice(ctx, theme, "App theme", new String[]{"Dark", "AMOLED", "Light"},
            new String[]{"dark", "amoled", "light"}, p::getTheme, p::setTheme,
            () -> { if (getActivity() != null) getActivity().recreate(); });
        SettingsKit.choice(ctx, theme, "Accent style", new String[]{"Solid", "Dual-shift", "Material You"},
            new String[]{"solid", "dual-shift", "material-you"}, p::getSubTheme, p::setSubTheme,
            () -> { if (getActivity() != null) getActivity().recreate(); });

        LinearLayout colors = SettingsKit.section(ctx, c, "Colors");
        SettingsKit.action(ctx, colors, "Primary color", p.getPrimaryColor(), v -> colorPick(p, true));
        SettingsKit.action(ctx, colors, "Secondary color", p.getSecondaryColor(), v -> colorPick(p, false));
    }

    private void colorPick(AppPreferences p, boolean primary) {
        EditText et = new EditText(requireContext());
        et.setText(primary ? p.getPrimaryColor() : p.getSecondaryColor());
        new androidx.appcompat.app.AlertDialog.Builder(requireContext())
            .setTitle(primary ? "Primary color (#RRGGBB)" : "Secondary color (#RRGGBB)").setView(et)
            .setPositiveButton("Apply", (d, w) -> {
                String v = et.getText().toString().trim();
                try {
                    android.graphics.Color.parseColor(v);
                    if (primary) p.setPrimaryColor(v); else p.setSecondaryColor(v);
                    if (getActivity() != null) getActivity().recreate();
                } catch (Exception e) { ToastManager.show(requireContext(), "Invalid color"); }
            }).setNegativeButton("Cancel", null).show();
    }
}
CF_EOF_30
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsDataFragment.java" << 'CF_EOF_31'
package com.fountainpdl.comifountain.ui.settings;
import android.net.Uri;
import android.widget.*;
import androidx.activity.result.*;
import androidx.activity.result.contract.ActivityResultContracts;
import com.fountainpdl.comifountain.backup.BackupManager;
import com.fountainpdl.comifountain.ui.common.ToastManager;

public class SettingsDataFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Data and Storage"; }

    private final ActivityResultLauncher<String> bkpPicker =
        registerForActivityResult(new ActivityResultContracts.CreateDocument("application/json"), uri -> {
            if (uri == null) return;
            new BackupManager(requireContext()).createBackup(uri, new BackupManager.BackupCallback() {
                @Override public void onSuccess(String m) { ToastManager.show(requireContext(),"✅ "+m); }
                @Override public void onError(String e)   { ToastManager.showLong(requireContext(),"❌ "+e); }
            });
        });

    private final ActivityResultLauncher<String[]> rstPicker =
        registerForActivityResult(new ActivityResultContracts.OpenDocument(), uri -> {
            if (uri == null) return;
            new BackupManager(requireContext()).restoreBackup(uri, new BackupManager.BackupCallback() {
                @Override public void onSuccess(String m) { ToastManager.show(requireContext(),"✅ "+m); }
                @Override public void onError(String e)   { ToastManager.showLong(requireContext(),"❌ "+e); }
            });
        });

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        LinearLayout backup = SettingsKit.section(ctx, c, "Backup");
        SettingsKit.action(ctx, backup, "Create backup", "Library, chapters, sources and categories to a JSON file",
            v -> bkpPicker.launch(BackupManager.suggestFileName()));
        SettingsKit.action(ctx, backup, "Restore backup", "Merges into what you already have",
            v -> rstPicker.launch(new String[]{"application/json", "*/*"}));
        LinearLayout hist = SettingsKit.section(ctx, c, "History");
        SettingsKit.action(ctx, hist, "Clear history", "Remove all reading history", v ->
            new androidx.appcompat.app.AlertDialog.Builder(ctx)
                .setTitle("Clear history?")
                .setPositiveButton("Clear", (d, w) -> {
                    ((com.fountainpdl.comifountain.ComiFountainApp) requireActivity().getApplication())
                        .getRepository().clearHistory();
                    ToastManager.show(ctx, "History cleared");
                }).setNegativeButton("Cancel", null).show());
        LinearLayout cache = SettingsKit.section(ctx, c, "Cache");
        SettingsKit.action(ctx, cache, "Clear image cache", "Frees space used by cached covers and pages", v ->
            new Thread(() -> {
                com.bumptech.glide.Glide.get(ctx).clearDiskCache();
                if (getActivity() != null) getActivity().runOnUiThread(() -> {
                    com.bumptech.glide.Glide.get(ctx).clearMemory();
                    ToastManager.show(ctx, "Image cache cleared");
                });
            }).start());
    }
}
CF_EOF_31
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsDownloadsFragment.java" << 'CF_EOF_32'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsDownloadsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Download settings"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);
        LinearLayout q = SettingsKit.section(ctx, c, "Quality");
        SettingsKit.choice(ctx, q, "Image quality",
            new String[]{"Original", "High (90%)", "Medium (75%)", "Low (50%)"},
            new String[]{"original", "high", "medium", "low"},
            p::getDownloadQuality, p::setDownloadQuality, null);
        LinearLayout b = SettingsKit.section(ctx, c, "Behaviour");
        SettingsKit.toggle(ctx, b, "Wi-Fi only", "Only download on unmetered connections", p.isWifiOnly(), p::setWifiOnly);
    }
}
CF_EOF_32
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsFragment.java" << 'CF_EOF_33'
package com.fountainpdl.comifountain.ui.settings;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.databinding.FragmentSettingsBinding;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;

public class SettingsFragment extends Fragment {
    private FragmentSettingsBinding binding;

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSettingsBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        LinearLayout root = binding.settingsRoot;
        android.content.Context c = requireContext();

        LinearLayout header = new LinearLayout(c);
        header.setOrientation(LinearLayout.HORIZONTAL);
        header.setGravity(Gravity.CENTER_VERTICAL);
        ImageView logo = new ImageView(c);
        logo.setImageResource(R.drawable.cf_icon);
        int sz = Math.round(48 * c.getResources().getDisplayMetrics().density);
        header.addView(logo, new LinearLayout.LayoutParams(sz, sz));
        TextView t = new TextView(c);
        t.setText("Settings"); t.setTextSize(26); t.setTypeface(t.getTypeface(), android.graphics.Typeface.BOLD);
        t.setPadding(Math.round(12 * c.getResources().getDisplayMetrics().density), 0, 0, 0);
        header.addView(t);
        root.addView(header);

        LinearLayout app = SettingsKit.section(c, root, "App");
        SettingsKit.action(c, app, "Appearance", "Theme, colors, accent", x -> open(new SettingsAppearanceFragment(), "s_appearance"));
        SettingsKit.action(c, app, "Library", "Display, badges, updates, 18+", x -> open(new SettingsLibraryFragment(), "s_library"));
        SettingsKit.action(c, app, "Reader", "Reading mode, display, navigation", x -> open(new SettingsReaderFragment(), "s_reader"));

        LinearLayout data = SettingsKit.section(c, root, "Data");
        SettingsKit.action(c, data, "Downloads", "Queue and downloaded chapters", x -> open(new DownloadsFragment(), "downloads"));
        SettingsKit.action(c, data, "Download settings", "Quality, Wi-Fi only", x -> open(new SettingsDownloadsFragment(), "s_downloads"));
        SettingsKit.action(c, data, "Data and storage", "Backup, restore, clear data", x -> open(new SettingsDataFragment(), "s_data"));

        LinearLayout about = SettingsKit.section(c, root, "About");
        SettingsKit.action(c, about, "About ComiFountain", "Version, credits", x -> open(new SettingsAboutFragment(), "s_about"));
    }

    private void open(Fragment target, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(target, tag);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_33
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsKit.java" << 'CF_EOF_34'
package com.fountainpdl.comifountain.ui.settings;

import android.content.Context;
import android.graphics.Typeface;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.*;
import androidx.appcompat.app.AlertDialog;
import com.google.android.material.card.MaterialCardView;
import com.google.android.material.materialswitch.MaterialSwitch;

/**
 * Small builder for settings screens: titled cards containing rows (switch / choice / action).
 * Every control writes through its callback immediately, and choice rows refresh their own value text.
 */
public final class SettingsKit {
    private SettingsKit() {}

    public interface BoolSetter   { void set(boolean v); }
    public interface ChoiceSetter { void set(String value); }
    public interface Getter       { String get(); }

    private static int dp(Context c, int v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }

    /** A rounded card with a small section title; returns the card's inner column. */
    public static LinearLayout section(Context c, LinearLayout parent, String title) {
        TextView t = new TextView(c);
        t.setText(title.toUpperCase());
        t.setTextSize(12);
        t.setTypeface(t.getTypeface(), Typeface.BOLD);
        t.setLetterSpacing(0.08f);
        t.setTextColor(c.getColor(com.fountainpdl.comifountain.R.color.cf_purple));
        t.setPadding(dp(c, 8), dp(c, 18), 0, dp(c, 6));
        parent.addView(t);

        MaterialCardView card = new MaterialCardView(c);
        card.setRadius(dp(c, 16));
        card.setCardElevation(0);
        card.setStrokeWidth(dp(c, 1));
        card.setStrokeColor(0x22FFFFFF);
        card.setCardBackgroundColor(c.getColor(com.fountainpdl.comifountain.R.color.surface_dark));
        LinearLayout col = new LinearLayout(c);
        col.setOrientation(LinearLayout.VERTICAL);
        card.addView(col, new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        parent.addView(card, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return col;
    }

    private static LinearLayout row(Context c, LinearLayout card, String title, String sub, boolean divider) {
        if (divider && card.getChildCount() > 0) {
            View d = new View(c);
            d.setBackgroundColor(0x14FFFFFF);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 1);
            lp.setMarginStart(dp(c, 16));
            card.addView(d, lp);
        }
        LinearLayout row = new LinearLayout(c);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(dp(c, 16), dp(c, 12), dp(c, 12), dp(c, 12));
        android.util.TypedValue tv = new android.util.TypedValue();
        c.getTheme().resolveAttribute(android.R.attr.selectableItemBackground, tv, true);
        row.setBackgroundResource(tv.resourceId);

        LinearLayout text = new LinearLayout(c);
        text.setOrientation(LinearLayout.VERTICAL);
        text.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        TextView t = new TextView(c); t.setText(title); t.setTextSize(16); t.setTag("title");
        text.addView(t);
        TextView s = new TextView(c); s.setTextSize(13); s.setAlpha(0.65f); s.setTag("sub");
        if (sub == null || sub.isEmpty()) s.setVisibility(View.GONE); else s.setText(sub);
        text.addView(s);
        row.addView(text);
        card.addView(row, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return row;
    }

    public static void toggle(Context c, LinearLayout card, String title, String sub, boolean checked, BoolSetter setter) {
        LinearLayout r = row(c, card, title, sub, true);
        MaterialSwitch sw = new MaterialSwitch(c);
        sw.setChecked(checked);
        sw.setOnCheckedChangeListener((b, v) -> setter.set(v));
        r.addView(sw);
        r.setOnClickListener(v -> sw.toggle());
    }

    /** Single-choice row: shows the current label, opens a radio dialog, saves and refreshes the label. */
    public static void choice(Context c, LinearLayout card, String title, String[] labels, String[] values,
                              Getter current, ChoiceSetter setter, Runnable after) {
        LinearLayout r = row(c, card, title, labelOf(labels, values, current.get()), true);
        TextView sub = r.findViewWithTag("sub");
        sub.setVisibility(View.VISIBLE);
        sub.setTextColor(c.getColor(com.fountainpdl.comifountain.R.color.cf_purple));
        sub.setAlpha(1f);
        r.setOnClickListener(v -> {
            int sel = 0;
            for (int i = 0; i < values.length; i++) if (values[i].equals(current.get())) sel = i;
            new AlertDialog.Builder(c).setTitle(title)
                .setSingleChoiceItems(labels, sel, (d, which) -> {
                    setter.set(values[which]);
                    sub.setText(labels[which]);
                    d.dismiss();
                    if (after != null) after.run();
                })
                .setNegativeButton("Cancel", null).show();
        });
    }

    public static void action(Context c, LinearLayout card, String title, String sub, View.OnClickListener l) {
        LinearLayout r = row(c, card, title, sub, true);
        if (l != null) r.setOnClickListener(l);
    }

    private static String labelOf(String[] labels, String[] values, String v) {
        for (int i = 0; i < values.length; i++) if (values[i].equals(v)) return labels[i];
        return labels.length > 0 ? labels[0] : "";
    }
}
CF_EOF_34
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsLibraryFragment.java" << 'CF_EOF_35'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsLibraryFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Library"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout display = SettingsKit.section(ctx, c, "Display");
        SettingsKit.choice(ctx, display, "Layout", new String[]{"Grid", "List"}, new String[]{"grid", "list"},
            p::getLibDisplay, p::setLibDisplay, null);
        SettingsKit.choice(ctx, display, "Grid columns", new String[]{"2", "3", "4"}, new String[]{"2", "3", "4"},
            () -> String.valueOf(p.getLibraryCols()), v -> p.setLibraryCols(Integer.parseInt(v)), null);
        SettingsKit.toggle(ctx, display, "Compact cards", null, p.isLibCompact(), p::setLibCompact);
        SettingsKit.toggle(ctx, display, "Unread badge", null, p.isShowUnread(), p::setShowUnread);
        SettingsKit.toggle(ctx, display, "Downloaded badge", null, p.isShowDownloaded(), p::setShowDownloaded);

        LinearLayout upd = SettingsKit.section(ctx, c, "Updates");
        SettingsKit.toggle(ctx, upd, "Auto-update library", "Check for new chapters when the app opens", p.isAutoUpdate(), p::setAutoUpdate);
        SettingsKit.choice(ctx, upd, "Update interval", new String[]{"6 hours", "12 hours", "24 hours", "48 hours"},
            new String[]{"6", "12", "24", "48"},
            () -> String.valueOf(p.getUpdateInterval()), v -> p.setUpdateInterval(Integer.parseInt(v)), null);

        LinearLayout content = SettingsKit.section(ctx, c, "Content");
        SettingsKit.toggle(ctx, content, "Show 18+ content", "Adult manga, galleries and sources", p.isShow18Plus(), p::setShow18Plus);
    }
}
CF_EOF_35
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsReaderFragment.java" << 'CF_EOF_36'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsReaderFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Reader"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout mode = SettingsKit.section(ctx, c, "Reading mode");
        SettingsKit.choice(ctx, mode, "Default mode",
            new String[]{"Right to left", "Left to right", "Vertical pages", "Webtoon (continuous)", "Webtoon with gaps"},
            new String[]{"rtl", "ltr", "vertical", "webtoon", "vertical-gaps"},
            p::getReadingMode, p::setReadingMode, null);
        SettingsKit.choice(ctx, mode, "Background",
            new String[]{"Black", "Dark gray", "White"},
            new String[]{"#000000", "#1a1a1a", "#FFFFFF"},
            p::getBgColor, p::setBgColor, null);

        LinearLayout display = SettingsKit.section(ctx, c, "Display");
        SettingsKit.toggle(ctx, display, "Fullscreen", "Hide the status and navigation bars", p.isFullscreen(), p::setFullscreen);
        SettingsKit.toggle(ctx, display, "Keep screen on", null, p.isKeepScreen(), p::setKeepScreen);
        SettingsKit.toggle(ctx, display, "Page animations", "Animate page turns", p.isPageAnim(), p::setPageAnim);
        SettingsKit.toggle(ctx, display, "Crop borders", "Trim blank margins around pages", p.isCropBorders(), p::setCropBorders);

        LinearLayout color = SettingsKit.section(ctx, c, "Color filter");
        SettingsKit.toggle(ctx, color, "Grayscale", null, p.isGrayscale(), p::setGrayscale);
        SettingsKit.toggle(ctx, color, "Invert colors", null, p.isInvert(), p::setInvert);

        LinearLayout nav = SettingsKit.section(ctx, c, "Navigation");
        SettingsKit.toggle(ctx, nav, "Volume keys", "Volume up = previous, down = next page", p.isVolumeKeys(), p::setVolumeKeys);
    }
}
CF_EOF_36
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/util"
cat > "app/src/main/java/com/fountainpdl/comifountain/util/TitleMatcher.java" << 'CF_EOF_37'
package com.fountainpdl.comifountain.util;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.text.Normalizer;
import java.util.Arrays;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * Decides whether two source titles are the same work. This is what lets one library entry (and one search
 * result) stand for a title that several sources carry under slightly different names.
 */
public final class TitleMatcher {

    /** At or above this two titles are treated as the same work (digits must also agree, see sameTitle). */
    public static final double SAME_TITLE = 0.92;

    private static final Pattern BRACKETS = Pattern.compile("[(\\[{][^)\\]}]*[)\\]}]");
    private static final Pattern MARKS    = Pattern.compile("\\p{M}+");
    private static final Pattern NON_WORD = Pattern.compile("[^\\p{L}\\p{N}\\s]");
    private static final Pattern SPACES   = Pattern.compile("\\s+");
    private static final Pattern DIGITS   = Pattern.compile("\\d+");
    private static final Set<String> STOP = new HashSet<>(Arrays.asList("the", "a", "an", "of", "and", "to", "in"));

    private TitleMatcher() {}

    /** Lower-case, accent-free, no "(Official)"-style tags, punctuation collapsed to single spaces. */
    public static String normalize(String title) {
        if (title == null) return "";
        String s = Normalizer.normalize(title, Normalizer.Form.NFD);
        s = MARKS.matcher(s).replaceAll("");
        s = s.toLowerCase(java.util.Locale.ROOT);
        s = BRACKETS.matcher(s).replaceAll(" ");
        s = s.replace("&", " and ");
        s = NON_WORD.matcher(s).replaceAll(" ");
        return SPACES.matcher(s).replaceAll(" ").trim();
    }

    private static Set<String> tokens(String normalized) {
        Set<String> out = new LinkedHashSet<>();
        if (normalized.isEmpty()) return out;
        for (String t : normalized.split(" ")) if (!STOP.contains(t)) out.add(t);
        return out;
    }

    /** Stable key: normalised title without stop words or spaces ("The Tower of God" == "Tower of God"). */
    public static String key(String title) {
        String n = normalize(title);
        StringBuilder sb = new StringBuilder();
        for (String t : tokens(n)) sb.append(t);
        return sb.length() > 0 ? sb.toString() : n.replace(" ", "");
    }

    /** 0.0 (unrelated) .. 1.0 (identical once normalised). */
    public static double similarity(String a, String b) {
        String na = normalize(a), nb = normalize(b);
        if (na.isEmpty() || nb.isEmpty()) return 0.0;
        if (na.equals(nb)) return 1.0;
        Set<String> ta = tokens(na), tb = tokens(nb);
        double jaccard = 0.0;
        if (!ta.isEmpty() && !tb.isEmpty()) {
            Set<String> inter = new HashSet<>(ta); inter.retainAll(tb);
            Set<String> union = new HashSet<>(ta); union.addAll(tb);
            jaccard = (double) inter.size() / union.size();
        }
        double edit = 1.0 - (double) levenshtein(na, nb) / Math.max(na.length(), nb.length());
        return Math.max(jaccard, edit);
    }

    /** Same work? Numbers must match exactly so "Naruto 2" and "Naruto" (or season 2 vs 3) never merge. */
    public static boolean sameTitle(String a, String b) {
        String na = normalize(a), nb = normalize(b);
        if (na.isEmpty() || nb.isEmpty()) return false;
        if (key(a).equals(key(b))) return true;
        if (!numbers(na).equals(numbers(nb))) return false;
        return similarity(a, b) >= SAME_TITLE;
    }

    private static Set<String> numbers(String normalized) {
        Set<String> out = new HashSet<>();
        java.util.regex.Matcher m = DIGITS.matcher(normalized);
        while (m.find()) out.add(m.group().replaceFirst("^0+(?=\\d)", ""));
        return out;
    }

    /** Id of a unified library title, e.g. "t:3f2a9c1d8e7b6a50". */
    public static String unifiedId(String title) { return unifiedId(title, null); }

    /** A manga and a novel with the same name are different works, so non-manga types are part of the hash. */
    public static String unifiedId(String title, String contentType) {
        boolean manga = contentType == null || contentType.isEmpty() || "manga".equals(contentType);
        return "t:" + hash(manga ? key(title) : contentType + "|" + key(title));
    }

    /** First 16 hex chars of SHA-1. */
    public static String hash(String value) {
        try {
            byte[] d = MessageDigest.getInstance("SHA-1").digest(value.getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < 8; i++) sb.append(String.format("%02x", d[i]));
            return sb.toString();
        } catch (Exception e) {
            return Integer.toHexString(value.hashCode());
        }
    }

    private static int levenshtein(String a, String b) {
        int[] prev = new int[b.length() + 1];
        int[] cur  = new int[b.length() + 1];
        for (int j = 0; j <= b.length(); j++) prev[j] = j;
        for (int i = 1; i <= a.length(); i++) {
            cur[0] = i;
            for (int j = 1; j <= b.length(); j++) {
                int cost = a.charAt(i - 1) == b.charAt(j - 1) ? 0 : 1;
                cur[j] = Math.min(Math.min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
            }
            int[] t = prev; prev = cur; cur = t;
        }
        return prev[b.length()];
    }

    /** True when any name in A is the same work as any name in B. */
    public static boolean anyMatch(java.util.Collection<String> a, java.util.Collection<String> b) {
        for (String x : a) for (String y : b) if (sameTitle(x, y)) return true;
        return false;
    }

    /** Distinctive words of a title, used to find merge candidates without comparing every pair. */
    public static Set<String> indexTokens(String title) {
        Set<String> out = new HashSet<>();
        for (String t : tokens(normalize(title))) if (t.length() > 2) out.add(t);
        return out;
    }
}
CF_EOF_37
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_close.xml" << 'CF_EOF_38'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF" android:pathData="M19,6.41L17.59,5 12,10.59 6.41,5 5,6.41 10.59,12 5,17.59 6.41,19 12,13.41 17.59,19 19,17.59 13.41,12z"/>
</vector>
CF_EOF_38
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_download.xml" << 'CF_EOF_39'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF" android:pathData="M5,20h14v-2H5V20zM19,9h-4V3H9v6H5l7,7L19,9z"/>
</vector>
CF_EOF_39
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_download_done.xml" << 'CF_EOF_40'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#2E9E57" android:pathData="M12,12m-10,0a10,10 0,1 1,20 0a10,10 0,1 1,-20 0"/>
    <path android:fillColor="#FFFFFFFF" android:pathData="M10,16.4l-3.7,-3.7l1.4,-1.4l2.3,2.3l5.3,-5.3l1.4,1.4z"/>
</vector>
CF_EOF_40
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_download_error.xml" << 'CF_EOF_41'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#E5484D" android:pathData="M12,12m-10,0a10,10 0,1 1,20 0a10,10 0,1 1,-20 0"/>
    <path android:fillColor="#FFFFFFFF" android:pathData="M11,7h2v7h-2zM11,15.5h2v2h-2z"/>
</vector>
CF_EOF_41
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_downloads.xml" << 'CF_EOF_42'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">
    <LinearLayout android:layout_width="match_parent" android:layout_height="56dp"
        android:orientation="horizontal" android:gravity="center_vertical" android:paddingHorizontal="8dp">
        <ImageButton android:id="@+id/dl_back" android:layout_width="40dp" android:layout_height="40dp"
            android:src="@drawable/ic_back" android:tint="?android:attr/textColorPrimary"
            android:background="?attr/selectableItemBackgroundBorderless" android:contentDescription="Back"/>
        <TextView android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="Downloads" android:textSize="20sp" android:textStyle="bold" android:paddingStart="8dp"/>
        <Button android:id="@+id/dl_clear" android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="Clear finished" style="@style/Widget.Material3.Button.TextButton"/>
    </LinearLayout>
    <com.google.android.material.tabs.TabLayout android:id="@+id/dl_tabs"
        android:layout_width="match_parent" android:layout_height="wrap_content" app:tabMode="fixed"
        app:tabIndicatorColor="@color/cf_purple" app:tabSelectedTextColor="@color/cf_purple"/>
    <FrameLayout android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1">
        <androidx.recyclerview.widget.RecyclerView android:id="@+id/dl_recycler"
            android:layout_width="match_parent" android:layout_height="match_parent"/>
        <TextView android:id="@+id/dl_empty" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:layout_gravity="center" android:gravity="center" android:padding="32dp" android:alpha="0.6"/>
    </FrameLayout>
</LinearLayout>
CF_EOF_42
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_library.xml" << 'CF_EOF_43'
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
            android:layout_weight="1" android:text="Library"
            android:textSize="22sp" android:textStyle="bold"/>
        <ImageButton android:id="@+id/downloads_btn"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_download"
            android:tint="?android:attr/textColorPrimary"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Downloads"/>
        <ImageButton android:id="@+id/toggle_list"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_updates"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="List view"/>
        <ImageButton android:id="@+id/toggle_grid"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_library"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Grid view"
            android:layout_marginStart="4dp"/>
    </LinearLayout>

    <com.google.android.material.tabs.TabLayout
        android:id="@+id/library_tabs"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        app:tabMode="fixed" app:tabIndicatorColor="@color/cf_purple" app:tabSelectedTextColor="@color/cf_purple"/>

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

    <TextView android:id="@+id/empty_state"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:text="No manga in library.\nBrowse Sources to add some!"
        android:textAlignment="center" android:gravity="center"
        android:padding="32dp" android:visibility="gone"/>

</LinearLayout>
CF_EOF_43
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_manga_detail.xml" << 'CF_EOF_44'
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
        app:layout_constraintTop_toBottomOf="@id/detail_progress"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent">

        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="vertical">

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:padding="16dp">

                <ImageView android:id="@+id/detail_cover"
                    android:layout_width="120dp" android:layout_height="180dp"
                    android:scaleType="centerCrop" android:background="@color/surface_variant"/>

                <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                    android:layout_weight="1" android:orientation="vertical" android:paddingStart="16dp">

                    <TextView android:id="@+id/detail_author"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:textSize="14sp" android:alpha="0.7"/>

                    <TextView android:id="@+id/detail_status"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:textSize="13sp" android:paddingTop="4dp"/>

                    <Button android:id="@+id/library_btn"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:layout_marginTop="12dp" android:text="Add to Library"
                        style="@style/Widget.Material3.Button.OutlinedButton"/>

                    <Button android:id="@+id/download_menu_btn"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:layout_marginTop="6dp" android:text="Download…"
                        style="@style/Widget.Material3.Button.TonalButton"/>

                </LinearLayout>
            </LinearLayout>

            <TextView android:id="@+id/detail_description"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:paddingHorizontal="16dp" android:paddingBottom="8dp"
                android:textSize="14sp" android:alpha="0.85" android:maxLines="4" android:ellipsize="end"/>

            <Button android:id="@+id/continue_btn"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:layout_marginHorizontal="16dp" android:text="Start reading"/>

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:gravity="center_vertical"
                android:paddingHorizontal="12dp" android:paddingTop="8dp">
                <Button android:id="@+id/source_btn"
                    android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
                    android:text="Source: Auto" android:singleLine="true"
                    style="@style/Widget.Material3.Button.TonalButton"/>
                <Button android:id="@+id/more_sources_btn"
                    android:layout_width="wrap_content" android:layout_height="wrap_content"
                    android:text="Find more" style="@style/Widget.Material3.Button.TextButton"/>
            </LinearLayout>

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:gravity="center_vertical"
                android:paddingHorizontal="16dp" android:paddingVertical="8dp">
                <TextView android:id="@+id/chapter_count"
                    android:layout_width="0dp" android:layout_height="wrap_content"
                    android:layout_weight="1" android:textStyle="bold"/>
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

</androidx.constraintlayout.widget.ConstraintLayout>
CF_EOF_44
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_settings.xml" << 'CF_EOF_45'
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="?android:attr/colorBackground">
    <LinearLayout android:id="@+id/settings_root"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:orientation="vertical" android:padding="16dp"/>
</ScrollView>
CF_EOF_45
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/item_chapter.xml" << 'CF_EOF_46'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:orientation="horizontal" android:gravity="center_vertical"
    android:paddingHorizontal="16dp" android:paddingVertical="12dp"
    android:background="?attr/selectableItemBackground">

    <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
        android:layout_weight="1" android:orientation="vertical">

        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="horizontal" android:gravity="center_vertical">
            <TextView android:id="@+id/chapter_title"
                android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:textSize="15sp"/>
            <ImageView android:id="@+id/chapter_bookmark_icon"
                android:layout_width="16dp" android:layout_height="16dp"
                android:src="@drawable/ic_settings" android:visibility="gone"
                android:layout_marginEnd="4dp"/>
            <ImageView android:id="@+id/chapter_download_icon"
                android:layout_width="16dp" android:layout_height="16dp"
                android:src="@drawable/ic_updates" android:visibility="gone"/>
        </LinearLayout>

        <TextView android:id="@+id/chapter_sources"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:textColor="?attr/colorPrimary" android:paddingVertical="4dp"
            android:clickable="true" android:focusable="true"/>

        <TextView android:id="@+id/chapter_date"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:alpha="0.6" android:paddingTop="2dp"/>

    </LinearLayout>

    <FrameLayout android:id="@+id/chapter_download_btn"
        android:layout_width="44dp" android:layout_height="44dp"
        android:background="?attr/selectableItemBackgroundBorderless"
        android:clickable="true" android:focusable="true"
        android:contentDescription="Download">
        <com.google.android.material.progressindicator.CircularProgressIndicator
            android:id="@+id/chapter_dl_ring"
            android:layout_width="32dp" android:layout_height="32dp" android:layout_gravity="center"
            android:visibility="gone" android:max="100"
            app:trackThickness="3dp" app:indicatorSize="30dp"/>
        <ImageView android:id="@+id/chapter_dl_icon"
            android:layout_width="20dp" android:layout_height="20dp" android:layout_gravity="center"
            android:src="@drawable/ic_download" android:alpha="0.75"
            app:tint="?android:attr/textColorSecondary"/>
    </FrameLayout>

</LinearLayout>
CF_EOF_46
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/item_download.xml" << 'CF_EOF_47'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:orientation="horizontal" android:gravity="center_vertical"
    android:paddingHorizontal="16dp" android:paddingVertical="10dp"
    android:background="?attr/selectableItemBackground">
    <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
        android:layout_weight="1" android:orientation="vertical">
        <TextView android:id="@+id/dl_manga" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:alpha="0.65" android:singleLine="true"/>
        <TextView android:id="@+id/dl_chapter" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="15sp" android:singleLine="true"/>
        <com.google.android.material.progressindicator.LinearProgressIndicator android:id="@+id/dl_bar"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:layout_marginTop="6dp" android:max="100" android:visibility="gone"/>
        <TextView android:id="@+id/dl_status" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:paddingTop="2dp" android:alpha="0.7"/>
    </LinearLayout>
    <ImageButton android:id="@+id/dl_action" android:layout_width="40dp" android:layout_height="40dp"
        android:background="?attr/selectableItemBackgroundBorderless"
        android:tint="?android:attr/textColorPrimary" android:contentDescription="Action"/>
</LinearLayout>
CF_EOF_47
echo "Applied 48 files"
