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
                        found = cached(s.getId(), q, page);          // same query again within 10 minutes: no network
                        if (found == null) {
                            found = askWithTimeout(s, q, page);
                            remember(s.getId(), q, page, found);
                        }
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

    // ── answer cache: (source, query, page) -> results, 10 minutes, newest 150 entries ──
    private static final long TTL_MS = 10 * 60 * 1000L;
    private static class Cached { final long at = System.currentTimeMillis(); List<Manga> list; }
    private static final Map<String, Cached> ANSWERS = Collections.synchronizedMap(new LinkedHashMap<String, Cached>(64, 0.75f, true) {
        @Override protected boolean removeEldestEntry(Map.Entry<String, Cached> e) { return size() > 150; }
    });
    private static String cacheKey(String src, String q, int page) { return src + "|" + page + "|" + q; }
    private static List<Manga> cached(String src, String q, int page) {
        Cached c = ANSWERS.get(cacheKey(src, q, page));
        if (c == null || System.currentTimeMillis() - c.at > TTL_MS) return null;
        return c.list;
    }
    private static void remember(String src, String q, int page, List<Manga> list) {
        if (list == null || list.isEmpty()) return;      // an empty answer may just be a hiccup: ask again next time
        Cached c = new Cached(); c.list = new ArrayList<>(list);
        ANSWERS.put(cacheKey(src, q, page), c);
    }
    public static void clearCache() { ANSWERS.clear(); }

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

