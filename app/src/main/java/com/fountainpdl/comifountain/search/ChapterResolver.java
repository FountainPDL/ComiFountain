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
        if (com.fountainpdl.comifountain.preference.AppPreferences.getInstance(ctx).isDownloadedOnly())
            throw new Exception("Downloaded only mode is on (More tab). This chapter is not downloaded.");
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
