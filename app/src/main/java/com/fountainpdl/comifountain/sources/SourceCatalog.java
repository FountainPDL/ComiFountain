package com.fountainpdl.comifountain.sources;

import java.util.ArrayList;
import java.util.List;

/**
 * Every site found in the ImperialReader project, and what ComiFountain does with it.
 * ACTIVE sites are registered (SourceManager); the rest are tracked in docs/SOURCES.md.
 */
public final class SourceCatalog {

    public enum Kind {
        /** Dedicated Java implementation. */
        NATIVE,
        /** Registered through the generic WordPress (Madara / MangaThemesia) engine. */
        WP_ENGINE,
        /** Generic HTML engine (GenericHtmlSource): heuristic parsing driven by a search URL template. Experimental. */
        GENERIC,
        /** Needs its own parser/API client first (not a plain WordPress theme). */
        PENDING,
        /** Not a manga/manhwa reader source (video, gallery/booru, light novel). Not planned. */
        EXCLUDED
    }

    public static final class Entry {
        public final String id, name, url, mangaPath, type;
        public final Kind kind;
        public final boolean nsfw;
        public final String note;
        /** GENERIC only: URL templates ({q} = query, {page} = page number) and one-chapter-per-title mode. */
        public String searchUrl, browseUrl;
        public boolean singleChapter;
        Entry(String id, String name, String url, Kind kind, boolean nsfw, String mangaPath, String note, String type) {
            this.id = id; this.name = name; this.url = url; this.kind = kind;
            this.nsfw = nsfw; this.mangaPath = mangaPath; this.note = note; this.type = type;
        }
    }

    private static final List<Entry> ALL = new ArrayList<>();

    private static void wp(String id, String name, String url, boolean nsfw, String path) {
        ALL.add(new Entry(id, name, url, Kind.WP_ENGINE, nsfw, path, "", ContentType.MANGA));
    }
    private static void pending(String name, String url, String note) {
        ALL.add(new Entry("", name, url, Kind.PENDING, false, null, note, ContentType.MANGA));
    }
    private static void pending(String name, String url, String note, String type, boolean nsfw) {
        ALL.add(new Entry("", name, url, Kind.PENDING, nsfw, null, note, type));
    }
    private static void nativeSrc(String id, String name, String url, String note, String type, boolean nsfw) {
        ALL.add(new Entry(id, name, url, Kind.NATIVE, nsfw, null, note, type));
    }
    private static void generic(String name, String url, String type, boolean nsfw, String search, String browse, boolean single, String note) {
        Entry e = new Entry("gen_" + name.toLowerCase().replaceAll("[^a-z0-9]+", ""), name, url, Kind.GENERIC, nsfw, null, note, type);
        e.searchUrl = search; e.browseUrl = browse; e.singleChapter = single;
        ALL.add(e);
    }
    private static void excluded(String name, String url, String note) {
        ALL.add(new Entry("", name, url, Kind.EXCLUDED, false, null, note, ContentType.MANGA));
    }

    static {
        nativeSrc("allanime", "AllManga", "https://allmanga.to", "GraphQL", ContentType.MANGA, false);
        nativeSrc("mangadex", "MangaDex", "https://mangadex.org", "Official API", ContentType.MANGA, false);
        nativeSrc("mangaread", "MangaRead", "https://www.mangaread.org", "Madara scraper", ContentType.MANGA, false);
        nativeSrc("mangapuma", "MangaPuma", "https://mangapuma.com", "HTML scraper", ContentType.MANGA, false);
        nativeSrc("ravenscans", "RavenScans", "https://ravenscans.com", "ts_reader parser", ContentType.MANGA, false);

        // WordPress sites (engine auto-detected on first use)
        wp("wp_toonily",       "Toonily",        "https://toonily.com",          false, "webtoon");
        wp("wp_kingofshojo",   "KingOfShojo",    "https://kingofshojo.com",      false, null);
        wp("wp_cocomic",       "Cocomic",        "https://cocomic.co",           false, null);
        wp("wp_rokaricomics",  "RokariComics",   "https://rokaricomics.com",     false, null);
        wp("wp_manhwaread",    "ManhwaRead",     "https://manhwaread.com",       false, null);
        wp("wp_tritinia",      "TritiniaScans",  "https://tritinia.org",         false, null);
        wp("wp_vortexscans",   "VortexScans",    "https://vortexscans.org",      false, null);
        wp("wp_thunderscans",  "ThunderScans",   "https://en-thunderscans.com",  false, null);
        wp("wp_ocecomic",      "OceComic",       "https://ocecomic.com",         false, null);
        wp("wp_roliascan",     "RoliaScans",     "https://roliascan.com",        false, null);
        wp("wp_drakecomic",    "DrakeComic",     "https://drakecomic.net",       false, null);
        wp("wp_philiascans",   "PhiliaScans",    "https://philiascans.org",      false, null);
        wp("wp_stonescape",    "StoneScape",     "https://stonescape.xyz",       false, null);
        wp("wp_demonicscans",  "DemonicScans",   "https://demonicscans.org",     false, null);
        wp("wp_asurascans",    "AsuraScans",     "https://asurascans.com",       false, null);
        // 18+ manhwa/manga (hidden until "Show 18+ content" is on)
        wp("wp_manhuaus",      "ManhuaUS",       "https://manhuaus.com",         true,  null);
        wp("wp_manhwahub",     "ManhwaHub",      "https://manhwahub.to",         true,  null);
        wp("wp_manhwa18",      "Manhwa18",       "https://manhwa18.cc",          true,  null);
        wp("wp_hentara",       "Hentara",        "https://hentara.com",          true,  null);
        wp("wp_manga18me",     "Manga18 ME",     "https://manga18.me",           true,  null);
        wp("wp_nightscan",     "NightScan",      "https://www.nightscan.net",    true,  null);

        // Need dedicated parsers/API clients (not plain WordPress themes)
        nativeSrc("comick", "Comick", "https://comick.live", "JSON API", ContentType.MANGA, false);
        generic("QiManga", "https://qimanga.com", ContentType.MANGA, false, "/search?keyword={q}", "/manga?page={page}", false, "Generic HTML engine (experimental)");
        generic("WEBTOON", "https://www.webtoons.com", ContentType.MANGA, false, "/en/search?keyword={q}", null, false, "Generic HTML engine (experimental)");
        generic("MangaK", "https://mangak.io", ContentType.MANGA, false, "/search?q={q}", "/manga?page={page}", false, "Generic HTML engine (experimental)");
        generic("MangaKatana", "https://mangakatana.com", ContentType.MANGA, false, "/?search={q}&search_by=book_name", "/manga/page/{page}", false, "Generic HTML engine (experimental)");
        generic("MangaPill", "https://mangapill.com", ContentType.MANGA, false, "/search?q={q}", null, false, "Generic HTML engine (experimental)");
        generic("MangaFreak", "https://ww3.mangafreak.me", ContentType.MANGA, false, "/Search/{q}", "/Genre/All/{page}", false, "Generic HTML engine (experimental)");
        generic("MangaBuddy", "https://mangabuddy.com", ContentType.MANGA, false, "/search?q={q}", "/popular?page={page}", false, "Generic HTML engine (experimental)");
        generic("MangaTown", "https://m.mangatown.com", ContentType.MANGA, false, "/search?name={q}", "/directory/{page}.htm", false, "Generic HTML engine (experimental)");
        generic("MangaBerri", "https://mangaberri.com", ContentType.MANGA, false, "/?s={q}", "/page/{page}/", false, "Generic HTML engine (experimental)");
        generic("MangaDot", "https://mangadot.net", ContentType.MANGA, false, "/search?q={q}", null, false, "Generic HTML engine (experimental)");
        generic("MangaBall", "https://mangaball.com", ContentType.MANGA, false, "/search?q={q}", null, false, "Generic HTML engine (experimental)");
        generic("Atsumaru", "https://atsu.moe", ContentType.MANGA, false, "/search?q={q}", null, false, "Generic HTML engine (experimental)");
        generic("Toonkotsu", "https://toonkotsu.com", ContentType.MANGA, false, "/?s={q}", "/page/{page}/", false, "Generic HTML engine (experimental)");
        generic("Tapas", "https://tapas.io", ContentType.MANGA, false, "/search?t=COMICS&q={q}", null, false, "Generic HTML engine (experimental)");
        generic("ReadComicsOnline", "https://readcomicsonline.ru", ContentType.MANGA, false, "/search?query={q}", "/comic-updates?page={page}", false, "Generic HTML engine (experimental)");
        generic("MangaFire", "https://mangafire.to", ContentType.MANGA, false, "/filter?keyword={q}", "/filter?page={page}", false, "Generic HTML engine (experimental)");
        generic("ManhwaFan", "https://www.manhwafan.com", ContentType.MANGA, false, "/?s={q}", "/page/{page}/", false, "Generic HTML engine (experimental)");
        generic("ManhwaZone", "https://manhwazone.com", ContentType.MANGA, false, "/?s={q}", "/page/{page}/", false, "Generic HTML engine (experimental)");
        generic("Mgeko", "https://www.mgeko.cc", ContentType.MANGA, false, "/search/?search={q}", "/jumbo/manga/?page={page}", false, "Generic HTML engine (experimental)");

        // Adult galleries: own Library page, only visible with "Show 18+ content"
        nativeSrc("gallery_nhentai_xxx",  "nhentai.xxx",  "https://nhentai.xxx",  "Gallery layout parser", ContentType.GALLERY, true);
        nativeSrc("gallery_imhentai_xxx", "imhentai.xxx", "https://imhentai.xxx", "Gallery layout parser", ContentType.GALLERY, true);
        generic("9hentai.so", "https://9hentai.so", ContentType.GALLERY, true, "/search?text={q}", null, true, "Generic HTML engine (experimental)");
        generic("Doujins.com", "https://doujins.com", ContentType.GALLERY, true, "/searches?words={q}", null, true, "Generic HTML engine (experimental)");
        generic("E-Hentai", "https://e-hentai.org", ContentType.GALLERY, true, "/?f_search={q}", null, true, "Generic HTML engine (experimental)");
        generic("HentaiDB", "https://hentaidb.xyz", ContentType.GALLERY, true, "/?s={q}", "/page/{page}/", true, "Generic HTML engine (experimental)");
        wp("wp_allporncomic", "AllPornComic", "https://allporncomic.com", true, "porncomic");
        generic("Hentai Cosplay", "https://hentai-cosplay-xxx.com", ContentType.GALLERY, true, "/?search={q}", "/page/{page}/", true, "Generic HTML engine (experimental)");
        generic("Pawchive", "https://pawchive.pw", ContentType.GALLERY, true, "/search?q={q}", null, true, "Generic HTML engine (experimental)");
        generic("SFM Compile", "https://sfmcompile.club", ContentType.GALLERY, true, "/?s={q}", "/page/{page}/", true, "Generic HTML engine (experimental)");
        generic("Rule34 World", "https://rule34.world", ContentType.GALLERY, true, "/search?q={q}", null, true, "Generic HTML engine (experimental)");
        generic("Rule34 Tube", "https://rule34.tube", ContentType.GALLERY, true, "/search/{q}/", null, true, "Generic HTML engine (experimental)");

        // Novels: own Library page and text reader
        nativeSrc("novel_cyrisia",   "Cyrisia",                "https://cyrisia.com",              "Catalog JSON + text chapters", ContentType.NOVEL, false);
        nativeSrc("novel_witchcult", "Witch Cult Translations", "https://witchculttranslation.com", "Re:Zero arcs", ContentType.NOVEL, false);
        generic("Baka-Tsuki", "https://www.baka-tsuki.org", ContentType.NOVEL, false, "/index.php?search={q}", null, false, "Generic HTML engine (experimental)");
        generic("NovelPing", "https://novelping.com", ContentType.NOVEL, false, "/?s={q}", "/page/{page}/", false, "Generic HTML engine (experimental)");
        generic("RoliaScans Novels", "https://roliascan.com", ContentType.NOVEL, false, "/?s={q}", null, false, "Generic HTML engine (experimental)");

        // Video: needs a video player, a different app surface
        excluded("AnimePahe, AnimeFlixer, Anikoto, AnimeParadise, Gogoanime, AnimeStream", "-", "Anime streaming (needs a video player)");
        excluded("HentaiMama, HentaiPlay, MioHentai, XAnimePorn", "-", "Adult video sites (need a video player)");
    }

    private SourceCatalog() {}

    public static List<Entry> all() { return ALL; }

    public static List<Entry> byKind(Kind k) {
        List<Entry> out = new ArrayList<>();
        for (Entry e : ALL) if (e.kind == k) out.add(e);
        return out;
    }
}
