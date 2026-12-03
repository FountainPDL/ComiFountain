package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import org.jsoup.Jsoup;
import org.jsoup.nodes.Document;
import org.jsoup.nodes.Element;
import java.net.URI;
import java.util.*;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Re:Zero web-novel arcs from Witch Cult Translations (table-of-contents page + translator-site chapters). */
public class WitchCultNovelSource extends BaseHttpSource {

    private static final String TOC_URL = "https://witchculttranslation.com/table-of-content/";
    private static final Pattern ARC = Pattern.compile("(?i)^arc\\s+(\\d+)\\b");
    private static final Set<String> HOSTS = new HashSet<>(Arrays.asList(
        "witchculttranslation.com", "eminenttranslations.com", "kagurojp.wordpress.com", "translationchicken.com"));

    public WitchCultNovelSource() {
        super("novel_witchcult", "Witch Cult Translations", "https://witchculttranslation.com", "en", false);
        this.contentType = ContentType.NOVEL;
    }

    private Element toc() throws Exception {
        Element c = Jsoup.parse(get(TOC_URL), TOC_URL).selectFirst("article .entry-content");
        if (c == null) throw new Exception("Witch Cult table of contents was not found");
        return c;
    }

    @Override public List<Manga> browse(int page) throws Exception {
        List<Manga> out = new ArrayList<>();
        if (page != 1) return out;
        Element content = toc();
        for (Element el : content.children()) {
            if (!el.tagName().equals("h1")) continue;
            String heading = el.text().trim();
            Matcher m = ARC.matcher(heading);
            if (!m.find()) continue;
            int arc = Integer.parseInt(m.group(1));
            boolean hasChapters = false;
            for (Chapter c : parseChapters(content, arc, "x"))
                if (c.title.toLowerCase(Locale.ROOT).startsWith("chapter") || c.title.toLowerCase(Locale.ROOT).startsWith("prologue")) {
                    hasChapters = true; break;
                }
            if (!hasChapters) continue;
            Manga manga = newManga("arc-" + arc, "Re:Zero — " + heading, null);
            manga.author = "Tappei Nagatsuki";
            manga.url = TOC_URL;
            out.add(manga);
        }
        return out;
    }

    @Override public List<Manga> search(String query, int page) throws Exception {
        List<Manga> out = new ArrayList<>();
        if (query.trim().isEmpty()) return out;
        for (Manga m : browse(page))
            if (m.title.toLowerCase(Locale.ROOT).contains(query.trim().toLowerCase(Locale.ROOT))
                || name.toLowerCase(Locale.ROOT).contains(query.trim().toLowerCase(Locale.ROOT))) out.add(m);
        return out;
    }

    @Override public Manga getMangaDetails(String raw) throws Exception {
        for (Manga m : browse(1)) if (m.getRawId().equals(raw)) { m.status = "ongoing"; return m; }
        throw new Exception("Arc not found");
    }

    @Override public List<Chapter> getChapterList(String raw) throws Exception {
        Matcher m = Pattern.compile("arc-(\\d+)$").matcher(raw);
        if (!m.find()) throw new Exception("Invalid Witch Cult arc");
        List<Chapter> out = parseChapters(toc(), Integer.parseInt(m.group(1)), raw);
        if (out.isEmpty()) throw new Exception("Witch Cult returned no readable chapters for this arc");
        return out;
    }

    private List<Chapter> parseChapters(Element content, int arc, String mangaRaw) {
        int current = 0;
        List<Chapter> out = new ArrayList<>();
        Set<String> seen = new HashSet<>();
        for (Element el : content.children()) {
            if (el.tagName().equals("h1")) {
                Matcher m = ARC.matcher(el.text().trim());
                if (m.find()) current = Integer.parseInt(m.group(1));
            }
            if (current != arc || !(el.tagName().equals("ul") || el.tagName().equals("ol"))) continue;
            for (Element link : el.select("li a[href]")) {
                String url = link.absUrl("href"), title = link.text().trim();
                try {
                    URI uri = URI.create(url);
                    String host = uri.getHost() == null ? "" : uri.getHost().toLowerCase(Locale.ROOT);
                    String path = uri.getPath() == null ? "" : uri.getPath();
                    if ("https".equals(uri.getScheme()) && HOSTS.contains(host)
                        && !path.toLowerCase(Locale.ROOT).endsWith(".pdf") && !title.isEmpty() && seen.add(url)) {
                        float n = chapterNumber(title);
                        out.add(newChapter(mangaRaw, url, title, n < 0 ? out.size() + 1 : n, 0L, out.size()));
                    }
                } catch (Exception ignored) { }
            }
        }
        return out;
    }

    @Override public String getChapterText(String mangaRaw, String chapterRaw) throws Exception {
        String host = URI.create(chapterRaw).getHost();
        host = host == null ? "" : host.toLowerCase(Locale.ROOT);
        String selector;
        switch (host) {
            case "witchculttranslation.com":
            case "kagurojp.wordpress.com":   selector = "article .entry-content"; break;
            case "eminenttranslations.com":  selector = ".reader-paged-content"; break;
            case "translationchicken.com":   selector = "article .post-content"; break;
            default: throw new Exception("Unsupported Witch Cult chapter host");
        }
        Element content = Jsoup.parse(get(chapterRaw), chapterRaw).selectFirst(selector);
        if (content == null) throw new Exception("Witch Cult chapter text was not found");
        content.select("script, style, noscript, iframe, nav, header, footer, aside, form").remove();
        boolean any = false;
        for (Element p : content.select("p")) if (!p.text().trim().isEmpty()) { any = true; break; }
        if (!any) throw new Exception("Witch Cult returned an empty chapter");
        return content.html();
    }

    @Override public List<Page> getPageList(String mangaRaw, String chapterRaw) { return new ArrayList<>(); }
}
