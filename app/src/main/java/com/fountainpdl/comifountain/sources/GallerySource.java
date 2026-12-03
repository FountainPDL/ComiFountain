package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import java.net.URI;
import java.util.*;
import java.util.concurrent.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Adult image-gallery sites that use the nhentai.xxx page layout (nhentai.xxx, imhentai.xxx).
 * A gallery is one title with a single chapter. Always 18+, so it only shows once "Show 18+ content" is on.
 * Parsing follows the ImperialReader implementation of the same sites.
 */
public class GallerySource extends BaseHttpSource {

    private final String galleryPath;
    private final String pagePath;

    public GallerySource(String id, String name, String baseUrl, String galleryPath, String pagePath) {
        super(id, name, baseUrl, "en", true);
        this.galleryPath = galleryPath;
        this.pagePath = pagePath;
        this.contentType = ContentType.GALLERY;
    }

    @Override public List<Manga> browse(int page) throws Exception {
        return list(baseUrl + "/search/?page=" + Math.max(1, page));
    }

    @Override public List<Manga> search(String query, int page) throws Exception {
        return list(baseUrl + "/search/?key=" + enc(query) + "&page=" + Math.max(1, page));
    }

    private List<Manga> list(String url) throws Exception {
        Document doc = Jsoup.parse(get(url), url);
        List<Manga> out = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (Element card : doc.select(".thumb, .gallery, .gallery-item, .thumb_container, .gallery_item")) {
            String gid = null;
            for (Element a : card.select("a[href]")) {
                gid = galleryId(a.absUrl("href"));
                if (gid != null) break;
            }
            if (gid == null || !seen.add(gid)) continue;
            Element img = null;
            for (Element i : card.select("img")) if (lazyImage(i) != null) { img = i; break; }
            String title = "";
            Element cap = card.selectFirst(".caption, .title, h2, h3");
            if (cap != null) title = cap.text().trim();
            if (title.isEmpty()) for (Element a : card.select("a[href]")) {
                String t = a.attr("title").isEmpty() ? a.text() : a.attr("title");
                if (!t.trim().isEmpty()) { title = t.trim(); break; }
            }
            if (title.isEmpty() && img != null) title = img.attr("alt").trim();
            if (title.isEmpty()) continue;
            Manga m = newManga(gid, title, lazyImage(img));
            m.url = baseUrl + "/" + galleryPath + "/" + gid + "/";
            out.add(m);
        }
        return out;
    }

    @Override public Manga getMangaDetails(String gid) throws Exception {
        String url = baseUrl + "/" + galleryPath + "/" + gid + "/";
        Document doc = Jsoup.parse(get(url), url);
        Element h1 = doc.selectFirst("#info h1, .title h1, h1");
        String title = h1 != null && !h1.text().trim().isEmpty() ? h1.text().trim() : gid;
        Element og = doc.selectFirst("meta[property=og:image]");
        String cover = og != null && !og.attr("content").isEmpty() ? og.attr("content")
            : lazyImage(doc.selectFirst("#cover img, .cover img"));
        Manga m = newManga(gid, title, cover);
        m.url = url;
        Element d = doc.selectFirst("meta[property=og:description], meta[name=description]");
        m.description = d != null ? d.attr("content").trim() : "";
        List<String> tags = new ArrayList<>();
        for (Element t : doc.select("#tags a, .taglist a, .tag-list a, .gallery-tags a, a[href*=/tag/]")) {
            String s = t.text().trim();
            if (!s.isEmpty() && !tags.contains(s)) tags.add(s);
        }
        m.genres = tags;
        m.status = "completed";
        return m;
    }

    @Override public List<Chapter> getChapterList(String gid) throws Exception {
        String url = baseUrl + "/" + galleryPath + "/" + gid + "/";
        Document doc = Jsoup.parse(get(url), url);
        int pages = pageCount(doc, gid);
        if (pages <= 0) throw new Exception("The site did not return a page count for this gallery");
        List<Chapter> out = new ArrayList<>();
        out.add(newChapter(gid, gid, "Gallery (" + pages + " pages)", 1f, 0L, 0));
        return out;
    }

    @Override public List<Page> getPageList(String mangaRaw, String chapterRaw) throws Exception {
        String gid = chapterRaw;
        String url = baseUrl + "/" + galleryPath + "/" + gid + "/";
        Document doc = Jsoup.parse(get(url), url);
        int count = pageCount(doc, gid);
        if (count <= 0) throw new Exception("The site did not return a page count for this gallery");

        if (pagePath.equals(galleryPath)) { // some layouts embed every full-size image in the gallery page
            List<String> embedded = new ArrayList<>();
            for (Element img : doc.select("img[src], img[data-src], img[data-original]")) {
                String u = lazyImage(img);
                if (u != null && isGalleryImage(u) && !embedded.contains(u)) embedded.add(u);
            }
            if (embedded.size() >= count) return toPages(embedded.subList(0, count));
        }

        ExecutorService pool = Executors.newFixedThreadPool(6);
        try {
            List<Future<String>> futures = new ArrayList<>();
            for (int p = 1; p <= count; p++) {
                final int page = p;
                futures.add(pool.submit(() -> pageImage(gid, page)));
            }
            List<String> urls = new ArrayList<>();
            for (Future<String> f : futures) urls.add(f.get());
            return toPages(urls);
        } finally {
            pool.shutdownNow();
        }
    }

    private List<Page> toPages(List<String> urls) {
        List<Page> pages = new ArrayList<>();
        for (int i = 0; i < urls.size(); i++) pages.add(new Page(i, urls.get(i)));
        return pages;
    }

    private String pageImage(String gid, int page) throws Exception {
        String url = baseUrl + "/" + pagePath + "/" + gid + "/" + page + "/";
        Document doc = Jsoup.parse(get(url), url);
        for (Element img : doc.select("img[src], img[data-src], img[data-original]")) {
            String u = lazyImage(img);
            if (u != null && isGalleryImage(u)) return u;
        }
        throw new Exception("No image for page " + page);
    }

    private boolean isGalleryImage(String url) {
        try {
            URI uri = URI.create(url);
            String host = uri.getHost() == null ? "" : uri.getHost().toLowerCase(Locale.ROOT);
            String path = uri.getPath() == null ? "" : uri.getPath();
            boolean imageHost = host.equals("nhentaimg.com") || host.endsWith(".nhentaimg.com")
                || (host.endsWith(".imhentai.xxx") && !host.equals("www.imhentai.xxx"));
            String clean = url.contains("?") ? url.substring(0, url.indexOf('?')) : url;
            return imageHost
                && Pattern.compile("\\.(jpe?g|png|webp|gif)$", Pattern.CASE_INSENSITIVE).matcher(path).find()
                && !clean.toLowerCase(Locale.ROOT).endsWith("/thumb.jpg")
                && !Pattern.compile("/\\d+t\\.(jpe?g|png|webp)$", Pattern.CASE_INSENSITIVE).matcher(clean).find();
        } catch (Exception e) { return false; }
    }

    private int pageCount(Document doc, String gid) {
        int best = 0;
        Pattern pagePattern = Pattern.compile("/" + Pattern.quote(galleryPath) + "/" + Pattern.quote(gid) + "/(\\d+)/?",
            Pattern.CASE_INSENSITIVE);
        for (Element a : doc.select("a[href]")) {
            Matcher m = pagePattern.matcher(a.attr("href"));
            if (m.find()) best = Math.max(best, Integer.parseInt(m.group(1)));
        }
        String text = doc.text();
        Matcher m1 = Pattern.compile("(?i)\\bpages?\\s*:\\s*(\\d{1,4})\\b").matcher(text);
        if (m1.find()) best = Math.max(best, Integer.parseInt(m1.group(1)));
        Matcher m2 = Pattern.compile("(?i)\\b(\\d{1,4})\\s+pages?\\b").matcher(text);
        if (m2.find()) best = Math.max(best, Integer.parseInt(m2.group(1)));
        Element meta = doc.selectFirst("#load_pages, [name=load_pages], [data-page-count]");
        if (meta != null) {
            String v = meta.attr("value").isEmpty() ? meta.attr("data-page-count") : meta.attr("value");
            try { best = Math.max(best, Integer.parseInt(v.trim())); } catch (Exception ignored) { }
        }
        return best;
    }

    private String galleryId(String url) {
        try {
            URI uri = URI.create(url);
            String host = uri.getHost() == null ? "" : uri.getHost().replaceFirst("^www\\.", "");
            String expected = URI.create(baseUrl).getHost().replaceFirst("^www\\.", "");
            if (!host.equals(expected)) return null;
            Matcher m = Pattern.compile("/" + Pattern.quote(galleryPath) + "/(\\d+)(?:/|$)", Pattern.CASE_INSENSITIVE)
                .matcher(uri.getPath() == null ? "" : uri.getPath());
            return m.find() ? m.group(1) : null;
        } catch (Exception e) { return null; }
    }
}
