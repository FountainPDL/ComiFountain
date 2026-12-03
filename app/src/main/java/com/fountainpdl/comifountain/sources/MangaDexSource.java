package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import java.text.SimpleDateFormat;
import java.util.*;

/** MangaDex through its official public API (no scraping, so no Cloudflare trouble). */
public class MangaDexSource extends BaseHttpSource {

    public static final String ID = "mangadex";
    private static final String API    = "https://api.mangadex.org";
    private static final String COVERS = "https://uploads.mangadex.org/covers";
    private static final int PAGE_SIZE = 20;

    public MangaDexSource() { super(ID, "MangaDex", "https://mangadex.org", "en", false); }

    /** Erotica/pornographic ratings are only requested when "Show 18+ content" is enabled. */
    private String rating() {
        boolean adult = false;
        try { adult = AppPreferences.getInstance(ComiFountainApp.getInstance()).isShow18Plus(); }
        catch (Exception ignored) { }
        return "&contentRating[]=safe&contentRating[]=suggestive"
            + (adult ? "&contentRating[]=erotica&contentRating[]=pornographic" : "");
    }

    @Override public List<Manga> browse(int page) throws Exception {
        return list(API + "/manga?limit=" + PAGE_SIZE + "&offset=" + (page - 1) * PAGE_SIZE
            + "&includes[]=cover_art&order[latestUploadedChapter]=desc&hasAvailableChapters=true"
            + "&availableTranslatedLanguage[]=en" + rating());
    }

    @Override public List<Manga> search(String query, int page) throws Exception {
        return list(API + "/manga?limit=" + PAGE_SIZE + "&offset=" + (page - 1) * PAGE_SIZE
            + "&includes[]=cover_art&title=" + enc(query) + "&order[relevance]=desc"
            + "&availableTranslatedLanguage[]=en" + rating());
    }

    private List<Manga> list(String url) throws Exception {
        JsonObject json = JsonParser.parseString(get(url)).getAsJsonObject();
        List<Manga> out = new ArrayList<>();
        JsonArray data = json.has("data") ? json.getAsJsonArray("data") : new JsonArray();
        for (JsonElement e : data) {
            JsonObject o = e.getAsJsonObject();
            String mid = o.get("id").getAsString();
            JsonObject attrs = o.getAsJsonObject("attributes");
            String file = coverFile(o);
            Manga m = newManga(mid, title(attrs), file.isEmpty() ? null : COVERS + "/" + mid + "/" + file + ".256.jpg");
            m.altTitleList = altTitles(attrs);
            m.url = baseUrl + "/title/" + mid;
            out.add(m);
        }
        return out;
    }

    @Override public Manga getMangaDetails(String mid) throws Exception {
        JsonObject o = JsonParser.parseString(
            get(API + "/manga/" + mid + "?includes[]=cover_art&includes[]=author&includes[]=artist"))
            .getAsJsonObject().getAsJsonObject("data");
        JsonObject attrs = o.getAsJsonObject("attributes");
        String file = coverFile(o);
        Manga m = newManga(mid, title(attrs), file.isEmpty() ? null : COVERS + "/" + mid + "/" + file + ".512.jpg");
        m.altTitleList = altTitles(attrs);
        m.url = baseUrl + "/title/" + mid;
        if (attrs.has("description") && attrs.get("description").isJsonObject()) {
            JsonObject d = attrs.getAsJsonObject("description");
            m.description = d.has("en") ? d.get("en").getAsString() : "";
        }
        m.status = str(attrs, "status");
        if (m.status == null) m.status = "unknown";
        else if (m.status.equals("cancelled")) m.status = "cancelled";
        List<String> genres = new ArrayList<>();
        if (attrs.has("tags") && attrs.get("tags").isJsonArray()) {
            for (JsonElement t : attrs.getAsJsonArray("tags")) {
                JsonObject n = t.getAsJsonObject().getAsJsonObject("attributes").getAsJsonObject("name");
                if (n != null && n.has("en")) genres.add(n.get("en").getAsString());
            }
        }
        m.genres = genres;
        JsonObject author = relationship(o, "author");
        if (author != null && author.has("attributes"))
            m.author = str(author.getAsJsonObject("attributes"), "name");
        return m;
    }

    @Override public List<Chapter> getChapterList(String mid) throws Exception {
        SimpleDateFormat df = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssXXX", Locale.US);
        List<Chapter> out = new ArrayList<>();
        int offset = 0, limit = 500;
        while (true) {
            String url = API + "/manga/" + mid + "/feed?limit=" + limit + "&offset=" + offset
                + "&translatedLanguage[]=en&order[chapter]=asc&includeFuturePublishAt=0&includeEmptyPages=0"
                + "&contentRating[]=safe&contentRating[]=suggestive&contentRating[]=erotica&contentRating[]=pornographic";
            JsonObject json = JsonParser.parseString(get(url)).getAsJsonObject();
            JsonArray data = json.has("data") ? json.getAsJsonArray("data") : new JsonArray();
            for (JsonElement e : data) {
                JsonObject o = e.getAsJsonObject();
                JsonObject attrs = o.getAsJsonObject("attributes");
                if (attrs.has("externalUrl") && !attrs.get("externalUrl").isJsonNull()) continue; // hosted elsewhere
                String ch = str(attrs, "chapter"), t = str(attrs, "title");
                String name = ch != null ? "Chapter " + ch : (t != null ? t : "Oneshot");
                if (ch != null && t != null) name += " - " + t;
                long date = 0;
                try { String p = str(attrs, "publishAt"); if (p != null) date = df.parse(p).getTime(); }
                catch (Exception ignored) { }
                float num = ch != null ? parseFloat(ch) : 0f;
                out.add(newChapter(mid, o.get("id").getAsString(), name, num < 0 ? 0 : num, date, out.size()));
            }
            int total = json.has("total") ? json.get("total").getAsInt() : 0;
            offset += limit;
            if (offset >= total || data.size() == 0) break;
        }
        return out;
    }

    @Override public List<Page> getPageList(String mangaRaw, String chapterRaw) throws Exception {
        JsonObject json = JsonParser.parseString(get(API + "/at-home/server/" + chapterRaw)).getAsJsonObject();
        String base = json.get("baseUrl").getAsString();
        JsonObject ch = json.getAsJsonObject("chapter");
        String hash = ch.get("hash").getAsString();
        JsonArray files = ch.getAsJsonArray("data");
        List<Page> pages = new ArrayList<>();
        for (int i = 0; i < files.size(); i++)
            pages.add(new Page(i, base + "/data/" + hash + "/" + files.get(i).getAsString()));
        return pages;
    }

    // ── helpers ───────────────────────────────────────────────────────────────

    private static String str(JsonObject o, String key) {
        return o.has(key) && !o.get(key).isJsonNull() ? o.get(key).getAsString() : null;
    }

    /** Every other name MangaDex knows (all languages, incl. the primary title in other languages). */
    private static List<String> altTitles(JsonObject attrs) {
        List<String> out = new ArrayList<>();
        try {
            if (attrs.has("title") && attrs.get("title").isJsonObject())
                for (Map.Entry<String, JsonElement> e : attrs.getAsJsonObject("title").entrySet())
                    if (e.getValue().isJsonPrimitive()) out.add(e.getValue().getAsString());
            if (attrs.has("altTitles") && attrs.get("altTitles").isJsonArray())
                for (JsonElement a : attrs.getAsJsonArray("altTitles"))
                    for (Map.Entry<String, JsonElement> e : a.getAsJsonObject().entrySet())
                        if (e.getValue().isJsonPrimitive()) out.add(e.getValue().getAsString());
        } catch (Exception ignored) { }
        return out;
    }

    private static String title(JsonObject attrs) {
        JsonObject t = attrs.has("title") && attrs.get("title").isJsonObject() ? attrs.getAsJsonObject("title") : null;
        if (t != null) {
            if (t.has("en")) return t.get("en").getAsString();
            for (Map.Entry<String, JsonElement> e : t.entrySet())
                if (e.getValue().isJsonPrimitive() && !e.getValue().getAsString().isEmpty()) return e.getValue().getAsString();
        }
        if (attrs.has("altTitles") && attrs.get("altTitles").isJsonArray())
            for (JsonElement e : attrs.getAsJsonArray("altTitles"))
                if (e.getAsJsonObject().has("en")) return e.getAsJsonObject().get("en").getAsString();
        return "Untitled";
    }

    private static JsonObject relationship(JsonObject o, String type) {
        if (!o.has("relationships")) return null;
        for (JsonElement e : o.getAsJsonArray("relationships")) {
            JsonObject r = e.getAsJsonObject();
            if (type.equals(str(r, "type"))) return r;
        }
        return null;
    }

    private static String coverFile(JsonObject o) {
        JsonObject r = relationship(o, "cover_art");
        if (r == null || !r.has("attributes")) return "";
        String f = str(r.getAsJsonObject("attributes"), "fileName");
        return f == null ? "" : f;
    }
}
