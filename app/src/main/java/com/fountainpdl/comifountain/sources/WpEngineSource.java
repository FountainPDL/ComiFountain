package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import com.google.gson.JsonArray;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import org.jsoup.select.Elements;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * One class for the many scanlation sites built on the WordPress "Madara" or "MangaThemesia" themes.
 * The engine is detected from the home page on first use, so adding a site is one line in SourceCatalog.
 */
public class WpEngineSource extends BaseHttpSource {

    private enum Engine { MADARA, THEMESIA }

    private static final String ITEMS =
        "div.page-item-detail, div.c-tabs-item__content, div.listupd div.bs div.bsx, div.bs div.bsx";
    private static final String CHAPTERS = "li.wp-manga-chapter, #chapterlist li, .eplister li";
    private static final Pattern TS_READER = Pattern.compile("ts_reader\\.run\\((\\{.*?\\})\\)\\s*;", Pattern.DOTALL);

    private final String mangaPath;
    private volatile Engine engine;

    public WpEngineSource(String id, String name, String baseUrl, boolean nsfw, String mangaPath) {
        super(id, name, baseUrl, "en", nsfw);
        this.mangaPath = mangaPath == null ? "manga" : mangaPath;
    }

    private Engine engine() {
        Engine e = engine;
        if (e != null) return e;
        String html = "";
        try { html = get(baseUrl + "/").toLowerCase(Locale.ROOT); } catch (Exception ignored) { }
        boolean madara   = html.contains("wp-manga") || html.contains("madara");
        boolean themesia = html.contains("themesia") || html.contains("ts_reader") || html.contains("class=\"bsx\"")
                           || html.contains("listupd");
        e = madara ? Engine.MADARA : themesia ? Engine.THEMESIA : Engine.MADARA;
        if (!html.isEmpty()) engine = e; // do not cache a guess made while the site was unreachable
        return e;
    }

    // ── Lists ─────────────────────────────────────────────────────────────────

    @Override public List<Manga> browse(int page) throws Exception {
        String url = engine() == Engine.MADARA
            ? baseUrl + "/" + mangaPath + "/page/" + page + "/?m_orderby=latest"
            : baseUrl + "/" + mangaPath + "/?page=" + page + "&order=update";
        return list(url, page);
    }

    @Override public List<Manga> search(String query, int page) throws Exception {
        String url = engine() == Engine.MADARA
            ? baseUrl + "/page/" + page + "/?s=" + enc(query) + "&post_type=wp-manga"
            : baseUrl + "/page/" + page + "/?s=" + enc(query);
        return list(url, page);
    }

    private List<Manga> list(String url, int page) throws Exception {
        String html;
        try { html = get(url); }
        catch (HttpStatusException e) {
            if (e.code == 404 && page > 1) return new ArrayList<>(); // ran past the last page
            throw e;
        }
        Document doc = Jsoup.parse(html, baseUrl);
        List<Manga> out = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (Element el : doc.select(ITEMS)) {
            Element a = el.selectFirst(".post-title a, h3 a, h5 a, a[href]");
            if (a == null) continue;
            String href = a.absUrl("href").isEmpty() ? abs(a.attr("href")) : a.absUrl("href");
            String title = a.text().trim();
            if (title.isEmpty()) title = a.attr("title").trim();
            if (title.isEmpty()) { Element t = el.selectFirst(".tt, h2, h4"); if (t != null) title = t.text().trim(); }
            if (title.isEmpty() || href.isEmpty()) continue;
            String raw = path(href);
            if (!seen.add(raw)) continue;
            out.add(newManga(raw, title, lazyImage(el.selectFirst("img"))));
        }
        return out;
    }

    // ── Details ───────────────────────────────────────────────────────────────

    @Override public Manga getMangaDetails(String raw) throws Exception {
        Document doc = Jsoup.parse(get(raw), abs(raw));
        Element t = doc.selectFirst(".post-title h1, .post-title h3, h1.entry-title, h1");
        if (t != null) t.select("span").remove();
        String title = t != null ? t.text().trim() : raw;
        Manga m = newManga(raw, title, lazyImage(doc.selectFirst("div.summary_image img, div.thumb img, .infox img")));

        Element desc = doc.selectFirst("div.description-summary div.summary__content, .summary__content, " +
            "div.entry-content[itemprop=description], div.entry-content.entry-content-single, .manga-excerpt");
        m.description = desc != null ? desc.text().trim() : "";

        StringBuilder authors = new StringBuilder();
        for (Element a : doc.select(".author-content a")) { if (authors.length() > 0) authors.append(", "); authors.append(a.text()); }
        if (authors.length() == 0) authors.append(themesiaField(doc, "Author"));
        m.author = authors.toString().trim();

        List<String> genres = new ArrayList<>();
        for (Element g : doc.select("div.genres-content a, span.mgen a, .seriestugenre a")) {
            String s = g.text().trim(); if (!s.isEmpty() && !genres.contains(s)) genres.add(s);
        }
        m.genres = genres;

        String status = "";
        for (Element row : doc.select("div.post-content_item")) {
            Element h = row.selectFirst("h5, .summary-heading");
            if (h != null && h.text().toLowerCase(Locale.ROOT).contains("status")) {
                Element v = row.selectFirst("div.summary-content");
                if (v != null) status = v.text();
            }
        }
        if (status.isEmpty()) status = themesiaField(doc, "Status");
        m.status = statusFrom(status);
        return m;
    }

    private String themesiaField(Document doc, String label) {
        for (Element row : doc.select(".infotable tr, .spe span, .imptdt, .tsinfo .imptdt")) {
            String text = row.text().trim();
            if (text.toLowerCase(Locale.ROOT).startsWith(label.toLowerCase(Locale.ROOT)))
                return text.substring(label.length()).replaceFirst("^[\\s:]+", "").trim();
        }
        return "";
    }

    // ── Chapters ──────────────────────────────────────────────────────────────

    @Override public List<Chapter> getChapterList(String raw) throws Exception {
        String mangaUrl = abs(raw);
        if (!mangaUrl.endsWith("/")) mangaUrl += "/";
        Document page = Jsoup.parse(get(mangaUrl), mangaUrl);
        Elements els = page.select(CHAPTERS);

        if (els.isEmpty() && engine() == Engine.MADARA) {
            Map<String, String> h = new HashMap<>();
            h.put("X-Requested-With", "XMLHttpRequest");
            h.put("Referer", mangaUrl);
            try { els = Jsoup.parse(post(mangaUrl + "ajax/chapters/", null, h), baseUrl).select(CHAPTERS); }
            catch (Exception ignored) { }
            if (els.isEmpty()) { // legacy Madara
                Element holder = page.selectFirst("#manga-chapters-holder");
                Element rating = page.selectFirst("input.rating-post-id");
                String postId = holder != null && !holder.attr("data-id").isEmpty() ? holder.attr("data-id")
                    : rating != null ? rating.attr("value") : "";
                if (!postId.isEmpty()) {
                    Map<String, String> form = new HashMap<>();
                    form.put("action", "manga_get_chapters");
                    form.put("manga", postId);
                    try { els = Jsoup.parse(post(baseUrl + "/wp-admin/admin-ajax.php", form, h), baseUrl).select(CHAPTERS); }
                    catch (Exception ignored) { }
                }
            }
        }

        List<Chapter> out = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        int idx = 0;
        for (Element li : els) {
            Element a = li.selectFirst("a[href]");
            if (a == null) continue;
            String href = a.absUrl("href").isEmpty() ? abs(a.attr("href")) : a.absUrl("href");
            Element num = li.selectFirst(".chapternum");
            String title = (num != null ? num.text() : a.text()).trim();
            if (title.isEmpty()) continue;
            String rawChap = path(href);
            if (!seen.add(rawChap)) continue;
            Element dateEl = li.selectFirst("span.chapter-release-date, .chapterdate");
            float n = chapterNumber(li.hasAttr("data-num") ? "Chapter " + li.attr("data-num") : title);
            out.add(newChapter(raw, rawChap, title, n < 0 ? 0 : n, parseDate(dateEl != null ? dateEl.text() : ""), idx++));
        }
        if (out.isEmpty()) throw new Exception("No chapters found (the site layout may have changed)");
        out.sort((a, b) -> Float.compare(a.number, b.number));
        for (int i = 0; i < out.size(); i++) out.get(i).index = i;
        return out;
    }

    // ── Pages ─────────────────────────────────────────────────────────────────

    @Override public List<Page> getPageList(String mangaRaw, String chapterRaw) throws Exception {
        String url = abs(chapterRaw);
        if (engine() == Engine.MADARA && !url.contains("?")) url += (url.endsWith("/") ? "" : "/") + "?style=list";
        String html = get(url);
        List<Page> pages = new ArrayList<>();

        Matcher m = TS_READER.matcher(html);
        if (m.find()) {
            try {
                JsonObject o = JsonParser.parseString(m.group(1)).getAsJsonObject();
                JsonArray imgs = o.getAsJsonArray("sources").get(0).getAsJsonObject().getAsJsonArray("images");
                for (int i = 0; i < imgs.size(); i++) pages.add(new Page(i, imgs.get(i).getAsString()));
                if (!pages.isEmpty()) return pages;
            } catch (Exception ignored) { }
        }
        Document doc = Jsoup.parse(html, url);
        int idx = 0;
        Set<String> seen = new HashSet<>();
        for (Element img : doc.select("div.page-break img, li.blocks-gallery-item img, .reading-content img, #readerarea img")) {
            String src = lazyImage(img);
            if (src != null && seen.add(src)) pages.add(new Page(idx++, src));
        }
        return pages;
    }
}
