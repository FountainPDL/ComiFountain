package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.network.HttpClient;
import okhttp3.FormBody;
import okhttp3.Request;
import okhttp3.Response;
import org.jsoup.nodes.Element;
import java.net.URLEncoder;
import java.text.SimpleDateFormat;
import java.util.Locale;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Shared plumbing for the built-in HTTP sources: requests, URLs, lazy images, dates, chapter numbers. */
public abstract class BaseHttpSource implements Source {

    protected final String id;
    protected final String name;
    protected final String baseUrl;
    protected final String lang;
    protected final boolean nsfw;
    protected String contentType = ContentType.MANGA;

    protected BaseHttpSource(String id, String name, String baseUrl, String lang, boolean nsfw) {
        this.id = id; this.name = name;
        this.baseUrl = baseUrl.endsWith("/") ? baseUrl.substring(0, baseUrl.length() - 1) : baseUrl;
        this.lang = lang; this.nsfw = nsfw;
    }

    @Override public String  getId()        { return id; }
    @Override public String  getName()      { return name; }
    @Override public String  getLang()      { return lang; }
    @Override public String  getBaseUrl()   { return baseUrl; }
    @Override public int     getIconResId() { return R.drawable.ic_source_generic; }
    @Override public boolean isNsfw()       { return nsfw; }
    @Override public String  getContentType() { return contentType; }

    // ── HTTP ──────────────────────────────────────────────────────────────────

    protected String get(String url) throws Exception {
        return get(url, null);
    }

    protected String get(String url, Map<String, String> headers) throws Exception {
        Request.Builder b = new Request.Builder().url(abs(url)).header("Referer", baseUrl + "/");
        if (headers != null) for (Map.Entry<String, String> e : headers.entrySet()) b.header(e.getKey(), e.getValue());
        return execute(b.build());
    }

    protected String post(String url, Map<String, String> form, Map<String, String> headers) throws Exception {
        FormBody.Builder fb = new FormBody.Builder();
        if (form != null) for (Map.Entry<String, String> e : form.entrySet()) fb.add(e.getKey(), e.getValue());
        Request.Builder b = new Request.Builder().url(abs(url)).post(fb.build()).header("Referer", baseUrl + "/");
        if (headers != null) for (Map.Entry<String, String> e : headers.entrySet()) b.header(e.getKey(), e.getValue());
        return execute(b.build());
    }

    private String execute(Request req) throws Exception {
        try (Response r = HttpClient.get().newCall(req).execute()) {
            String body = r.body() != null ? r.body().string() : "";
            if (!r.isSuccessful()) throw new HttpStatusException(r.code(), req.url().toString());
            return body;
        }
    }

    public static class HttpStatusException extends Exception {
        public final int code;
        public HttpStatusException(int code, String url) {
            super("HTTP " + code + (code == 403 || code == 503 ? " (site is blocking the app, e.g. Cloudflare)" : ""));
            this.code = code;
        }
    }

    // ── URLs ──────────────────────────────────────────────────────────────────

    protected String abs(String url) {
        if (url == null) return baseUrl;
        if (url.startsWith("http://") || url.startsWith("https://")) return url;
        if (url.startsWith("//")) return "https:" + url;
        if (url.startsWith("/")) return baseUrl + url;
        return baseUrl + "/" + url;
    }

    /** "https://site/manga/foo/" -> "/manga/foo/" so ids survive a domain change. */
    protected String path(String url) {
        if (url == null) return "";
        String u = url.trim();
        if (u.startsWith(baseUrl)) return u.substring(baseUrl.length());
        try {
            java.net.URI uri = java.net.URI.create(u);
            if (uri.getHost() != null) {
                String p = uri.getRawPath() == null ? "/" : uri.getRawPath();
                return uri.getRawQuery() != null ? p + "?" + uri.getRawQuery() : p;
            }
        } catch (Exception ignored) { }
        return u.startsWith("/") ? u : "/" + u;
    }

    protected static String enc(String v) {
        try { return URLEncoder.encode(v, "UTF-8"); } catch (Exception e) { return v; }
    }

    // ── Models ────────────────────────────────────────────────────────────────

    protected Manga newManga(String raw, String title, String cover) {
        Manga m = new Manga(Manga.buildId(id, raw), title, cover, id, name);
        m.url = abs(raw);
        m.contentType = contentType;
        return m;
    }

    protected Chapter newChapter(String mangaRaw, String rawChapter, String title, float number, long date, int index) {
        Chapter c = new Chapter(Chapter.buildId(id, rawChapter), Manga.buildId(id, mangaRaw), id, title, number, date);
        c.index = index;
        return c;
    }

    // ── Parsing helpers ───────────────────────────────────────────────────────

    /** First usable image URL of an <img>, honouring the usual lazy-load attributes. */
    protected String lazyImage(Element img) {
        if (img == null) return null;
        String[] attrs = {"data-src", "data-lazy-src", "data-cfsrc", "data-original", "src"};
        for (String a : attrs) {
            String v = img.attr(a).trim();
            if (!v.isEmpty() && !v.startsWith("data:")) return abs(v);
        }
        String set = img.attr("srcset").trim();
        if (!set.isEmpty()) {
            String first = set.split(",")[0].trim().split(" ")[0];
            if (!first.isEmpty()) return abs(first);
        }
        return null;
    }

    private static final Pattern NUM = Pattern.compile("(\\d+(?:\\.\\d+)?)");

    /** Chapter number from "Chapter 12.5 - Title"; -1 when there is none. */
    protected static float chapterNumber(String text) {
        if (text == null) return -1f;
        Matcher m = Pattern.compile("(?i)(?:chapter|chap|ch|episode|ep)\\.?\\s*(\\d+(?:\\.\\d+)?)").matcher(text);
        if (m.find()) return parseFloat(m.group(1));
        m = NUM.matcher(text);
        return m.find() ? parseFloat(m.group(1)) : -1f;
    }

    protected static float parseFloat(String s) {
        try { return Float.parseFloat(s.trim()); } catch (Exception e) { return -1f; }
    }

    private static final String[] DATE_FORMATS =
        {"MMMM dd, yyyy", "MMM dd, yyyy", "dd MMMM yyyy", "dd/MM/yyyy", "yyyy-MM-dd", "MM/dd/yyyy"};
    private static final Pattern REL = Pattern.compile(
        "(\\d+)\\s*(second|sec|min|hour|day|week|month|year)", Pattern.CASE_INSENSITIVE);

    /** "3 days ago", "March 4, 2024", "2024-03-04" -> epoch millis (0 if unknown). */
    protected static long parseDate(String text) {
        if (text == null || text.trim().isEmpty()) return 0L;
        Matcher m = REL.matcher(text);
        if (m.find()) {
            long n = Long.parseLong(m.group(1));
            String u = m.group(2).toLowerCase(Locale.ROOT);
            long unit = u.startsWith("sec") ? 1_000L : u.equals("min") ? 60_000L : u.equals("hour") ? 3_600_000L
                : u.equals("day") ? 86_400_000L : u.equals("week") ? 604_800_000L
                : u.equals("month") ? 2_592_000_000L : 31_536_000_000L;
            return System.currentTimeMillis() - n * unit;
        }
        for (String f : DATE_FORMATS) {
            try {
                java.util.Date d = new SimpleDateFormat(f, Locale.US).parse(text.trim());
                if (d != null) return d.getTime();
            } catch (Exception ignored) { }
        }
        return 0L;
    }

    protected static String statusFrom(String text) {
        String t = text == null ? "" : text.toLowerCase(Locale.ROOT);
        if (t.contains("ongoing") || t.contains("publishing")) return "ongoing";
        if (t.contains("complete") || t.contains("finished") || t.contains("ended")) return "completed";
        if (t.contains("hiatus") || t.contains("on hold") || t.contains("on-hold")) return "on-hold";
        if (t.contains("cancel") || t.contains("drop") || t.contains("discontinued")) return "cancelled";
        return "unknown";
    }
}
