package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import java.util.*;

/** Cyrisia web novels (catalog JSON + text chapters). Mature-flagged entries are skipped, as in ImperialReader. */
public class CyrisiaNovelSource extends BaseHttpSource {

    private static final int PAGE_SIZE = 30;
    private static final long CACHE_MS = 5 * 60 * 1000L;
    private List<Manga> cached;
    private long cachedAt;

    public CyrisiaNovelSource() {
        super("novel_cyrisia", "Cyrisia", "https://cyrisia.com", "en", false);
        this.contentType = ContentType.NOVEL;
    }

    private static String encode(String v) { return enc(v).replace("+", "%20"); }

    private synchronized List<Manga> catalog() throws Exception {
        if (cached != null && System.currentTimeMillis() - cachedAt < CACHE_MS) return cached;
        JsonArray arr = JsonParser.parseString(get(baseUrl + "/api/bookshelf")).getAsJsonArray();
        List<Map.Entry<Long, Manga>> entries = new ArrayList<>();
        for (JsonElement e : arr) {
            JsonObject o = e.getAsJsonObject();
            if (!"webnovel".equals(str(o, "kind")) || (o.has("mature") && o.get("mature").getAsBoolean())) continue;
            String title = str(o, "name") == null ? "" : str(o, "name").trim();
            String file = o.has("epubs") && o.get("epubs").isJsonArray() && o.getAsJsonArray("epubs").size() > 0
                ? o.getAsJsonArray("epubs").get(0).getAsString() : "";
            int count = o.has("count") ? o.get("count").getAsInt() : 0;
            if (title.isEmpty() || file.isEmpty() || count < 1) continue;
            String series = encode(title);
            Manga m = newManga("/series/" + series, title, baseUrl + "/api/cover?series=" + series + "&v=" + encode(file));
            long views = o.has("views") ? o.get("views").getAsLong() : 0L;
            entries.add(new AbstractMap.SimpleEntry<>(views, m));
        }
        if (entries.isEmpty()) throw new Exception("Cyrisia returned no web novels");
        entries.sort((a, b) -> Long.compare(b.getKey(), a.getKey()));
        List<Manga> out = new ArrayList<>();
        for (Map.Entry<Long, Manga> e : entries) out.add(e.getValue());
        cached = out; cachedAt = System.currentTimeMillis();
        return out;
    }

    private List<Manga> find(String query, int page) throws Exception {
        if (page < 1) return new ArrayList<>();
        List<Manga> out = new ArrayList<>();
        int skip = (page - 1) * PAGE_SIZE;
        for (Manga m : catalog()) {
            if (!m.title.toLowerCase(Locale.ROOT).contains(query.toLowerCase(Locale.ROOT))) continue;
            if (skip-- > 0) continue;
            out.add(m);
            if (out.size() >= PAGE_SIZE) break;
        }
        return out;
    }

    @Override public List<Manga> browse(int page) throws Exception { return find("", page); }

    @Override public List<Manga> search(String query, int page) throws Exception {
        return query.trim().isEmpty() ? new ArrayList<>() : find(query.trim(), page);
    }

    @Override public Manga getMangaDetails(String raw) throws Exception {
        for (Manga m : catalog()) if (m.getRawId().equals(raw)) { m.status = "ongoing"; return m; }
        throw new Exception("Novel not found in the Cyrisia catalog");
    }

    @Override public List<Chapter> getChapterList(String raw) throws Exception {
        Document doc = Jsoup.parse(get(raw), abs(raw));
        Element data = doc.selectFirst("script#ch-data");
        if (data == null) throw new Exception("Cyrisia chapter list was not found");
        JsonObject json = JsonParser.parseString(data.data()).getAsJsonObject();
        String series = json.get("series").getAsString();
        JsonArray rows = json.getAsJsonArray("rows");
        List<Chapter> out = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (JsonElement r : rows) {
            JsonArray row = r.getAsJsonArray();
            String file = row.get(0).getAsString(), title = row.get(1).getAsString();
            if (file.isEmpty() || title.isEmpty() || !file.toLowerCase(Locale.ROOT).endsWith(".txt")) continue;
            String rawChap = "/read/" + encode(series) + "/" + encode(file);
            if (!seen.add(rawChap)) continue;
            float n = chapterNumber(title);
            out.add(newChapter(raw, rawChap, title, n < 0 ? out.size() + 1 : n, 0L, out.size()));
        }
        if (out.isEmpty()) throw new Exception("Cyrisia has no chapters for this novel");
        return out;
    }

    @Override public String getChapterText(String mangaRaw, String chapterRaw) throws Exception {
        Document doc = Jsoup.parse(get(chapterRaw), abs(chapterRaw));
        Element content = doc.selectFirst("article#ch-text");
        if (content == null) throw new Exception("Cyrisia chapter text was not found");
        content.select("script, style, noscript, iframe, nav, form").remove();
        boolean any = false;
        for (Element p : content.select("p")) if (!p.text().trim().isEmpty()) { any = true; break; }
        if (!any) throw new Exception("Cyrisia chapter is empty");
        return content.html();
    }

    @Override public List<Page> getPageList(String mangaRaw, String chapterRaw) { return new ArrayList<>(); }

    private static String str(JsonObject o, String k) {
        return o.has(k) && !o.get(k).isJsonNull() ? o.get(k).getAsString() : null;
    }
}
