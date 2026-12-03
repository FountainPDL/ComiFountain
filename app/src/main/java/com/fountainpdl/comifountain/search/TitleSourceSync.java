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
