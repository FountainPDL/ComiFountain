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
        final List<Result> groups = new ArrayList<>();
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
                    snapshot = sorted(groups);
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

    /** Adds one source's answers to the groups: same work (same type + matching title) -> same group. */
    static void merge(List<Result> groups, Source source, List<Manga> found, String query) {
        String type = ContentType.normalize(source.getContentType());
        boolean heuristic = source.getId().startsWith("gen_");   // generic parsers also pick up sidebar links: keep only relevant ones
        for (Manga m : found) {
            if (m == null || m.title == null || m.title.trim().isEmpty()) continue;
            if (heuristic && !query.isEmpty() && !relevant(query, m.title)) continue;
            Result target = null;
            for (Result g : groups) {
                if (g.contentType.equals(type) && TitleMatcher.sameTitle(g.title, m.title)) { target = g; break; }
            }
            if (target == null) {
                target = new Result();
                target.title = m.title.trim();
                target.contentType = type;
                groups.add(target);
            }
            if (target.hasSource(source.getId())) continue; // a source listing the same work twice
            if (target.cover == null && m.cover != null) target.cover = m.cover;
            SourceHit hit = SourceHit.from(m);
            if (hit.sourceId == null) hit.sourceId = source.getId();
            if (hit.sourceName == null) hit.sourceName = source.getName();
            target.hits.add(hit);
            target.score = Math.max(target.score, query.isEmpty() ? 0 : TitleMatcher.similarity(query, m.title));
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
        List<Result> copy = new ArrayList<>(groups);
        Collections.sort(copy, (a, b) -> {
            int byScore = Double.compare(b.score, a.score);
            if (Math.abs(a.score - b.score) > 0.05) return byScore;
            return Integer.compare(b.hits.size(), a.hits.size());
        });
        return copy;
    }
}
