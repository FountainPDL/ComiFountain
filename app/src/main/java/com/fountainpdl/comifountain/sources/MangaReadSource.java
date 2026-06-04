package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.network.HttpClient;
import okhttp3.*;
import org.jsoup.Jsoup;
import org.jsoup.nodes.*;
import org.jsoup.select.Elements;
import java.util.*;
import java.util.regex.*;

public class MangaReadSource implements Source {
    public static final String ID    = "mangaread";
    private static final String BASE = "https://www.mangaread.org";

    @Override public String getId()        { return ID; }
    @Override public String getName()      { return "MangaRead"; }
    @Override public String getLang()      { return "en"; }
    @Override public String getBaseUrl()   { return BASE; }
    @Override public int    getIconResId() { return R.drawable.ic_source_generic; }

    @Override public List<Manga> browse(int page) throws Exception {
        return parseGrid(fetch(BASE + "/manga/?page=" + page + "&order=update"));
    }

    @Override public List<Manga> search(String query, int page) throws Exception {
        return parseGrid(fetch(BASE + "/?s="
            + java.net.URLEncoder.encode(query,"UTF-8")
            + "&post_type=wp-manga&page=" + page));
    }

    @Override public Manga getMangaDetails(String id) throws Exception {
        Document doc = fetch(BASE + "/manga/" + id + "/");
        Manga m = new Manga();
        m.id = Manga.buildId(ID, id); m.sourceId = ID; m.sourceName = getName();
        Element t = doc.selectFirst(".post-title h1");
        m.title = t != null ? t.text() : id;
        Element img = doc.selectFirst(".summary_image img");
        m.cover = img != null ? lazySrc(img) : null;
        Element d = doc.selectFirst(".summary__content");
        m.description = d != null ? d.text() : "";
        Element s = doc.selectFirst(".post-status .summary-content");
        m.status = s != null ? s.text().toLowerCase() : "unknown";
        List<String> genres = new ArrayList<>();
        for (Element g : doc.select(".genres-content a")) genres.add(g.text());
        m.genres = genres;
        return m;
    }

    @Override public List<Chapter> getChapterList(String mangaId) throws Exception {
        Document doc = fetch(BASE + "/manga/" + mangaId + "/");
        List<Chapter> chapters = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        int idx = 0;
        for (Element item : doc.select(".wp-manga-chapter")) {
            Element link = item.selectFirst("a");
            if (link == null) continue;
            String slug = slug(link.attr("href"));
            if (!seen.add(slug)) continue;
            String title = link.text().trim();
            float  num   = num(title);
            Chapter c    = new Chapter();
            c.id = Chapter.buildId(ID, slug);
            c.mangaId = Manga.buildId(ID, mangaId);
            c.sourceId = ID; c.title = title; c.number = num; c.index = idx++;
            chapters.add(c);
        }
        chapters.sort((a,b) -> Float.compare(a.number, b.number));
        for (int i = 0; i < chapters.size(); i++) chapters.get(i).index = i;
        return chapters;
    }

    @Override public List<Page> getPageList(String mangaId, String chapterId) throws Exception {
        String raw = chapterId.substring(chapterId.indexOf(':') + 1);
        String html = fetchRaw(BASE + "/manga/" + mangaId + "/" + raw + "/");
        List<Page> pages = new ArrayList<>();
        // ts_reader first
        Matcher m = Pattern.compile("ts_reader\\.run\\((\\{.*?\\})\\)", Pattern.DOTALL).matcher(html);
        if (m.find()) {
            try {
                com.google.gson.JsonObject obj =
                    com.google.gson.JsonParser.parseString(m.group(1)).getAsJsonObject();
                com.google.gson.JsonArray imgs =
                    obj.getAsJsonArray("sources").get(0).getAsJsonObject().getAsJsonArray("images");
                for (int i = 0; i < imgs.size(); i++) pages.add(new Page(i, imgs.get(i).getAsString()));
                return pages;
            } catch (Exception ignored) {}
        }
        int idx = 0;
        for (Element img : Jsoup.parse(html).select(".reading-content img,.page-break img")) {
            String src = lazySrc(img);
            if (src != null && src.startsWith("http")) pages.add(new Page(idx++, src));
        }
        return pages;
    }

    private List<Manga> parseGrid(Document doc) {
        List<Manga> r = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (Element item : doc.select(".c-tabs-item__content,.page-item-detail")) {
            Element a = item.selectFirst("a");
            if (a == null) continue;
            String rawId = mangaSlug(a.attr("href"));
            if (rawId.isEmpty() || !seen.add(rawId)) continue;
            Element name = item.selectFirst(".post-title a,.manga-title");
            Element img  = item.selectFirst("img");
            Manga mn = new Manga(Manga.buildId(ID, rawId),
                name != null ? name.text() : rawId,
                img  != null ? lazySrc(img) : null, ID, getName());
            r.add(mn);
        }
        return r;
    }

    private String lazySrc(Element img) {
        for (String a : new String[]{"data-src","data-lazy-src","src"}) {
            String v = img.attr(a);
            if (!v.isEmpty() && v.startsWith("http")) return v;
        }
        return null;
    }

    private Document fetch(String url) throws Exception { return Jsoup.parse(fetchRaw(url)); }
    private String fetchRaw(String url) throws Exception {
        Request req = new Request.Builder().url(url)
            .header("Referer", BASE)
            .header("User-Agent","Mozilla/5.0 (Linux; Android 13)").build();
        try (Response r = HttpClient.get().newCall(req).execute()) {
            if (!r.isSuccessful() || r.body() == null) throw new Exception("HTTP " + r.code());
            return r.body().string();
        }
    }
    private String slug(String href) {
        href = href.replaceAll("/$",""); int i = href.lastIndexOf('/');
        return i >= 0 ? href.substring(i+1) : href;
    }
    private String mangaSlug(String href) {
        Matcher m = Pattern.compile("/manga/([^/]+)").matcher(href);
        return m.find() ? m.group(1) : slug(href);
    }
    private float num(String t) {
        Matcher m = Pattern.compile("(\\d+\\.?\\d*)").matcher(t);
        if (m.find()) try { return Float.parseFloat(m.group(1)); } catch (Exception ignored) {}
        return 0;
    }
}
