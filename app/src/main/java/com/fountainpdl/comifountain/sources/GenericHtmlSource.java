package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import org.jsoup.select.Elements;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Heuristic engine for sites that are neither Madara nor MangaThemesia. It is driven only by a search URL
 * template: result cards are "links that contain a cover image", chapters are "links that look like chapters",
 * pages are the reader's images (with a script-array fallback). It will not work on every site (JavaScript-rendered
 * pages, Cloudflare challenges, token-protected images); such failures show up as "unavailable" in search.
 * Gallery sites use one chapter per title; novel sites return text from the main content block.
 */
public class GenericHtmlSource extends BaseHttpSource {

    private static final String[] READER_AREAS = {
        "#readerarea img", ".reading-content img", "#chapter-images img", ".chapter-content img", ".page-break img",
        "#images img", ".container-chapter-read img", "#viewer img", ".chapter_content img", "#gallery img",
        ".gallery img", ".thumbs img", "#image-container img", "article img", "main img"};
    private static final String[] TEXT_AREAS = {
        "#chapter-content", ".chapter-content", ".reading-content", ".entry-content", "#mw-content-text", "#content", "article"};
    private static final Pattern IMG_URL = Pattern.compile(
        "https?:\\\\?/\\\\?/[^\"'\\s\\\\]+?\\.(?:jpe?g|png|webp)(?:\\?[^\"'\\s\\\\]*)?", Pattern.CASE_INSENSITIVE);
    private static final String JUNK = "logo|avatar|banner|icon|sprite|loading|placeholder|favicon|button|emoji|ads?/|advert|thumb-?small";

    private final String searchUrl, browseUrl;
    private final boolean singleChapter;

    public GenericHtmlSource(SourceCatalog.Entry e) {
        super(e.id, e.name, e.url, "en", e.nsfw);
        this.contentType = ContentType.normalize(e.type);
        this.searchUrl = e.searchUrl;
        this.browseUrl = e.browseUrl;
        this.singleChapter = e.singleChapter;
    }

    // ── Lists ─────────────────────────────────────────────────────────────────

    @Override public List<Manga> browse(int page) throws Exception {
        if (browseUrl == null) return new ArrayList<>();
        return parseList(get(fill(browseUrl, "", page)));
    }

    @Override public List<Manga> search(String query, int page) throws Exception {
        if (searchUrl == null) return new ArrayList<>();
        return parseList(get(fill(searchUrl, query, page)));
    }

    private String fill(String tpl, String q, int page) {
        return abs(tpl.replace("{q}", enc(q)).replace("{page}", String.valueOf(page)));
    }

    private List<Manga> parseList(String html) {
        Document doc = Jsoup.parse(html, baseUrl + "/");
        List<Manga> out = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (Element a : doc.select("a[href]")) {
            String href = a.attr("href");
            if (!isContentLink(href)) continue;
            Element img = a.selectFirst("img");
            String title = firstNonEmpty(a.attr("title"), img != null ? img.attr("alt") : "", headingNear(a), a.text());
            if (title.isEmpty() || title.length() > 160) continue;
            if (img == null && !hasHeading(a)) continue;          // plain text links are navigation, not result cards
            String p = path(a.absUrl("href").isEmpty() ? href : a.absUrl("href"));
            if (!seen.add(p)) continue;
            out.add(newManga(p, title.trim(), img != null ? lazyImage(img) : null));
        }
        return out;
    }

    private boolean isContentLink(String href) {
        if (href == null || href.isEmpty() || href.startsWith("#") || href.startsWith("javascript") || href.startsWith("mailto")) return false;
        String h = href.toLowerCase(Locale.ROOT);
        if (h.matches(".*(chapter|/chap-|/ch-|episode|/read/|login|register|genre|tag/|category|/page/\\d+/?$|/user|/profile|/bookmark|/contact|/privacy|/dmca|/terms).*")
                && !singleChapter) return false;
        if (h.startsWith("http") && !h.contains(host())) return false;
        String p = h.startsWith("http") ? path(h) : h;
        int depth = 0; for (String seg : p.split("[/?]")) if (!seg.isEmpty()) depth++;
        return depth >= 1 && !p.equals("/");
    }

    private String host() {
        try { return java.net.URI.create(baseUrl).getHost().replaceFirst("^(www|m|ww\\d)\\.", ""); } catch (Exception e) { return baseUrl; }
    }

    private static boolean hasHeading(Element a) { return a.selectFirst("h1,h2,h3,h4,h5,.title,.name") != null; }

    private static String headingNear(Element a) {
        Element h = a.selectFirst("h1,h2,h3,h4,h5,.title,.name");
        if (h == null && a.parent() != null) h = a.parent().selectFirst("h1,h2,h3,h4,h5,.title,.name");
        return h != null ? h.text() : "";
    }

    private static String firstNonEmpty(String... v) {
        for (String s : v) if (s != null && !s.trim().isEmpty()) return s.trim();
        return "";
    }

    // ── Details ───────────────────────────────────────────────────────────────

    @Override public Manga getMangaDetails(String raw) throws Exception {
        Document doc = Jsoup.parse(get(raw), abs(raw));
        String title = firstNonEmpty(meta(doc, "og:title"), doc.select("h1").text(), doc.title());
        String cover = firstNonEmpty(meta(doc, "og:image"));
        Element ci = doc.selectFirst(".summary_image img, .thumb img, .cover img, .poster img, img.cover");
        if (cover.isEmpty() && ci != null) cover = lazyImage(ci);
        Manga m = newManga(raw, title, cover.isEmpty() ? null : cover);
        String desc = firstNonEmpty(doc.select(".summary__content, .description, #description, .desc, .synopsis, [itemprop=description]").text(),
                meta(doc, "og:description"), meta(doc, "description"));
        m.description = desc;
        m.status = statusFrom(doc.text().length() > 6000 ? doc.select(".status, .post-status, .info").text() : doc.text());
        return m;
    }

    private static String meta(Document d, String name) {
        Element e = d.selectFirst("meta[property=" + name + "], meta[name=" + name + "]");
        return e != null ? e.attr("content").trim() : "";
    }

    // ── Chapters ──────────────────────────────────────────────────────────────

    @Override public List<Chapter> getChapterList(String raw) throws Exception {
        List<Chapter> out = new ArrayList<>();
        if (singleChapter) {
            out.add(newChapter(raw, raw, contentType.equals(ContentType.GALLERY) ? "Gallery" : "Read", 1f, 0L, 0));
            return out;
        }
        Document doc = Jsoup.parse(get(raw), abs(raw));
        Set<String> seen = new HashSet<>();
        int i = 0;
        for (Element a : doc.select("a[href]")) {
            String href = a.absUrl("href");
            if (href.isEmpty()) continue;
            String l = href.toLowerCase(Locale.ROOT);
            String text = a.text().trim();
            boolean looks = l.matches(".*(chapter|/chap-|/ch-|/ch/|episode|/read/|/c\\d+).*") || text.toLowerCase(Locale.ROOT).matches("^(chapter|chap|ch\\.?|episode|ep\\.?)\\s*\\d.*");
            if (!looks || !l.contains(host())) continue;
            String p = path(href);
            if (p.equals(path(abs(raw))) || !seen.add(p)) continue;
            String title = text.isEmpty() ? p : text;
            float n = chapterNumber(title);
            if (n < 0) n = chapterNumber(p);
            Element row = a.parent();
            long date = row != null ? parseDate(row.text().replace(title, "")) : 0L;
            out.add(newChapter(raw, p, title.length() > 120 ? title.substring(0, 120) : title, n, date, i++));
        }
        return out;
    }

    // ── Pages / text ──────────────────────────────────────────────────────────

    @Override public List<Page> getPageList(String mangaRaw, String chapterRaw) throws Exception {
        if (ContentType.NOVEL.equals(contentType)) return new ArrayList<>();
        String html = get(chapterRaw);
        Document doc = Jsoup.parse(html, abs(chapterRaw));
        String ref = abs(chapterRaw);

        List<String> urls = new ArrayList<>();
        for (String sel : READER_AREAS) {
            for (Element img : doc.select(sel)) addImage(urls, lazyImage(img));
            if (urls.size() >= 2) break;
            urls.clear();
        }
        if (urls.isEmpty()) {          // images listed inside scripts (JSON / JS arrays)
            Matcher m = IMG_URL.matcher(html);
            while (m.find()) addImage(urls, m.group().replace("\\/", "/"));
        }
        if (singleChapter && urls.isEmpty()) throw new Exception("No images found");
        List<Page> pages = new ArrayList<>();
        for (int i = 0; i < urls.size(); i++) {
            Page p = new Page(i, urls.get(i), null);
            p.referer = ref;
            pages.add(p);
        }
        if (pages.isEmpty()) throw new Exception("No pages found (site may be JavaScript-rendered or protected)");
        return pages;
    }

    private void addImage(List<String> out, String url) {
        if (url == null || url.isEmpty()) return;
        String l = url.toLowerCase(Locale.ROOT);
        if (l.matches(".*(" + JUNK + ").*")) return;
        if (!out.contains(url)) out.add(url);
    }

    @Override public String getChapterText(String mangaRaw, String chapterRaw) throws Exception {
        Document doc = Jsoup.parse(get(chapterRaw), abs(chapterRaw));
        for (String sel : TEXT_AREAS) {
            Element e = doc.selectFirst(sel);
            if (e != null && e.text().length() > 200) {
                e.select("script, style, .ads, .adsbygoogle, nav, .sharedaddy").remove();
                return e.html();
            }
        }
        throw new Exception("No readable text found");
    }
}
