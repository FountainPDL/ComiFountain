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
        pending("Comick",       "https://comick.live",           "JSON API (rate limited)");
        pending("QiManga",      "https://qimanga.com",           "JSON API");
        pending("WEBTOON",      "https://www.webtoons.com",      "Own HTML + mobile API");
        pending("MangaK",       "https://mangak.io",             "JSON API");
        pending("MangaKatana",  "https://mangakatana.com",       "Own HTML");
        pending("MangaPill",    "https://mangapill.com",         "Own HTML");
        pending("MangaFreak",   "https://ww3.mangafreak.me",     "Own HTML");
        pending("MangaBuddy",   "https://mangabuddy.com",        "Own HTML");
        pending("MangaTown",    "https://m.mangatown.com",       "Own HTML");
        pending("MangaBerri",   "https://mangaberri.com",        "Own HTML");
        pending("MangaDot",     "https://mangadot.net",          "Own HTML/API");
        pending("MangaBall",    "https://mangaball.com",         "Own API");
        pending("Atsumaru",     "https://atsu.moe",              "Own API + CDN");
        pending("Toonkotsu",    "https://toonkotsu.com",         "Own HTML");
        pending("Tapas",        "https://tapas.io",              "Own HTML");
        pending("ReadComicsOnline", "https://readcomicsonline.ru", "Western comics, own HTML");
        pending("MangaFire",    "https://mangafire.to",          "Own HTML + token-protected pages");
        pending("ManhwaFan",    "https://www.manhwafan.com",     "Own HTML");
        pending("ManhwaZone",   "https://manhwazone.com",        "Own HTML");
        pending("Mgeko",        "https://www.mgeko.cc",          "Own HTML");

        // Adult galleries: own Library page, only visible with "Show 18+ content"
        nativeSrc("gallery_nhentai_xxx",  "nhentai.xxx",  "https://nhentai.xxx",  "Gallery layout parser", ContentType.GALLERY, true);
        nativeSrc("gallery_imhentai_xxx", "imhentai.xxx", "https://imhentai.xxx", "Gallery layout parser", ContentType.GALLERY, true);
        pending("9hentai.so",   "https://9hentai.so",   "Own JSON API", ContentType.GALLERY, true);
        pending("Doujins.com",  "https://doujins.com",  "Own HTML", ContentType.GALLERY, true);
        pending("E-Hentai",     "https://e-hentai.org", "Own HTML + image servers", ContentType.GALLERY, true);
        pending("HentaiDB",     "https://hentaidb.xyz", "Own HTML", ContentType.GALLERY, true);
        pending("AllPornComic", "https://allporncomic.com", "Madara variant (path /comic)", ContentType.GALLERY, true);
        pending("Hentai Cosplay", "https://hentai-cosplay-xxx.com", "Photo galleries", ContentType.GALLERY, true);
        pending("Pawchive",     "https://pawchive.pw",  "Own API", ContentType.GALLERY, true);
        pending("SFM Compile",  "https://sfmcompile.club", "Own HTML", ContentType.GALLERY, true);
        pending("Rule34 World", "https://rule34.world", "Own API/CDN", ContentType.GALLERY, true);
        pending("Rule34 Tube",  "https://rule34.tube",  "Own HTML", ContentType.GALLERY, true);

        // Novels: own Library page and text reader
        nativeSrc("novel_cyrisia",   "Cyrisia",                "https://cyrisia.com",              "Catalog JSON + text chapters", ContentType.NOVEL, false);
        nativeSrc("novel_witchcult", "Witch Cult Translations", "https://witchculttranslation.com", "Re:Zero arcs", ContentType.NOVEL, false);
        pending("Baka-Tsuki",       "https://www.baka-tsuki.org", "MediaWiki parser", ContentType.NOVEL, false);
        pending("NovelPing",        "https://novelping.com",      "Own HTML", ContentType.NOVEL, false);
        pending("RoliaScans Novels", "https://roliascan.com",     "Own HTML", ContentType.NOVEL, false);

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
