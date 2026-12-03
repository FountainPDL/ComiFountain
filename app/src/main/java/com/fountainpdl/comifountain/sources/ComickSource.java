package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import com.google.gson.*;
import java.util.*;

/** Comick through its public JSON API (api.comick.fun). Raw ids: comic slug; chapter raw id: chapter hid. */
public class ComickSource extends BaseHttpSource {
    private static final String API = "https://api.comick.fun";
    private static final String CDN = "https://meo.comick.pictures/";

    public ComickSource() { super("comick", "Comick", "https://comick.live", "en", false); }

    private JsonElement json(String url) throws Exception {
        return JsonParser.parseString(get(url, Collections.singletonMap("Accept", "application/json")));
    }

    private static String str(JsonObject o, String k) {
        return o.has(k) && !o.get(k).isJsonNull() ? o.get(k).getAsString() : null;
    }

    private Manga fromObject(JsonObject o) {
        String slug = str(o, "slug");
        String cover = null;
        if (o.has("md_covers") && o.get("md_covers").isJsonArray() && o.getAsJsonArray("md_covers").size() > 0)
            cover = CDN + str(o.getAsJsonArray("md_covers").get(0).getAsJsonObject(), "b2key");
        else if (str(o, "default_thumbnail") != null) cover = str(o, "default_thumbnail");
        Manga m = newManga(slug, str(o, "title") == null ? slug : str(o, "title"), cover);
        m.url = baseUrl + "/comic/" + slug;
        try {
            if (o.has("md_titles") && o.get("md_titles").isJsonArray())
                for (JsonElement t : o.getAsJsonArray("md_titles")) { String v = str(t.getAsJsonObject(), "title"); if (v != null) m.altTitleList.add(v); }
        } catch (Exception ignored) { }
        return m;
    }

    private List<Manga> parseArray(JsonElement e) {
        List<Manga> out = new ArrayList<>();
        if (e == null || !e.isJsonArray()) return out;
        for (JsonElement x : e.getAsJsonArray()) {
            JsonObject o = x.getAsJsonObject();
            if (str(o, "slug") != null) out.add(fromObject(o));
        }
        return out;
    }

    @Override public List<Manga> browse(int page) throws Exception {
        return parseArray(json(API + "/v1.0/search?sort=follow&limit=24&page=" + page + "&tachiyomi=true"));
    }

    @Override public List<Manga> search(String q, int page) throws Exception {
        return parseArray(json(API + "/v1.0/search?q=" + enc(q) + "&limit=24&page=" + page + "&tachiyomi=true"));
    }

    @Override public Manga getMangaDetails(String slug) throws Exception {
        JsonObject root = json(API + "/comic/" + slug + "/").getAsJsonObject();
        JsonObject c = root.getAsJsonObject("comic");
        Manga m = fromObject(c);
        m.description = str(c, "desc");
        int st = c.has("status") && !c.get("status").isJsonNull() ? c.get("status").getAsInt() : 0;
        m.status = st == 1 ? "ongoing" : st == 2 ? "completed" : st == 3 ? "cancelled" : st == 4 ? "on-hold" : "unknown";
        if (root.has("authors") && root.get("authors").isJsonArray() && root.getAsJsonArray("authors").size() > 0)
            m.author = str(root.getAsJsonArray("authors").get(0).getAsJsonObject(), "name");
        return m;
    }

    @Override public List<Chapter> getChapterList(String slug) throws Exception {
        String hid = str(json(API + "/comic/" + slug + "/").getAsJsonObject().getAsJsonObject("comic"), "hid");
        List<Chapter> out = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        int index = 0;
        for (int page = 1; page <= 20; page++) {
            JsonObject r = json(API + "/comic/" + hid + "/chapters?lang=en&limit=300&page=" + page).getAsJsonObject();
            JsonArray arr = r.has("chapters") ? r.getAsJsonArray("chapters") : new JsonArray();
            if (arr.size() == 0) break;
            for (JsonElement e : arr) {
                JsonObject o = e.getAsJsonObject();
                String chap = str(o, "chap");
                String key = chap == null ? str(o, "hid") : chap;
                if (!seen.add(key)) continue;           // several scan groups upload the same chapter: keep the first
                String title = "Chapter " + (chap == null ? "?" : chap) + (str(o, "title") != null ? " - " + str(o, "title") : "");
                out.add(newChapter(slug, str(o, "hid"), title, chap == null ? -1f : parseFloat(chap),
                        parseDate(str(o, "created_at") == null ? null : str(o, "created_at").substring(0, 10)), index++));
            }
            if (arr.size() < 300) break;
        }
        return out;
    }

    @Override public List<Page> getPageList(String slug, String hid) throws Exception {
        JsonObject ch = json(API + "/chapter/" + hid + "/").getAsJsonObject().getAsJsonObject("chapter");
        List<Page> pages = new ArrayList<>();
        JsonArray imgs = ch.getAsJsonArray("md_images");
        for (int i = 0; i < imgs.size(); i++) {
            Page p = new Page(i, CDN + str(imgs.get(i).getAsJsonObject(), "b2key"), null);
            p.referer = baseUrl + "/";
            pages.add(p);
        }
        return pages;
    }
}
