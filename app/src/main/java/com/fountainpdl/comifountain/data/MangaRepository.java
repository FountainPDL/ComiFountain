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

    public LiveData<List<com.fountainpdl.comifountain.data.model.DownloadCount>> observeDownloadCounts() { return chapterDao.observeDownloadCounts(); }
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
