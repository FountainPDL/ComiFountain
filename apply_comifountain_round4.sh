#!/data/data/com.termux/files/usr/bin/bash
set -e
# ComiFountain round 4 — run from ~/comifountain
mkdir -p "$(dirname 'app/build.gradle')"
cat > 'app/build.gradle' <<'CF_EOF_1'
plugins {
    id 'com.android.application'
}

android {
    namespace 'com.fountainpdl.comifountain'
    compileSdk 34

    defaultConfig {
        applicationId "com.fountainpdl.comifountain"
        minSdk 28
        targetSdk 34
        versionCode 1
        versionName "1.0.0"
        testInstrumentationRunner "androidx.test.runner.AndroidJUnitRunner"

        javaCompileOptions {
            annotationProcessorOptions {
                arguments += ["room.schemaLocation": "$projectDir/schemas".toString()]
            }
        }
    }

    // Same signing key on every build (CI included), so a new build installs over the previous one
    // instead of failing with "package conflicts with an existing package".
    signingConfigs {
        debug {
            storeFile file('debug.keystore')
            storePassword 'android'
            keyAlias 'androiddebugkey'
            keyPassword 'android'
        }
    }

    buildTypes {
        debug {
            applicationIdSuffix ".debug"
            versionNameSuffix "-debug"
            debuggable true
        }
        release {
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }

    buildFeatures {
        viewBinding true
    }

    lint {
        abortOnError false
    }
}

dependencies {
    // ── Core ──────────────────────────────────────────────────────────────────
    implementation 'androidx.core:core:1.12.0'
    implementation 'androidx.appcompat:appcompat:1.6.1'
    implementation 'androidx.activity:activity:1.8.2'

    // ── UI ────────────────────────────────────────────────────────────────────
    implementation 'com.google.android.material:material:1.11.0'
    implementation 'androidx.constraintlayout:constraintlayout:2.1.4'
    implementation 'androidx.recyclerview:recyclerview:1.3.2'
    implementation 'androidx.viewpager2:viewpager2:1.0.0'
    implementation 'androidx.swiperefreshlayout:swiperefreshlayout:1.1.0'
    implementation 'androidx.coordinatorlayout:coordinatorlayout:1.2.0'

    // ── Fragment / Navigation ─────────────────────────────────────────────────
    implementation 'androidx.fragment:fragment:1.6.2'
    implementation 'androidx.navigation:navigation-fragment:2.7.6'
    implementation 'androidx.navigation:navigation-ui:2.7.6'

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    implementation 'androidx.lifecycle:lifecycle-viewmodel:2.7.0'
    implementation 'androidx.lifecycle:lifecycle-livedata:2.7.0'
    implementation 'androidx.lifecycle:lifecycle-runtime:2.7.0'
    implementation 'androidx.lifecycle:lifecycle-common-java8:2.7.0'

    // ── Room ──────────────────────────────────────────────────────────────────
    implementation 'androidx.room:room-runtime:2.6.1'
    annotationProcessor 'androidx.room:room-compiler:2.6.1'

    // ── Network ───────────────────────────────────────────────────────────────
    implementation 'com.squareup.okhttp3:okhttp:4.12.0'
    implementation 'com.squareup.okhttp3:logging-interceptor:4.12.0'

    // ── Parsing ───────────────────────────────────────────────────────────────
    implementation 'org.jsoup:jsoup:1.17.2'
    implementation 'com.google.code.gson:gson:2.10.1'

    // ── Image Loading ─────────────────────────────────────────────────────────
    implementation 'com.github.bumptech.glide:glide:4.16.0'
    annotationProcessor 'com.github.bumptech.glide:compiler:4.16.0'
    implementation 'com.github.bumptech.glide:okhttp3-integration:4.16.0'

    // ── Preferences ───────────────────────────────────────────────────────────
    implementation 'androidx.preference:preference:1.2.1'

    // ── PhotoView (pinch-to-zoom in reader) ───────────────────────────────────
    // Requires jitpack.io in settings.gradle repositories
    implementation 'com.github.chrisbanes:PhotoView:2.3.0'

    // ── DocumentFile (SAF / Local Source) ────────────────────────────────────
    implementation 'androidx.documentfile:documentfile:1.0.1'

    // ── Testing ───────────────────────────────────────────────────────────────
    testImplementation 'junit:junit:4.13.2'
    androidTestImplementation 'androidx.test.ext:junit:1.1.5'
    androidTestImplementation 'androidx.test.espresso:espresso-core:3.5.1'
}

CF_EOF_1
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/MainActivity.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/MainActivity.java' <<'CF_EOF_2'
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
            int id = "updates".equals(start) ? R.id.nav_updates : "search".equals(start) ? R.id.nav_search
                   : "sources".equals(start) ? R.id.nav_sources : R.id.nav_library;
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
            case TAG_UPDATES:  return new com.fountainpdl.comifountain.ui.updates.RecentsFragment();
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

CF_EOF_2
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/MangaRepository.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/MangaRepository.java' <<'CF_EOF_3'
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

CF_EOF_3
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/data/db/ChapterDao.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/data/db/ChapterDao.java' <<'CF_EOF_4'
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
    @Query("SELECT chapters.*, manga.title AS manga_title, manga.cover AS manga_cover FROM chapters JOIN manga ON manga.id = chapters.manga_id " +
           "WHERE manga.in_library = 1 AND chapters.date > 0 ORDER BY chapters.date DESC, chapters.number DESC LIMIT 300")
    LiveData<List<UpdateItem>> observeRecentUpdates();

    @Query("SELECT chapters.*, manga.title AS manga_title FROM chapters JOIN manga ON manga.id = chapters.manga_id "
         + "WHERE chapters.downloaded_date > 0 ORDER BY manga.title COLLATE NOCASE, chapters.number")
    androidx.lifecycle.LiveData<List<com.fountainpdl.comifountain.data.model.DownloadedChapter>> observeDownloaded();

    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId AND downloaded_date > 0") int getDownloadedCount(String mangaId);
}

CF_EOF_4
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/download/DownloadManager.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/download/DownloadManager.java' <<'CF_EOF_5'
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
    // shares cookies + the Cloudflare solver with the rest of the app
    private static final OkHttpClient CLIENT = com.fountainpdl.comifountain.network.HttpClient.get().newBuilder()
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
                File out = new File(dir, String.format(Locale.US, "%03d.img", i));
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
                ;
            if (page.referer != null) rb.header("Referer", page.referer);
            try (Response resp = CLIENT.newCall(rb.build()).execute()) {
                if (!resp.isSuccessful() || resp.body() == null) throw new Exception("HTTP " + resp.code());
                bytes = resp.body().bytes();
            }
        }
        if (bytes.length == 0) throw new Exception("Empty image");
        if ("saver".equals(quality)) {   // opt-in "Data saver": the only mode that re-encodes
            android.graphics.Bitmap bmp = android.graphics.BitmapFactory.decodeByteArray(bytes, 0, bytes.length);
            if (bmp != null) {
                ByteArrayOutputStream bos = new ByteArrayOutputStream();
                bmp.compress(android.graphics.Bitmap.CompressFormat.JPEG, 85, bos);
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

CF_EOF_5
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/network/CfGlideModule.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/network/CfGlideModule.java' <<'CF_EOF_6'
package com.fountainpdl.comifountain.network;

import android.content.Context;
import androidx.annotation.NonNull;
import com.bumptech.glide.Glide;
import com.bumptech.glide.GlideBuilder;
import com.bumptech.glide.Registry;
import com.bumptech.glide.annotation.GlideModule;
import com.bumptech.glide.integration.okhttp3.OkHttpUrlLoader;
import com.bumptech.glide.load.DecodeFormat;
import com.bumptech.glide.load.engine.cache.InternalCacheDiskCacheFactory;
import com.bumptech.glide.load.model.GlideUrl;
import com.bumptech.glide.module.AppGlideModule;
import com.bumptech.glide.request.RequestOptions;
import com.fountainpdl.comifountain.preference.AppPreferences;
import java.io.InputStream;

/**
 * Image loading: full-quality decoding, a big persistent disk cache (size is a setting) and the app's shared
 * OkHttp client, so images use the same cookies / Cloudflare clearance / browser identity as the sources.
 */
@GlideModule
public class CfGlideModule extends AppGlideModule {
    @Override
    public void applyOptions(@NonNull Context context, @NonNull GlideBuilder builder) {
        long mb = AppPreferences.getInstance(context).getImageCacheMb();
        builder.setDiskCache(new InternalCacheDiskCacheFactory(context, "images", mb * 1024L * 1024L));
        builder.setDefaultRequestOptions(new RequestOptions().format(DecodeFormat.PREFER_ARGB_8888));
    }

    @Override
    public void registerComponents(@NonNull Context context, @NonNull Glide glide, @NonNull Registry registry) {
        registry.replace(GlideUrl.class, InputStream.class, new OkHttpUrlLoader.Factory(HttpClient.get()));
    }

    @Override public boolean isManifestParsingEnabled() { return false; }
}

CF_EOF_6
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/network/CloudflareSolver.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/network/CloudflareSolver.java' <<'CF_EOF_7'
package com.fountainpdl.comifountain.network;

import android.annotation.SuppressLint;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.webkit.CookieManager;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * Same approach as Mihon: when a site answers with a Cloudflare "checking your browser" page, load the URL in a real
 * (hidden) WebView so Android's own browser engine runs the JavaScript challenge, then reuse the cookies it earned
 * (cf_clearance) for normal requests. This works for the automatic JS challenge only; an interactive CAPTCHA
 * (Turnstile "I am human" box) cannot be solved this way.
 */
public final class CloudflareSolver {
    private CloudflareSolver() {}

    private static final Object LOCK = new Object();
    private static final long TIMEOUT_MS = 40_000;

    /** Blocking; call from a network thread. Returns true once clearance cookies exist for the URL. */
    @SuppressLint("SetJavaScriptEnabled")
    public static boolean solve(Context ctx, String url) {
        synchronized (LOCK) {                        // one challenge at a time
            final Context app = ctx.getApplicationContext();
            final CountDownLatch latch = new CountDownLatch(1);
            final AtomicBoolean ok = new AtomicBoolean(false);
            final Handler main = new Handler(Looper.getMainLooper());
            final WebView[] holder = new WebView[1];
            final Runnable[] poll = new Runnable[1];

            main.post(() -> {
                try {
                    WebView wv = new WebView(app);
                    holder[0] = wv;
                    WebSettings st = wv.getSettings();
                    st.setJavaScriptEnabled(true);
                    st.setDomStorageEnabled(true);
                    st.setUserAgentString(HttpClient.UA);          // must equal the UA OkHttp sends, or the cookie is rejected
                    CookieManager.getInstance().setAcceptCookie(true);
                    wv.setWebViewClient(new WebViewClient());
                    final long start = System.currentTimeMillis();
                    poll[0] = () -> {
                        String cookies = CookieManager.getInstance().getCookie(url);
                        String title = wv.getTitle();
                        boolean challenge = title != null && (title.contains("Just a moment") || title.contains("Attention Required"));
                        if (cookies != null && cookies.contains("cf_clearance") && !challenge) { ok.set(true); latch.countDown(); return; }
                        if (System.currentTimeMillis() - start > TIMEOUT_MS) { latch.countDown(); return; }
                        main.postDelayed(poll[0], 700);
                    };
                    wv.loadUrl(url);
                    main.postDelayed(poll[0], 1500);
                } catch (Throwable t) { latch.countDown(); }
            });
            try { latch.await(TIMEOUT_MS + 5000, TimeUnit.MILLISECONDS); } catch (InterruptedException ignored) { }
            main.post(() -> {
                if (poll[0] != null) main.removeCallbacks(poll[0]);
                if (holder[0] != null) { try { holder[0].stopLoading(); holder[0].destroy(); } catch (Throwable ignored) { } }
            });
            return ok.get();
        }
    }
}

CF_EOF_7
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/network/GlideManager.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/network/GlideManager.java' <<'CF_EOF_8'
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

    private static final String UA = com.fountainpdl.comifountain.network.HttpClient.UA;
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
            .override(540, 810)          // sharp on 2-3 column grids without decoding huge originals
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

CF_EOF_8
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/network/HttpClient.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/network/HttpClient.java' <<'CF_EOF_9'
package com.fountainpdl.comifountain.network;

import com.fountainpdl.comifountain.ComiFountainApp;
import java.io.File;
import java.util.concurrent.TimeUnit;
import okhttp3.Cache;
import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.Response;
import okhttp3.logging.HttpLoggingInterceptor;

public class HttpClient {
    /** One browser identity for every request (OkHttp, Glide, downloads, the Cloudflare WebView). */
    public static final String UA =
        "Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36";

    private static volatile OkHttpClient instance;

    public static OkHttpClient get() {
        if (instance == null) {
            synchronized (HttpClient.class) {
                if (instance == null) {
                    HttpLoggingInterceptor logging = new HttpLoggingInterceptor();
                    logging.setLevel(HttpLoggingInterceptor.Level.BASIC);
                    OkHttpClient.Builder b = new OkHttpClient.Builder()
                        .callTimeout(40, TimeUnit.SECONDS)
                        .connectTimeout(15, TimeUnit.SECONDS)
                        .readTimeout(30, TimeUnit.SECONDS)
                        .writeTimeout(30, TimeUnit.SECONDS)
                        .cookieJar(new WebViewCookieJar())
                        .addInterceptor(chain -> {
                            Request req = chain.request().newBuilder()
                                .header("User-Agent", UA)
                                .header("Accept-Language", "en-US,en;q=0.9")
                                .build();
                            return chain.proceed(req);
                        })
                        .addInterceptor(HttpClient::cloudflare)
                        .addInterceptor(logging);
                    try {   // 50 MB HTTP cache: repeated page / API requests are served from disk
                        File dir = new File(ComiFountainApp.getInstance().getCacheDir(), "http");
                        b.cache(new Cache(dir, 50L * 1024 * 1024));
                    } catch (Throwable ignored) { }
                    instance = b.build();
                }
            }
        }
        return instance;
    }

    private static Response cloudflare(okhttp3.Interceptor.Chain chain) throws java.io.IOException {
        Request req = chain.request();
        Response resp = chain.proceed(req);
        if ((resp.code() == 403 || resp.code() == 503) && isCloudflare(resp)) {
            String url = req.url().toString();
            resp.close();
            boolean solved = CloudflareSolver.solve(ComiFountainApp.getInstance(), url);
            if (solved) return chain.proceed(req);
            return chain.proceed(req);   // give the caller the real answer (it will report the failure)
        }
        return resp;
    }

    private static boolean isCloudflare(Response r) {
        String server = r.header("Server");
        return (server != null && server.toLowerCase().contains("cloudflare")) || r.header("cf-mitigated") != null;
    }
}

CF_EOF_9
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/network/WebViewCookieJar.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/network/WebViewCookieJar.java' <<'CF_EOF_10'
package com.fountainpdl.comifountain.network;

import android.webkit.CookieManager;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import okhttp3.Cookie;
import okhttp3.CookieJar;
import okhttp3.HttpUrl;

/** Shares cookies between OkHttp and Android's WebView, so a Cloudflare clearance earned in the WebView is used by every request. */
public class WebViewCookieJar implements CookieJar {
    @Override public void saveFromResponse(HttpUrl url, List<Cookie> cookies) {
        try {
            CookieManager cm = CookieManager.getInstance();
            for (Cookie c : cookies) cm.setCookie(url.toString(), c.toString());
        } catch (Throwable ignored) { }
    }

    @Override public List<Cookie> loadForRequest(HttpUrl url) {
        try {
            String raw = CookieManager.getInstance().getCookie(url.toString());
            if (raw == null || raw.isEmpty()) return Collections.emptyList();
            List<Cookie> out = new ArrayList<>();
            for (String part : raw.split(";")) {
                Cookie c = Cookie.parse(url, part.trim());
                if (c != null) out.add(c);
            }
            return out;
        } catch (Throwable t) { return Collections.emptyList(); }
    }
}

CF_EOF_10
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/preference/AppPreferences.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/preference/AppPreferences.java' <<'CF_EOF_11'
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

CF_EOF_11
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/search/ChapterResolver.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/search/ChapterResolver.java' <<'CF_EOF_12'
package com.fountainpdl.comifountain.search;

import android.content.Context;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.sources.Source;
import com.fountainpdl.comifountain.sources.SourceManager;
import java.util.*;

/**
 * Turns "chapter 12 of this title" into actual pages/text by trying the sources that carry it:
 * the one the user forced, then the title's preferred source, then the rest (healthiest first).
 * If a source is down or returns nothing, the next one is used automatically.
 */
public class ChapterResolver {

    public static class Pages {
        public List<Page> pages;
        public String sourceId, sourceName;
        /** Sources that were tried and failed before this one worked (for a "switched source" hint). */
        public List<String> skipped = new ArrayList<>();
    }

    public static class Text {
        public String html;
        public String sourceId, sourceName;
    }

    private final Context ctx;
    private final MangaRepository repo;
    private final SourceManager sources;

    public ChapterResolver(Context ctx, MangaRepository repo) {
        this.ctx = ctx.getApplicationContext();
        this.repo = repo;
        this.sources = SourceManager.getInstance(this.ctx);
    }

    /** Blocking. forcedSourceId may be null. */
    public Pages loadPages(String mangaId, String chapterId, String forcedSourceId) throws Exception {
        Pages result = new Pages();
        Exception last = null;
        // Downloaded chapters read from disk first (works offline, any source)
        Chapter local = repo.getChapterBlocking(chapterId);
        if (local != null && local.isDownloaded()) {
            java.io.File[] files = new java.io.File(local.downloadPath).listFiles(
                    (d, n) -> n.matches("\\d+\\.(jpg|jpeg|png|webp|img)"));
            if (files != null && files.length > 0) {
                java.util.Arrays.sort(files, (a, b) -> a.getName().compareTo(b.getName()));
                List<Page> pages = new ArrayList<>();
                for (int i = 0; i < files.length; i++) pages.add(new Page(i, null, files[i].getAbsolutePath()));
                result.pages = pages; result.sourceId = "downloaded"; result.sourceName = "Downloaded";
                return result;
            }
        }
        for (Candidate c : candidates(mangaId, chapterId, forcedSourceId)) {
            try {
                List<Page> pages = c.source.getPageList(c.rawManga, c.rawChapter);
                if (pages == null || pages.isEmpty()) throw new Exception("no pages");
                for (Page p : pages) if (p.referer == null) p.referer = c.source.getBaseUrl();
                result.pages = pages;
                result.sourceId = c.source.getId();
                result.sourceName = c.source.getName();
                return result;
            } catch (Exception e) {
                last = e;
                result.skipped.add(c.source.getName());
                if (forcedSourceId != null) break; // the user picked this one: do not silently switch
            }
        }
        throw new Exception(last != null
            ? "Could not load this chapter from " + result.skipped + ": " + last.getMessage()
            : "No source has this chapter");
    }

    /** Blocking. Novel chapters. */
    public Text loadText(String mangaId, String chapterId, String forcedSourceId) throws Exception {
        Exception last = null;
        List<String> tried = new ArrayList<>();
        for (Candidate c : candidates(mangaId, chapterId, forcedSourceId)) {
            try {
                String html = c.source.getChapterText(c.rawManga, c.rawChapter);
                if (html == null || html.trim().isEmpty()) throw new Exception("empty chapter");
                Text t = new Text();
                t.html = html; t.sourceId = c.source.getId(); t.sourceName = c.source.getName();
                return t;
            } catch (Exception e) {
                last = e; tried.add(c.source.getName());
                if (forcedSourceId != null) break;
            }
        }
        throw new Exception(last != null ? "Could not load this chapter from " + tried + ": " + last.getMessage()
                                         : "No source has this chapter");
    }

    // ── ordering ──────────────────────────────────────────────────────────────

    private static class Candidate {
        Source source; String rawManga, rawChapter;
    }

    private List<Candidate> candidates(String mangaId, String chapterId, String forcedSourceId) {
        Manga manga = repo.getMangaBlocking(mangaId);
        List<ChapterSource> chapterSources = repo.getChapterSourcesBlocking(chapterId);
        Map<String, MangaSource> titleSources = new HashMap<>();
        for (MangaSource ms : repo.getSourcesBlocking(mangaId)) titleSources.put(ms.sourceId, ms);

        List<ChapterSource> ordered = new ArrayList<>(chapterSources);
        final String preferred = manga != null ? manga.preferredSource : null;
        Collections.sort(ordered, (a, b) -> Integer.compare(rank(a, forcedSourceId, preferred, titleSources),
                                                            rank(b, forcedSourceId, preferred, titleSources)));
        List<Candidate> out = new ArrayList<>();
        for (ChapterSource cs : ordered) {
            if (forcedSourceId != null && !forcedSourceId.equals(cs.sourceId)) continue;
            Source s = sources.getById(cs.sourceId);
            if (s == null) continue;
            MangaSource ms = titleSources.get(cs.sourceId);
            Candidate c = new Candidate();
            c.source = s;
            c.rawChapter = cs.rawChapterId;
            c.rawManga = ms != null && ms.rawId != null ? ms.rawId : rawFromId(mangaId);
            out.add(c);
        }
        if (out.isEmpty()) { // legacy rows without chapter_sources: the ids carry the source
            Source s = sources.getById(sourceOf(chapterId));
            if (s != null) {
                Candidate c = new Candidate();
                c.source = s; c.rawChapter = rawFromId(chapterId); c.rawManga = rawFromId(mangaId);
                out.add(c);
            }
        }
        return out;
    }

    private static int rank(ChapterSource cs, String forced, String preferred, Map<String, MangaSource> titleSources) {
        if (cs.sourceId.equals(forced)) return 0;
        if (cs.sourceId.equals(preferred)) return 1;
        MangaSource ms = titleSources.get(cs.sourceId);
        return ms != null && ms.failed ? 4 : 2 + (ms != null ? Math.min(ms.priority, 1) : 1);
    }

    private static String sourceOf(String id)  { int i = id.indexOf(':'); return i > 0 ? id.substring(0, i) : id; }
    private static String rawFromId(String id) { int i = id.indexOf(':'); return i >= 0 ? id.substring(i + 1) : id; }
}

CF_EOF_12
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/search/GlobalSearch.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/search/GlobalSearch.java' <<'CF_EOF_13'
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
            for (SourceHit h : hits) if (h.sourceId != null && h.sourceId.equals(sourceId)) return true;
            return false;
        }
    }

    public interface Listener {
        /** Called on the main thread after each source answers. */
        void onResults(List<Result> merged, int sourcesDone, int sourcesTotal, List<String> failedSources);
        void onFinished(List<Result> merged, List<String> failedSources);
    }

    private static final int THREADS = 8;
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
        final long now = System.currentTimeMillis();
        for (Source s : sources) {
            // circuit breaker: a source that failed 3 times in a row is skipped for 10 minutes
            Health h = HEALTH.get(s.getId());
            if (h != null && h.fails >= 3 && now - h.lastFail < 10 * 60 * 1000L) {
                failed.add(s.getName());
                postProgress(gen, groups, done.incrementAndGet(), total, failed, listener);
                continue;
            }
            pool.execute(() -> {
                try {
                    List<Manga> found = null;
                    try {
                        // one slow site must never hold the whole search: hard 15 s limit per source
                        found = askWithTimeout(s, q, page);
                        HEALTH.remove(s.getId());
                    } catch (Throwable e) {          // Throwable on purpose: StackOverflow/OOM in a parser must not kill the app
                        failed.add(s.getName());
                        Health hh = HEALTH.get(s.getId());
                        if (hh == null) { hh = new Health(); HEALTH.put(s.getId(), hh); }
                        hh.fails++; hh.lastFail = System.currentTimeMillis();
                    }
                    if (gen != generation) return;
                    synchronized (groups) {
                        if (found != null) {
                            try { merge(groups, s, found, q); }
                            catch (Throwable e) { failed.add(s.getName()); }
                        }
                    }
                } catch (Throwable ignored) {
                } finally {
                    if (gen == generation) postProgress(gen, groups, done.incrementAndGet(), total, failed, listener);
                }
            });
        }
    }

    private static class Health { volatile int fails; volatile long lastFail; }
    private static final Map<String, Health> HEALTH = new ConcurrentHashMap<>();
    private static final ExecutorService ASK = Executors.newCachedThreadPool(r -> { Thread t = new Thread(r, "search-ask"); t.setDaemon(true); return t; });

    private static List<Manga> askWithTimeout(Source s, String q, int page) throws Exception {
        Future<List<Manga>> f = ASK.submit(() -> q.isEmpty() ? s.browse(page) : s.search(q, page));
        try { return f.get(15, TimeUnit.SECONDS); }
        catch (TimeoutException e) { f.cancel(true); throw new Exception("timeout"); }
        catch (ExecutionException e) { throw new Exception(e.getCause() != null ? e.getCause() : e); }
    }

    private void postProgress(int gen, Groups groups, int d, int total, List<String> failed, Listener listener) {
        final List<Result> snapshot;
        synchronized (groups) { snapshot = sorted(groups.list); }
        final List<String> f = new ArrayList<>(failed);
        main.post(() -> {
            if (gen != generation) return;
            try {
                listener.onResults(snapshot, d, total, f);
                if (d >= total) listener.onFinished(snapshot, f);
            } catch (Throwable ignored) { }
        });
    }

    /** Forget past failures (e.g. when the user pulls to refresh). */
    public static void resetHealth() { HEALTH.clear(); }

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

CF_EOF_13
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/services/DownloadService.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/services/DownloadService.java' <<'CF_EOF_14'
package com.fountainpdl.comifountain.services;

import android.app.*;
import android.content.Intent;
import android.os.IBinder;
import androidx.core.app.NotificationCompat;
import com.fountainpdl.comifountain.R;

public class DownloadService extends Service {
    private static final String CH = "cf_downloads";
    @Override public void onCreate() { super.onCreate(); makeChannel(); }
    @Override public int onStartCommand(Intent i, int f, int id) {
        startForeground(1, new NotificationCompat.Builder(this, CH)
            .setSmallIcon(R.drawable.ic_download).setContentTitle("ComiFountain")
            .setContentText("Downloading…").build());
        return START_NOT_STICKY;
    }
    @Override public IBinder onBind(Intent i) { return null; }
    private void makeChannel() {
        getSystemService(NotificationManager.class).createNotificationChannel(
            new NotificationChannel(CH, "Downloads", NotificationManager.IMPORTANCE_LOW));
    }
}

CF_EOF_14
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/common/CoverViewerDialog.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/common/CoverViewerDialog.java' <<'CF_EOF_15'
package com.fountainpdl.comifountain.ui.common;

import android.app.Dialog;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.DialogFragment;
import androidx.fragment.app.FragmentManager;
import com.bumptech.glide.Glide;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.network.GlideManager;
import com.github.chrisbanes.photoview.PhotoView;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.OutputStream;

/** Full-screen poster: pinch to zoom, "Save" writes the full image to a place you pick, "Share" sends it elsewhere. */
public class CoverViewerDialog extends DialogFragment {

    private static final String A_URL = "url", A_TITLE = "title", A_REF = "ref";
    private File cached;
    private ActivityResultLauncher<String> saver;

    public static void show(FragmentManager fm, String url, String title, String referer) {
        CoverViewerDialog d = new CoverViewerDialog();
        Bundle b = new Bundle();
        b.putString(A_URL, url); b.putString(A_TITLE, title); b.putString(A_REF, referer);
        d.setArguments(b);
        d.show(fm, "cover_viewer");
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        setStyle(STYLE_NORMAL, com.google.android.material.R.style.ThemeOverlay_Material3_Dialog);
        saver = registerForActivityResult(new ActivityResultContracts.CreateDocument("image/jpeg"), uri -> { if (uri != null) write(uri); });
    }

    @NonNull @Override
    public Dialog onCreateDialog(@Nullable Bundle s) {
        Dialog d = new Dialog(requireContext(), android.R.style.Theme_Black_NoTitleBar_Fullscreen);
        d.requestWindowFeature(Window.FEATURE_NO_TITLE);
        return d;
    }

    @Nullable @Override
    public View onCreateView(@NonNull android.view.LayoutInflater inf, @Nullable ViewGroup c, @Nullable Bundle s) {
        android.content.Context ctx = requireContext();
        FrameLayout root = new FrameLayout(ctx);
        root.setBackgroundColor(ctx.getColor(R.color.cf_reader_black));
        PhotoView pv = new PhotoView(ctx);
        root.addView(pv, new FrameLayout.LayoutParams(-1, -1));

        LinearLayout bar = new LinearLayout(ctx);
        bar.setOrientation(LinearLayout.HORIZONTAL);
        bar.setGravity(Gravity.CENTER);
        bar.setBackgroundColor(ctx.getColor(R.color.cf_scrim_strong));
        int p = Math.round(12 * ctx.getResources().getDisplayMetrics().density);
        bar.setPadding(p, p, p, p);
        bar.addView(button(ctx, "Save to device", v -> save()));
        bar.addView(button(ctx, "Share", v -> share()));
        bar.addView(button(ctx, "Close", v -> dismiss()));
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM);
        root.addView(bar, lp);
        pv.setOnClickListener(v -> bar.setVisibility(bar.getVisibility() == View.VISIBLE ? View.GONE : View.VISIBLE));

        String url = requireArguments().getString(A_URL);
        Glide.with(this).load(GlideManager.target(url, requireArguments().getString(A_REF)))
            .override(com.bumptech.glide.request.target.Target.SIZE_ORIGINAL).into(pv);
        // also keep a file copy for save/share
        new Thread(() -> {
            try {
                File f = Glide.with(ctx.getApplicationContext()).downloadOnly()
                    .load(GlideManager.target(url, requireArguments().getString(A_REF))).submit().get();
                cached = f;
            } catch (Throwable ignored) { }
        }).start();
        return root;
    }

    private Button button(android.content.Context ctx, String text, View.OnClickListener l) {
        Button b = new Button(ctx, null, android.R.attr.buttonBarButtonStyle);
        b.setText(text);
        b.setTextColor(ctx.getColor(R.color.cf_on_scrim));
        b.setOnClickListener(l);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        b.setLayoutParams(lp);
        return b;
    }

    private String fileName() {
        String t = requireArguments().getString(A_TITLE);
        return (t == null ? "cover" : t.replaceAll("[^a-zA-Z0-9._ -]", "_")) + ".jpg";
    }

    private void save() {
        if (cached == null) { ToastManager.show(requireContext(), "Still loading the image…"); return; }
        saver.launch(fileName());
    }

    private void write(Uri uri) {
        try (InputStream in = new FileInputStream(cached);
             OutputStream out = requireContext().getContentResolver().openOutputStream(uri)) {
            byte[] buf = new byte[16384]; int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
            ToastManager.show(requireContext(), "Saved");
        } catch (Exception e) { ToastManager.show(requireContext(), "Could not save: " + e.getMessage()); }
    }

    private void share() {
        if (cached == null) { ToastManager.show(requireContext(), "Still loading the image…"); return; }
        try {
            File dir = new File(requireContext().getCacheDir(), "shared"); dir.mkdirs();
            File out = new File(dir, "cover.jpg");
            try (InputStream in = new FileInputStream(cached); java.io.FileOutputStream fo = new java.io.FileOutputStream(out)) {
                byte[] buf = new byte[16384]; int n; while ((n = in.read(buf)) > 0) fo.write(buf, 0, n);
            }
            Uri uri = androidx.core.content.FileProvider.getUriForFile(requireContext(), requireContext().getPackageName() + ".provider", out);
            Intent i = new Intent(Intent.ACTION_SEND);
            i.setType("image/jpeg"); i.putExtra(Intent.EXTRA_STREAM, uri); i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            startActivity(Intent.createChooser(i, "Share cover"));
        } catch (Exception e) { ToastManager.show(requireContext(), "Could not share: " + e.getMessage()); }
    }
}

CF_EOF_15
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/common/EmptyStateView.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/common/EmptyStateView.java' <<'CF_EOF_16'
package com.fountainpdl.comifountain.ui.common;

import android.content.Context;
import android.util.AttributeSet;
import android.view.Gravity;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import com.fountainpdl.comifountain.R;
import com.google.android.material.color.MaterialColors;

/**
 * Centered brand illustration + message. The two brand images alternate between screens:
 * android:tag="logo" uses the full logo, anything else the square icon. android:text is the message.
 */
public class EmptyStateView extends LinearLayout {
    private final TextView text;

    public EmptyStateView(Context c, AttributeSet a) {
        super(c, a);
        setOrientation(VERTICAL);
        setGravity(Gravity.CENTER);
        int pad = Math.round(32 * c.getResources().getDisplayMetrics().density);
        setPadding(pad, pad, pad, pad);
        ImageView img = new ImageView(c);
        boolean logo = "logo".equals(getTag());
        img.setImageResource(R.drawable.cf_logo);
        img.setAlpha(0.85f);
        int sz = Math.round(96 * c.getResources().getDisplayMetrics().density);
        addView(img, new LayoutParams(sz, sz));
        text = new TextView(c);
        text.setGravity(Gravity.CENTER);
        text.setTextSize(15);
        text.setTextColor(MaterialColors.getColor(c, com.google.android.material.R.attr.colorOnSurfaceVariant, 0));
        text.setPadding(0, Math.round(16 * c.getResources().getDisplayMetrics().density), 0, 0);
        addView(text, new LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT));
        if (a != null) {
            android.content.res.TypedArray t = c.obtainStyledAttributes(a, new int[]{android.R.attr.text});
            CharSequence s = t.getText(0);
            if (s != null) text.setText(s);
            t.recycle();
        }
    }

    public void setText(CharSequence s) { text.setText(s); }
}

CF_EOF_16
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/detail/ChapterListAdapter.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/detail/ChapterListAdapter.java' <<'CF_EOF_17'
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
        h.date.setText(c.date > 0 ? FMT.format(new Date(c.date)) : "");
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
                && a.number == b.number && a.date == b.date && a.lastPageRead == b.lastPageRead
                && java.util.Objects.equals(a.title, b.title); }
    };
}

CF_EOF_17
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailFragment.java' <<'CF_EOF_18'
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
            binding.libraryBtn.setText(m.inLibrary ? "✓ In Library" : "Add to Library");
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

CF_EOF_18
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/downloads/DownloadsFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/downloads/DownloadsFragment.java' <<'CF_EOF_19'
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

CF_EOF_19
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/PageAdapter.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/PageAdapter.java' <<'CF_EOF_20'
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

        if (!com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.image.getContext()).isDoubleTapZoom())
            h.image.setOnDoubleTapListener(new android.view.GestureDetector.SimpleOnGestureListener() {
                @Override public boolean onDoubleTap(android.view.MotionEvent e) { return true; }
            });
        // PhotoView swallows touches, so taps have to come from it (a parent touch listener never sees them)
        h.image.setOnViewTapListener((v, x, y) -> {
            if (tapListener != null && v.getWidth() > 0 && v.getHeight() > 0)
                tapListener.onTap(x / v.getWidth(), y / v.getHeight());
        });
        h.error.setOnClickListener(v -> onBindViewHolder(h, h.getBindingAdapterPosition() >= 0 ? h.getBindingAdapterPosition() : pos));

        com.bumptech.glide.RequestBuilder<android.graphics.drawable.Drawable> rb = Glide.with(h.image.getContext())
            .load(GlideManager.target(page.getLoadPath(), page.referer))
            .diskCacheStrategy(DiskCacheStrategy.ALL);
        // full resolution for zooming (default Glide would shrink the page to the view size and look soft)
        rb = rb.override(3200, 3200).downsample(com.bumptech.glide.load.resource.bitmap.DownsampleStrategy.AT_LEAST);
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

CF_EOF_20
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/WebtoonAdapter.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/reader/WebtoonAdapter.java' <<'CF_EOF_21'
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
        int w2 = h.image.getResources().getDisplayMetrics().widthPixels * 2;   // 2x screen width = crisp, still bounded
        rb = rb.override(w2, 30000).downsample(com.bumptech.glide.load.resource.bitmap.DownsampleStrategy.AT_LEAST);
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

CF_EOF_21
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsAppearanceFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsAppearanceFragment.java' <<'CF_EOF_22'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;

public class SettingsAppearanceFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Appearance"; }

    private void restyle() { if (getActivity() != null) getActivity().recreate(); }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout theme = SettingsKit.section(ctx, c, "Theme");
        SettingsKit.choice(ctx, theme, "Light / dark", R.drawable.ic_palette,
            new String[]{"Follow system", "Light", "Dark"}, new String[]{"system", "light", "dark"},
            p::getThemeMode, v -> { p.setThemeMode(v); ThemeHelper.applyNightMode(ctx); }, null);
        SettingsKit.toggle(ctx, theme, "AMOLED black", "Pure black backgrounds in dark mode", p.isAmoled(), v -> { p.setAmoled(v); restyle(); });

        LinearLayout acc = SettingsKit.section(ctx, c, "Accent colours");
        String[] styleLabels = ThemeHelper.isMaterialYouAvailable()
            ? new String[]{"Single colour", "Dual shift (two colours)", "Material You (wallpaper)"}
            : new String[]{"Single colour", "Dual shift (two colours)"};
        String[] styleValues = ThemeHelper.isMaterialYouAvailable()
            ? new String[]{"solid", "dual", "material-you"} : new String[]{"solid", "dual"};
        SettingsKit.choice(ctx, acc, "Accent style", styleLabels, styleValues, p::getAccentStyle, p::setAccentStyle, this::restyle);
        if (!"material-you".equals(p.getAccentStyle())) {
            SettingsKit.swatches(ctx, acc, "Primary colour", ThemeHelper.ACCENTS, p::getAccent, p::setAccent, this::restyle);
            if ("dual".equals(p.getAccentStyle())) {
                SettingsKit.swatches(ctx, acc, "Second colour", ThemeHelper.ACCENTS, p::getAccent2, p::setAccent2, this::restyle);
                SettingsKit.toggle(ctx, acc, "Shift animation", "The two colours slowly trade places on headers", p.isShiftAnim(), p::setShiftAnim);
            }
        } else {
            SettingsKit.action(ctx, acc, "Colours follow your wallpaper", "Material You is on", null);
        }

        LinearLayout cards = SettingsKit.section(ctx, c, "Cards");
        final Runnable[] refresh = { () -> { } };
        Runnable fire = () -> refresh[0].run();
        refresh[0] = addCardPreview(ctx, cards, p);
        SettingsKit.slider(ctx, cards, "Cover corner radius", 0, 28, 2, p::getCoverRadius, v -> { p.setCoverRadius(v); fire.run(); }, " dp");
        SettingsKit.toggle(ctx, cards, "Title on cover", "Show the title over the cover in grid view", p.isTitleOverlay(), v -> { p.setTitleOverlay(v); fire.run(); });
        SettingsKit.toggle(ctx, cards, "Unread badge", "Number of unread chapters", p.isShowUnread(), v -> { p.setShowUnread(v); fire.run(); });
        SettingsKit.toggle(ctx, cards, "Source badge", "Show how many sources carry a title", p.isShowSourceBadge(), v -> { p.setShowSourceBadge(v); fire.run(); });
        SettingsKit.toggle(ctx, cards, "Type badge", "Manga / gallery / novel label", p.isShowTypeBadge(), v -> { p.setShowTypeBadge(v); fire.run(); });
    }

    /** Live preview: the real card layout with sample data; the returned Runnable re-reads the preferences. */
    private static Runnable addCardPreview(android.content.Context ctx, LinearLayout parent, AppPreferences p) {
        android.widget.FrameLayout box = new android.widget.FrameLayout(ctx);
        int pad = SettingsKit.dp(ctx, 12);
        box.setPadding(pad, pad, pad, pad);
        android.view.View card = android.view.LayoutInflater.from(ctx).inflate(R.layout.item_manga_card, box, false);
        android.widget.FrameLayout.LayoutParams lp = new android.widget.FrameLayout.LayoutParams(SettingsKit.dp(ctx, 130), android.view.ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.gravity = android.view.Gravity.CENTER_HORIZONTAL;
        box.addView(card, lp);
        parent.addView(box);
        android.widget.TextView title = card.findViewById(R.id.manga_title);
        android.widget.TextView unread = card.findViewById(R.id.manga_unread_badge);
        android.widget.TextView src = card.findViewById(R.id.manga_source_badge);
        android.widget.TextView type = card.findViewById(R.id.manga_type_badge);
        android.widget.ImageView cover = card.findViewById(R.id.manga_cover);
        title.setText("Sample Title Goes Here");
        unread.setText("12"); src.setText("3 sources"); type.setText("Manga");
        cover.setImageResource(R.drawable.ic_manga_placeholder);
        cover.setScaleType(android.widget.ImageView.ScaleType.CENTER);
        card.setClickable(false);
        Runnable r = () -> {
            ((com.google.android.material.card.MaterialCardView) card).setRadius(SettingsKit.dp(ctx, p.getCoverRadius()));
            card.findViewById(R.id.manga_title_bar).setVisibility(p.isTitleOverlay() ? android.view.View.VISIBLE : android.view.View.GONE);
            unread.setVisibility(p.isShowUnread() ? android.view.View.VISIBLE : android.view.View.GONE);
            src.setVisibility(p.isShowSourceBadge() ? android.view.View.VISIBLE : android.view.View.GONE);
            type.setVisibility(p.isShowTypeBadge() ? android.view.View.VISIBLE : android.view.View.GONE);
        };
        r.run();
        return r;
    }
}

CF_EOF_22
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsDataFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsDataFragment.java' <<'CF_EOF_23'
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
        SettingsKit.choice(ctx, cache, "Image cache size", new String[]{"256 MB", "512 MB", "1 GB", "2 GB"},
            new String[]{"256", "512", "1024", "2048"}, () -> String.valueOf(p0(ctx).getImageCacheMb()),
            v -> p0(ctx).setImageCacheMb(Integer.parseInt(v)),
            () -> ToastManager.show(ctx, "Restart the app to apply the new cache size"));
        SettingsKit.action(ctx, cache, "Clear image cache", "Frees space used by cached covers and pages", v ->
            new Thread(() -> {
                com.bumptech.glide.Glide.get(ctx).clearDiskCache();
                if (getActivity() != null) getActivity().runOnUiThread(() -> {
                    com.bumptech.glide.Glide.get(ctx).clearMemory();
                    ToastManager.show(ctx, "Image cache cleared");
                });
            }).start());
    }

    private static com.fountainpdl.comifountain.preference.AppPreferences p0(android.content.Context c) {
        return com.fountainpdl.comifountain.preference.AppPreferences.getInstance(c);
    }
}

CF_EOF_23
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsDownloadsFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsDownloadsFragment.java' <<'CF_EOF_24'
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
            new String[]{"Original — saved exactly as the source serves it", "Data saver — re-compressed, smaller files"},
            new String[]{"original", "saver"},
            p::getDownloadQuality, p::setDownloadQuality, null);
        LinearLayout b = SettingsKit.section(ctx, c, "Behaviour");
        SettingsKit.toggle(ctx, b, "Delete after reading", "Remove a downloaded chapter once it is marked read", p.isAutoDeleteRead(), p::setAutoDeleteRead);
        SettingsKit.toggle(ctx, b, "Wi-Fi only", "Only download on unmetered connections", p.isWifiOnly(), p::setWifiOnly);
    }
}

CF_EOF_24
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsFragment.java' <<'CF_EOF_25'
package com.fountainpdl.comifountain.ui.settings;

import android.animation.ValueAnimator;
import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.databinding.FragmentSettingsBinding;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;

public class SettingsFragment extends Fragment {
    private FragmentSettingsBinding binding;
    private ValueAnimator shift;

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
        int pad = SettingsKit.dp(c, 16);

        // hero card: brand icon + name on the two-colour accent (it slowly shifts when "dual" style is on)
        LinearLayout hero = new LinearLayout(c);
        hero.setOrientation(LinearLayout.HORIZONTAL);
        hero.setGravity(Gravity.CENTER_VERTICAL);
        hero.setPadding(pad, pad, pad, pad);
        ImageView logo = new ImageView(c);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setScaleType(ImageView.ScaleType.FIT_CENTER);
        int sz = SettingsKit.dp(c, 56);
        hero.addView(logo, new LinearLayout.LayoutParams(sz, sz));
        LinearLayout col = new LinearLayout(c);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(pad, 0, 0, 0);
        TextView t = new TextView(c);
        t.setText("ComiFountain"); t.setTextSize(22); t.setTypeface(t.getTypeface(), android.graphics.Typeface.BOLD);
        t.setTextColor(c.getColor(R.color.cf_on_scrim));
        TextView sub = new TextView(c);
        sub.setText("Settings"); sub.setTextSize(14);
        sub.setTextColor(c.getColor(R.color.cf_on_scrim_dim));
        col.addView(t); col.addView(sub);
        hero.addView(col);
        LinearLayout.LayoutParams hp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        hp.setMargins(pad, pad, pad, 0);
        root.addView(hero, hp);
        shift = ThemeHelper.dualShift(hero);

        LinearLayout look = SettingsKit.section(c, root, "Customize");
        SettingsKit.action(c, look, "Appearance", "Theme, accent colours, Material You", R.drawable.ic_palette, x -> open(new SettingsAppearanceFragment(), "s_appearance"));
        SettingsKit.action(c, look, "Library", "Layout, cards, badges, updates, 18+", R.drawable.ic_library, x -> open(new SettingsLibraryFragment(), "s_library"));
        SettingsKit.action(c, look, "Reader", "Reading mode, display, gestures", R.drawable.ic_reader, x -> open(new SettingsReaderFragment(), "s_reader"));
        SettingsKit.action(c, look, "General", "Start screen, navigation bar", R.drawable.ic_tune, x -> open(new SettingsGeneralFragment(), "s_general"));

        LinearLayout data = SettingsKit.section(c, root, "Data");
        SettingsKit.action(c, data, "Downloads", "Queue and downloaded chapters", R.drawable.ic_cloud_download, x -> open(new DownloadsFragment(), "downloads"));
        SettingsKit.action(c, data, "Download settings", "Quality, Wi-Fi only, auto-delete", R.drawable.ic_download, x -> open(new SettingsDownloadsFragment(), "s_downloads"));
        SettingsKit.action(c, data, "History", "Everything you've read", R.drawable.ic_history, x -> open(new com.fountainpdl.comifountain.ui.history.HistoryFragment(), "history"));
        SettingsKit.action(c, data, "Data and storage", "Backup, restore, clear cache", R.drawable.ic_storage, x -> open(new SettingsDataFragment(), "s_data"));

        LinearLayout about = SettingsKit.section(c, root, "About");
        SettingsKit.action(c, about, "About ComiFountain", "Version, credits, crash log", R.drawable.ic_info, x -> open(new SettingsAboutFragment(), "s_about"));
    }

    private void open(Fragment target, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(target, tag);
    }

    @Override public void onDestroyView() {
        if (shift != null) { shift.cancel(); shift = null; }
        super.onDestroyView(); binding = null;
    }
}

CF_EOF_25
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsGeneralFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsGeneralFragment.java' <<'CF_EOF_26'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsGeneralFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "General"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);
        LinearLayout nav = SettingsKit.section(ctx, c, "Navigation");
        SettingsKit.choice(ctx, nav, "Start screen", new String[]{"Library", "Recents", "Search", "Sources"},
            new String[]{"library", "updates", "search", "sources"}, p::getStartTab, p::setStartTab, null);
        SettingsKit.choice(ctx, nav, "Bottom bar labels", new String[]{"Always", "Selected only", "Never"},
            new String[]{"labeled", "selected", "unlabeled"}, p::getNavLabels, p::setNavLabels,
            () -> { if (getActivity() != null) getActivity().recreate(); });
        SettingsKit.toggle(ctx, nav, "Confirm before exiting", "Ask when pressing back on the first screen", p.isConfirmExit(), p::setConfirmExit);
        LinearLayout look = SettingsKit.section(ctx, c, "Text");
        SettingsKit.choice(ctx, look, "Text size", new String[]{"Small (85%)", "Default", "Large (115%)", "Extra large (130%)"},
            new String[]{"85", "100", "115", "130"}, () -> String.valueOf(p.getFontScale()),
            v -> p.setFontScale(Integer.parseInt(v)), () -> { if (getActivity() != null) getActivity().recreate(); });
        LinearLayout upd = SettingsKit.section(ctx, c, "Recents");
        SettingsKit.toggle(ctx, upd, "Only unread in Updates", "Hide chapters you have already read", p.isUpdatesOnlyUnread(), p::setUpdatesOnlyUnread);
    }
}

CF_EOF_26
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsLibraryFragment.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsLibraryFragment.java' <<'CF_EOF_27'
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
        SettingsKit.choice(ctx, display, "Sort by", new String[]{"Recently read", "Title (A–Z)", "Unread count", "Recently added"},
            new String[]{"recent", "title", "unread", "added"}, p::getLibSort, p::setLibSort, null);
        SettingsKit.choice(ctx, display, "Grid columns", new String[]{"2", "3", "4", "5", "6"}, new String[]{"2", "3", "4", "5", "6"},
            () -> String.valueOf(p.getLibraryCols()), v -> p.setLibraryCols(Integer.parseInt(v)), null);
        SettingsKit.toggle(ctx, display, "Compact cards", null, p.isLibCompact(), p::setLibCompact);
        SettingsKit.toggle(ctx, display, "Unread badge", null, p.isShowUnread(), p::setShowUnread);
        SettingsKit.toggle(ctx, display, "Downloaded badge", null, p.isShowDownloaded(), p::setShowDownloaded);

        LinearLayout ch = SettingsKit.section(ctx, c, "Chapter list");
        String[] acts = {"Nothing", "Mark read / unread", "Bookmark", "Download"};
        String[] vals = {"none", "read", "bookmark", "download"};
        SettingsKit.choice(ctx, ch, "Swipe left", acts, vals, p::getSwipeLeft, p::setSwipeLeft, null);
        SettingsKit.choice(ctx, ch, "Swipe right", acts, vals, p::getSwipeRight, p::setSwipeRight, null);
        SettingsKit.choice(ctx, ch, "Press and hold", new String[]{"Chapter options menu", "Choose source"}, new String[]{"menu", "source"},
            p::getChapterLongPress, p::setChapterLongPress, null);
        SettingsKit.toggle(ctx, ch, "Hide read chapters", null, p.isHideReadChapters(), p::setHideReadChapters);
        SettingsKit.toggle(ctx, ch, "Oldest first", "Sort the chapter list from chapter 1 up", p.isChapterAscending(), p::setChapterAscending);

        LinearLayout upd = SettingsKit.section(ctx, c, "Updates");
        SettingsKit.toggle(ctx, upd, "Auto-update library", "Check for new chapters when the app opens", p.isAutoUpdate(), p::setAutoUpdate);
        SettingsKit.choice(ctx, upd, "Update interval", new String[]{"6 hours", "12 hours", "24 hours", "48 hours"},
            new String[]{"6", "12", "24", "48"},
            () -> String.valueOf(p.getUpdateInterval()), v -> p.setUpdateInterval(Integer.parseInt(v)), null);

        LinearLayout content = SettingsKit.section(ctx, c, "Content");
        SettingsKit.toggle(ctx, content, "Show 18+ content", "Adult manga, galleries and sources", p.isShow18Plus(), p::setShow18Plus);
    }
}

CF_EOF_27
mkdir -p "$(dirname 'app/src/main/java/com/fountainpdl/comifountain/util/CrashLog.java')"
cat > 'app/src/main/java/com/fountainpdl/comifountain/util/CrashLog.java' <<'CF_EOF_28'
package com.fountainpdl.comifountain.util;

import android.content.Context;
import java.io.*;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/**
 * Writes the stack trace of an uncaught exception to a file before the process dies, so a crash can be read
 * (Settings > About > Crash log) and shared even though there is no Android Studio / logcat.
 */
public final class CrashLog {
    private CrashLog() {}
    private static final String FILE = "last_crash.txt";

    public static void install(Context ctx) {
        final Context app = ctx.getApplicationContext();
        final Thread.UncaughtExceptionHandler prev = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((t, e) -> {
            try {
                StringWriter sw = new StringWriter();
                PrintWriter pw = new PrintWriter(sw);
                pw.println(new SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(new Date()) + "  thread=" + t.getName());
                pw.println("Android " + android.os.Build.VERSION.RELEASE + " / " + android.os.Build.MODEL);
                e.printStackTrace(pw);
                pw.flush();
                try (FileWriter fw = new FileWriter(new File(app.getFilesDir(), FILE), false)) { fw.write(sw.toString()); }
            } catch (Throwable ignored) { }
            // A crash on a BACKGROUND thread (a source parser, a download, a sync) is logged and that thread simply ends;
            // only a crash on the UI thread takes the app down.
            if (t == android.os.Looper.getMainLooper().getThread() && prev != null) prev.uncaughtException(t, e);
        });
    }

    public static String read(Context ctx) {
        File f = new File(ctx.getFilesDir(), FILE);
        if (!f.exists()) return null;
        try (BufferedReader r = new BufferedReader(new FileReader(f))) {
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = r.readLine()) != null) sb.append(l).append('\n');
            return sb.toString();
        } catch (IOException e) { return null; }
    }

    public static void clear(Context ctx) { new File(ctx.getFilesDir(), FILE).delete(); }
}

CF_EOF_28
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_bookmark.xml')"
cat > 'app/src/main/res/drawable/ic_bookmark.xml' <<'CF_EOF_29'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M17,3H7c-1.1,0 -1.99,0.9 -1.99,2L5,21l7,-3 7,3V5c0,-1.1 -0.9,-2 -2,-2z"/>
</vector>

CF_EOF_29
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_grid_view.xml')"
cat > 'app/src/main/res/drawable/ic_grid_view.xml' <<'CF_EOF_30'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M3,3v8h8V3H3zM9,9H5V5h4V9zM3,13v8h8v-8H3zM9,19H5v-4h4V19zM13,3v8h8V3H13zM19,9h-4V5h4V9zM13,13v8h8v-8H13zM19,19h-4v-4h4V19z"/>
</vector>

CF_EOF_30
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_library.xml')"
cat > 'app/src/main/res/drawable/ic_library.xml' <<'CF_EOF_31'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M4,6H2v14c0,1.1 0.9,2 2,2h14v-2H4V6zM20,2H8c-1.1,0 -2,0.9 -2,2v12c0,1.1 0.9,2 2,2h12c1.1,0 2,-0.9 2,-2V4c0,-1.1 -0.9,-2 -2,-2zM20,12l-2.5,-1.5L15,12V4h5v8z"/>
</vector>

CF_EOF_31
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_refresh.xml')"
cat > 'app/src/main/res/drawable/ic_refresh.xml' <<'CF_EOF_32'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M17.65,6.35C16.2,4.9 14.21,4 12,4c-4.42,0 -7.99,3.58 -7.99,8s3.57,8 7.99,8c3.73,0 6.84,-2.55 7.73,-6h-2.08c-0.82,2.33 -3.04,4 -5.65,4 -3.31,0 -6,-2.69 -6,-6s2.69,-6 6,-6c1.66,0 3.14,0.69 4.22,1.78L13,11h7V4l-2.35,2.35z"/>
</vector>

CF_EOF_32
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_settings.xml')"
cat > 'app/src/main/res/drawable/ic_settings.xml' <<'CF_EOF_33'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M19.14,12.94c0.04,-0.3 0.06,-0.61 0.06,-0.94c0,-0.32 -0.02,-0.64 -0.07,-0.94l2.03,-1.58c0.18,-0.14 0.23,-0.41 0.12,-0.61l-1.92,-3.32c-0.12,-0.22 -0.37,-0.29 -0.59,-0.22l-2.39,0.96c-0.5,-0.38 -1.03,-0.7 -1.62,-0.94L14.4,2.81c-0.04,-0.24 -0.24,-0.41 -0.48,-0.41h-3.84c-0.24,0 -0.43,0.17 -0.47,0.41L9.25,5.35C8.66,5.59 8.12,5.92 7.63,6.29L5.24,5.33c-0.22,-0.08 -0.47,0 -0.59,0.22L2.74,8.87C2.62,9.08 2.66,9.34 2.86,9.48l2.03,1.58C4.84,11.36 4.8,11.69 4.8,12s0.02,0.64 0.07,0.94l-2.03,1.58c-0.18,0.14 -0.23,0.41 -0.12,0.61l1.92,3.32c0.12,0.22 0.37,0.29 0.59,0.22l2.39,-0.96c0.5,0.38 1.03,0.7 1.62,0.94l0.36,2.54c0.05,0.24 0.24,0.41 0.48,0.41h3.84c0.24,0 0.44,-0.17 0.47,-0.41l0.36,-2.54c0.59,-0.24 1.13,-0.56 1.62,-0.94l2.39,0.96c0.22,0.08 0.47,0 0.59,-0.22l1.92,-3.32c0.12,-0.22 0.07,-0.47 -0.12,-0.61L19.14,12.94zM12,15.6c-1.98,0 -3.6,-1.62 -3.6,-3.6s1.62,-3.6 3.6,-3.6s3.6,1.62 3.6,3.6S13.98,15.6 12,15.6z"/>
</vector>

CF_EOF_33
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_sources.xml')"
cat > 'app/src/main/res/drawable/ic_sources.xml' <<'CF_EOF_34'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M12,10.9c-0.61,0 -1.1,0.49 -1.1,1.1s0.49,1.1 1.1,1.1c0.61,0 1.1,-0.49 1.1,-1.1s-0.49,-1.1 -1.1,-1.1zM12,2C6.48,2 2,6.48 2,12s4.48,10 10,10 10,-4.48 10,-10S17.52,2 12,2zM14.19,14.19L6,18l3.81,-8.19L18,6l-3.81,8.19z"/>
</vector>

CF_EOF_34
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_swap.xml')"
cat > 'app/src/main/res/drawable/ic_swap.xml' <<'CF_EOF_35'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M6.99,11L3,15l3.99,4v-3H14v-2H6.99v-3zM21,9l-3.99,-4v3H10v2h7.01v3L21,9z"/>
</vector>

CF_EOF_35
mkdir -p "$(dirname 'app/src/main/res/drawable/ic_view_list.xml')"
cat > 'app/src/main/res/drawable/ic_view_list.xml' <<'CF_EOF_36'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface"
        android:pathData="M3,14h4v-4H3V14zM3,19h4v-4H3V19zM3,9h4V5H3V9zM8,14h13v-4H8V14zM8,19h13v-4H8V19zM8,5v4h13V5H8z"/>
</vector>

CF_EOF_36
mkdir -p "$(dirname 'app/src/main/res/layout/fragment_library.xml')"
cat > 'app/src/main/res/layout/fragment_library.xml' <<'CF_EOF_37'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <!-- Header -->
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
        android:orientation="horizontal" android:gravity="center_vertical"
        android:padding="12dp">
        <ImageView android:layout_width="44dp" android:layout_height="32dp"
            android:src="@drawable/cf_logo" android:contentDescription="ComiFountain"/>
        <TextView android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:text="Library" android:paddingStart="8dp"
            android:textSize="24sp" android:textStyle="bold" android:textColor="?attr/colorOnSurface"/>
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

CF_EOF_37
mkdir -p "$(dirname 'app/src/main/res/layout/fragment_reader.xml')"
cat > 'app/src/main/res/layout/fragment_reader.xml' <<'CF_EOF_38'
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

    <!-- TOP BAR -->
    <LinearLayout android:id="@+id/reader_top_bar"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="top" android:orientation="horizontal"
        android:gravity="center_vertical"
        android:paddingHorizontal="12dp" android:paddingTop="12dp"
        android:paddingBottom="8dp" android:visibility="gone">

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_back_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:src="@drawable/ic_back"
            app:fabSize="mini" app:backgroundTint="@color/cf_scrim_strong" app:tint="@color/cf_on_scrim"
            android:contentDescription="Back"/>

        <!-- Tappable chapter pill -->
        <LinearLayout android:id="@+id/reader_chapter_pill"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:layout_marginHorizontal="8dp"
            android:orientation="vertical" android:gravity="center"
            android:background="@drawable/bg_reader_pill"
            android:paddingHorizontal="14dp" android:paddingVertical="8dp"
            android:clickable="true" android:focusable="true">
            <TextView android:id="@+id/reader_chapter_title"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:text="Chapter" android:textColor="@color/cf_on_scrim"
                android:textSize="14sp" android:textStyle="bold"
                android:gravity="center" android:singleLine="true" android:ellipsize="end"/>
            <TextView android:id="@+id/reader_chapter_subtitle"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:text="Page 1 of 1" android:textColor="@color/cf_on_scrim_dim"
                android:textSize="11sp" android:gravity="center"/>
        </LinearLayout>

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_source_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:layout_marginEnd="8dp"
            android:src="@drawable/ic_swap"
            app:fabSize="mini" app:backgroundTint="@color/cf_scrim_strong" app:tint="@color/cf_on_scrim"
            android:contentDescription="Switch source" android:tooltipText="Switch source"/>

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_settings_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:src="@drawable/ic_settings"
            app:fabSize="mini" app:backgroundTint="@color/cf_scrim_strong" app:tint="@color/cf_on_scrim"
            android:contentDescription="Reader settings" android:tooltipText="Reader settings"/>

    </LinearLayout>

    <!-- BOTTOM BAR -->
    <LinearLayout android:id="@+id/reader_bottom_bar"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="bottom" android:orientation="horizontal"
        android:gravity="center_vertical" android:background="@color/cf_scrim_strong"
        android:paddingHorizontal="12dp" android:paddingVertical="10dp"
        android:visibility="gone">

        <TextView android:id="@+id/reader_prev_chapter"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="‹‹" android:textColor="@color/cf_on_scrim" android:textSize="20sp"
            android:padding="8dp" android:clickable="true" android:focusable="true"
            android:contentDescription="Previous chapter"/>

        <TextView android:id="@+id/page_indicator"
            android:layout_width="52dp" android:layout_height="wrap_content"
            android:textColor="@color/cf_on_scrim" android:textSize="12sp" android:gravity="center"/>

        <com.google.android.material.slider.Slider
            android:id="@+id/page_slider"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:valueFrom="0" android:valueTo="1"
            android:stepSize="1" app:thumbColor="?attr/colorPrimary"
            app:trackColorActive="?attr/colorPrimary"/>

        <TextView android:id="@+id/reader_next_chapter"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="››" android:textColor="@color/cf_on_scrim" android:textSize="20sp"
            android:padding="8dp" android:clickable="true" android:focusable="true"
            android:contentDescription="Next chapter"/>

    </LinearLayout>
</FrameLayout>

CF_EOF_38
mkdir -p "$(dirname 'app/src/main/res/layout/fragment_recents.xml')"
cat > 'app/src/main/res/layout/fragment_recents.xml' <<'CF_EOF_39'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <LinearLayout android:layout_width="match_parent" android:layout_height="64dp"
        android:orientation="horizontal" android:gravity="center_vertical" android:paddingHorizontal="16dp">
        <ImageView android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/cf_logo" android:contentDescription="ComiFountain"/>
        <TextView android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="Recents" android:textSize="22sp" android:textStyle="bold"
            android:paddingStart="12dp" android:textColor="?attr/colorOnSurface"/>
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

CF_EOF_39
mkdir -p "$(dirname 'app/src/main/res/layout/fragment_search.xml')"
cat > 'app/src/main/res/layout/fragment_search.xml' <<'CF_EOF_40'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android" xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
        android:orientation="horizontal" android:gravity="center_vertical" android:padding="8dp">
        <ImageView android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/cf_logo" android:contentDescription="ComiFountain"/>
        <androidx.appcompat.widget.SearchView
            android:id="@+id/search_view"
            android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            app:queryHint="Search every source at once" xmlns:app="http://schemas.android.com/apk/res-auto"
            app:iconifiedByDefault="false"/>
    </LinearLayout>

    <HorizontalScrollView android:layout_width="match_parent" android:layout_height="wrap_content"
        android:scrollbars="none">
        <com.google.android.material.chip.ChipGroup
            android:id="@+id/type_chips"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:paddingHorizontal="8dp" app:singleSelection="true" app:selectionRequired="true"
            xmlns:app="http://schemas.android.com/apk/res-auto">
            <com.google.android.material.chip.Chip android:id="@+id/chip_all" style="@style/Widget.Material3.Chip.Filter"
                android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="All" android:checked="true"/>
            <com.google.android.material.chip.Chip android:id="@+id/chip_manga" style="@style/Widget.Material3.Chip.Filter"
                android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Manga"/>
            <com.google.android.material.chip.Chip android:id="@+id/chip_gallery" style="@style/Widget.Material3.Chip.Filter"
                android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Galleries" android:visibility="gone"/>
            <com.google.android.material.chip.Chip android:id="@+id/chip_novel" style="@style/Widget.Material3.Chip.Filter"
                android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Novels"/>
        </com.google.android.material.chip.ChipGroup>
    </HorizontalScrollView>

    <ProgressBar android:id="@+id/progress_bar"
        android:layout_width="match_parent" android:layout_height="4dp"
        android:indeterminate="true" android:visibility="gone"
        style="@style/Widget.Material3.LinearProgressIndicator"/>

    <TextView android:id="@+id/status_line"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:paddingHorizontal="12dp" android:paddingVertical="4dp"
        android:textSize="12sp" android:alpha="0.6"/>

    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/search_recycler"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1" android:padding="8dp" android:clipToPadding="false"/>

    <com.fountainpdl.comifountain.ui.common.EmptyStateView android:id="@+id/empty_search"
        android:tag="icon" android:text="No results found"
        android:layout_width="match_parent" android:layout_height="wrap_content" android:visibility="gone"/>
</LinearLayout>

CF_EOF_40
mkdir -p "$(dirname 'app/src/main/res/layout/item_chapter.xml')"
cat > 'app/src/main/res/layout/item_chapter.xml' <<'CF_EOF_41'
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
                android:src="@drawable/ic_bookmark" android:visibility="gone"
                android:layout_marginEnd="4dp"/>
            <ImageView android:id="@+id/chapter_download_icon"
                android:layout_width="16dp" android:layout_height="16dp"
                android:src="@drawable/ic_download_done" android:visibility="gone"/>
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

CF_EOF_41
mkdir -p "$(dirname 'app/src/main/res/layout/item_reader_page.xml')"
cat > 'app/src/main/res/layout/item_reader_page.xml' <<'CF_EOF_42'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="#000">

    <com.github.chrisbanes.photoview.PhotoView
        android:id="@+id/page_image"
        android:layout_width="match_parent" android:layout_height="match_parent"
        android:scaleType="fitCenter"/>

    <ProgressBar android:id="@+id/page_progress"
        android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:layout_gravity="center"/>

    <ImageView android:id="@+id/page_error"
        android:layout_width="48dp" android:layout_height="48dp"
        android:layout_gravity="center" android:src="@drawable/ic_manga_placeholder"
        android:alpha="0.5" android:visibility="gone"/>

</FrameLayout>

CF_EOF_42
mkdir -p "$(dirname 'app/src/main/res/layout/item_webtoon_page.xml')"
cat > 'app/src/main/res/layout/item_webtoon_page.xml' <<'CF_EOF_43'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="wrap_content"
    android:background="#000">

    <ImageView android:id="@+id/webtoon_image"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:adjustViewBounds="true"/>

    <ProgressBar android:id="@+id/webtoon_progress"
        android:layout_width="48dp" android:layout_height="48dp"
        android:layout_gravity="center" android:layout_marginVertical="24dp"/>

    <ImageView android:id="@+id/webtoon_error"
        android:layout_width="48dp" android:layout_height="48dp"
        android:layout_gravity="center" android:src="@drawable/ic_manga_placeholder"
        android:alpha="0.4" android:visibility="gone"/>

</FrameLayout>

CF_EOF_43
echo "Applied round 4 ($i files)"
