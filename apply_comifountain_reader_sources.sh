set -e
[ -d app/src/main ] || { echo "Run from the ComiFountain repo root"; exit 1; }
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/MainActivity.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/MainActivity.java" <<'CF_EOF_0'
package com.fountainpdl.comifountain;

import android.os.Bundle;
import android.view.View;
import android.view.WindowInsetsController;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.view.WindowCompat;
import androidx.fragment.app.Fragment;
import androidx.fragment.app.FragmentManager;
import com.fountainpdl.comifountain.databinding.ActivityMainBinding;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.fountainpdl.comifountain.ui.history.HistoryFragment;
import com.fountainpdl.comifountain.ui.library.LibraryFragment;
import com.fountainpdl.comifountain.ui.search.SearchFragment;
import com.fountainpdl.comifountain.ui.sources.SourcesFragment;
import com.fountainpdl.comifountain.ui.updates.UpdatesFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsFragment;

public class MainActivity extends AppCompatActivity {
    private ActivityMainBinding binding;
    public static final String TAG_LIBRARY  = "library";
    public static final String TAG_SEARCH   = "search";
    public static final String TAG_SOURCES  = "sources";
    public static final String TAG_UPDATES  = "updates";
    public static final String TAG_SETTINGS = "settings";
    public static final String TAG_HISTORY  = "history";

    @Override protected void onCreate(Bundle saved) {
        ThemeHelper.applyTheme(this);
        super.onCreate(saved);
        WindowCompat.setDecorFitsSystemWindows(getWindow(), true);
        binding = ActivityMainBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        setupNav();
        // The bottom bar is visible exactly when no detail/reader page is stacked on top.
        // (popBackStack() is asynchronous, so the count must be read from this listener, never right after the call.)
        getSupportFragmentManager().addOnBackStackChangedListener(this::syncNavVisibility);
        syncNavVisibility();
        getOnBackPressedDispatcher().addCallback(this, new androidx.activity.OnBackPressedCallback(true) {
            @Override public void handleOnBackPressed() {
                FragmentManager fm = getSupportFragmentManager();
                if (fm.getBackStackEntryCount() > 0) { fm.popBackStack(); return; }
                if (binding.bottomNav.getSelectedItemId() != R.id.nav_library) {
                    binding.bottomNav.setSelectedItemId(R.id.nav_library);
                    return;
                }
                setEnabled(false);
                getOnBackPressedDispatcher().onBackPressed();
            }
        });
        if (saved == null) { showFragment(TAG_LIBRARY); autoUpdateLibrary(); }
    }

    /** At most every 6 hours, refresh all library titles in the background. */
    private void autoUpdateLibrary() {
        android.content.SharedPreferences sp = getSharedPreferences("cf_meta", MODE_PRIVATE);
        long last = sp.getLong("last_library_update", 0);
        if (System.currentTimeMillis() - last < 6L * 60 * 60 * 1000) return;
        sp.edit().putLong("last_library_update", System.currentTimeMillis()).apply();
        new com.fountainpdl.comifountain.search.LibraryUpdater(this,
            ((ComiFountainApp) getApplication()).getRepository()).run(null);
    }

    private void setupNav() {
        binding.bottomNav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == R.id.nav_library)  { showFragment(TAG_LIBRARY);  return true; }
            if (id == R.id.nav_search)   { showFragment(TAG_SEARCH);   return true; }
            if (id == R.id.nav_sources)  { showFragment(TAG_SOURCES);  return true; }
            if (id == R.id.nav_updates)  { showFragment(TAG_UPDATES);  return true; }
            if (id == R.id.nav_settings) { showFragment(TAG_SETTINGS); return true; }
            return false;
        });
    }

    private void syncNavVisibility() {
        boolean stacked = getSupportFragmentManager().getBackStackEntryCount() > 0;
        binding.bottomNav.setVisibility(stacked ? View.GONE : View.VISIBLE);
        if (!stacked) showSystemBars();
    }

    public void showFragment(String tag) {
        FragmentManager fm = getSupportFragmentManager();
        // clear stacked pages first, synchronously, so they cannot be restored on top of the new tab
        fm.popBackStackImmediate(null, FragmentManager.POP_BACK_STACK_INCLUSIVE);
        Fragment f = fm.findFragmentByTag(tag);
        if (f == null) f = make(tag);
        fm.beginTransaction().replace(R.id.fragment_container, f, tag).commit();
    }

    public void pushFragment(Fragment f, String tag) {
        getSupportFragmentManager().beginTransaction()
            .replace(R.id.fragment_container, f, tag)
            .addToBackStack(tag).commit();
    }

    private Fragment make(String tag) {
        switch (tag) {
            case TAG_LIBRARY:  return new LibraryFragment();
            case TAG_SEARCH:   return new SearchFragment();
            case TAG_SOURCES:  return new SourcesFragment();
            case TAG_UPDATES:  return new UpdatesFragment();
            case TAG_SETTINGS: return new SettingsFragment();
            case TAG_HISTORY:  return new HistoryFragment();
            default:           return new LibraryFragment();
        }
    }

    public void hideSystemBars() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R) {
            getWindow().getInsetsController().hide(
                android.view.WindowInsets.Type.statusBars() |
                android.view.WindowInsets.Type.navigationBars());
            getWindow().getInsetsController().setSystemBarsBehavior(
                WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        }
    }

    public void showSystemBars() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R)
            getWindow().getInsetsController().show(
                android.view.WindowInsets.Type.statusBars() |
                android.view.WindowInsets.Type.navigationBars());
    }
}
CF_EOF_0
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/network/HttpClient.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/network/HttpClient.java" <<'CF_EOF_1'
package com.fountainpdl.comifountain.network;

import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.logging.HttpLoggingInterceptor;
import java.util.concurrent.TimeUnit;

public class HttpClient {
    private static volatile OkHttpClient instance;

    public static OkHttpClient get() {
        if (instance == null) {
            synchronized (HttpClient.class) {
                if (instance == null) {
                    HttpLoggingInterceptor logging = new HttpLoggingInterceptor();
                    logging.setLevel(HttpLoggingInterceptor.Level.BASIC);
                    instance = new OkHttpClient.Builder()
                        .callTimeout(40, TimeUnit.SECONDS)
                        .connectTimeout(15, TimeUnit.SECONDS)
                        .readTimeout(30, TimeUnit.SECONDS)
                        .writeTimeout(30, TimeUnit.SECONDS)
                        .addInterceptor(chain -> {
                            Request req = chain.request().newBuilder()
                                .header("User-Agent", "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36")
                                .header("Accept-Language", "en-US,en;q=0.9")
                                .build();
                            return chain.proceed(req);
                        })
                        .addInterceptor(logging)
                        .build();
                }
            }
        }
        return instance;
    }
}
CF_EOF_1
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/search/GlobalSearch.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/search/GlobalSearch.java" <<'CF_EOF_2'
package com.fountainpdl.comifountain.search;

import android.os.Handler;
import android.os.Looper;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.SourceHit;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.sources.Source;
import com.fountainpdl.comifountain.util.TitleMatcher;
import java.util.*;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Streaming-style search: ask every enabled source at once and merge the answers so each WORK shows up once,
 * with the list of sources that carry it. Results arrive progressively (fast sources first).
 */
public class GlobalSearch {

    /** One work, possibly carried by several sources. */
    public static class Result {
        public String title;
        public String cover;
        public String contentType = ContentType.MANGA;
        public final List<SourceHit> hits = new ArrayList<>();
        /** Higher = better match for the query (used for ordering). */
        public double score;

        public boolean hasSource(String sourceId) {
            for (SourceHit h : hits) if (h.sourceId.equals(sourceId)) return true;
            return false;
        }
    }

    public interface Listener {
        /** Called on the main thread after each source answers. */
        void onResults(List<Result> merged, int sourcesDone, int sourcesTotal, List<String> failedSources);
        void onFinished(List<Result> merged, List<String> failedSources);
    }

    private static final int THREADS = 16;
    private final Handler main = new Handler(Looper.getMainLooper());
    private ExecutorService pool;
    private volatile int generation = 0;

    /** Query all sources. An empty query browses the latest titles ("featured"). */
    public synchronized void start(String query, List<Source> sources, int page, Listener listener) {
        cancel();
        final int gen = ++generation;
        final String q = query == null ? "" : query.trim();
        final List<Result> groups = new ArrayList<>();
        final List<String> failed = Collections.synchronizedList(new ArrayList<>());
        final AtomicInteger done = new AtomicInteger();
        final int total = sources.size();
        if (total == 0) {
            main.post(() -> listener.onFinished(new ArrayList<>(), failed));
            return;
        }
        pool = Executors.newFixedThreadPool(THREADS);
        for (Source s : sources) {
            pool.execute(() -> {
                List<Manga> found = null;
                try {
                    found = q.isEmpty() ? s.browse(page) : s.search(q, page);
                } catch (Exception e) {
                    failed.add(s.getName());
                }
                if (gen != generation) return; // a newer search replaced this one
                List<Result> snapshot;
                synchronized (groups) {
                    if (found != null) merge(groups, s, found, q);
                    snapshot = sorted(groups);
                }
                int d = done.incrementAndGet();
                main.post(() -> {
                    if (gen != generation) return;
                    listener.onResults(snapshot, d, total, new ArrayList<>(failed));
                    if (d == total) listener.onFinished(snapshot, new ArrayList<>(failed));
                });
            });
        }
    }

    public synchronized void cancel() {
        generation++;
        if (pool != null) { pool.shutdownNow(); pool = null; }
    }

    // ── merging ───────────────────────────────────────────────────────────────

    /** Adds one source's answers to the groups: same work (same type + matching title) -> same group. */
    static void merge(List<Result> groups, Source source, List<Manga> found, String query) {
        String type = ContentType.normalize(source.getContentType());
        boolean heuristic = source.getId().startsWith("gen_");   // generic parsers also pick up sidebar links: keep only relevant ones
        for (Manga m : found) {
            if (m == null || m.title == null || m.title.trim().isEmpty()) continue;
            if (heuristic && !query.isEmpty() && !relevant(query, m.title)) continue;
            Result target = null;
            for (Result g : groups) {
                if (g.contentType.equals(type) && TitleMatcher.sameTitle(g.title, m.title)) { target = g; break; }
            }
            if (target == null) {
                target = new Result();
                target.title = m.title.trim();
                target.contentType = type;
                groups.add(target);
            }
            if (target.hasSource(source.getId())) continue; // a source listing the same work twice
            if (target.cover == null && m.cover != null) target.cover = m.cover;
            SourceHit hit = SourceHit.from(m);
            if (hit.sourceId == null) hit.sourceId = source.getId();
            if (hit.sourceName == null) hit.sourceName = source.getName();
            target.hits.add(hit);
            target.score = Math.max(target.score, query.isEmpty() ? 0 : TitleMatcher.similarity(query, m.title));
        }
    }

    private static boolean relevant(String query, String title) {
        if (TitleMatcher.similarity(query, title) >= 0.3) return true;
        String t = TitleMatcher.normalize(title);
        for (String w : TitleMatcher.normalize(query).split(" ")) if (w.length() > 2 && t.contains(w)) return true;
        return false;
    }

    /** Best matches first; among equals, the work carried by more sources comes first. */
    static List<Result> sorted(List<Result> groups) {
        List<Result> copy = new ArrayList<>(groups);
        Collections.sort(copy, (a, b) -> {
            int byScore = Double.compare(b.score, a.score);
            if (Math.abs(a.score - b.score) > 0.05) return byScore;
            return Integer.compare(b.hits.size(), a.hits.size());
        });
        return copy;
    }
}
CF_EOF_2
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/sources/ComickSource.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/sources/ComickSource.java" <<'CF_EOF_3'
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
CF_EOF_3
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/sources/GenericHtmlSource.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/sources/GenericHtmlSource.java" <<'CF_EOF_4'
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
CF_EOF_4
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/sources/SourceCatalog.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/sources/SourceCatalog.java" <<'CF_EOF_5'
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
CF_EOF_5
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/sources/SourceManager.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/sources/SourceManager.java" <<'CF_EOF_6'
package com.fountainpdl.comifountain.sources;

import android.content.Context;
import com.fountainpdl.comifountain.data.db.AppDatabase;
import com.fountainpdl.comifountain.data.model.CustomSource;
import com.fountainpdl.comifountain.network.GlideManager;
import com.fountainpdl.comifountain.preference.AppPreferences;
import java.util.*;
import java.util.concurrent.*;

/**
 * Thread-safe registry of every source. This is the only place sources are looked up
 * (the old SourceRegistry duplicate was removed: it did not know MangaRead or custom sources, so
 * the detail screen and reader failed for them).
 */
public class SourceManager {
    private static volatile SourceManager instance;
    private final Context context;
    private final AppPreferences prefs;
    private final Map<String, Source> sources = Collections.synchronizedMap(new LinkedHashMap<>());
    private final ExecutorService exec = Executors.newSingleThreadExecutor();

    private SourceManager(Context ctx) {
        this.context = ctx.getApplicationContext();
        this.prefs   = AppPreferences.getInstance(context);

        register(new AllMangaSource());
        register(new MangaDexSource());
        register(new MangaReadSource());
        register(new MangaPumaSource());
        register(new RavenScansSource());
        register(new ComickSource());
        for (SourceCatalog.Entry e : SourceCatalog.byKind(SourceCatalog.Kind.WP_ENGINE))
            register(new WpEngineSource(e.id, e.name, e.url, e.nsfw, e.mangaPath));
        for (SourceCatalog.Entry e : SourceCatalog.byKind(SourceCatalog.Kind.GENERIC))
            register(new GenericHtmlSource(e));
        register(new GallerySource("gallery_nhentai_xxx", "nhentai.xxx", "https://nhentai.xxx", "g", "g"));
        register(new GallerySource("gallery_imhentai_xxx", "imhentai.xxx", "https://imhentai.xxx", "gallery", "view"));
        register(new CyrisiaNovelSource());
        register(new WitchCultNovelSource());
        register(new LocalSource(context));

        exec.execute(() -> {
            try {
                for (CustomSource cs : AppDatabase.getInstance(context).customSourceDao().getAllEnabledSync())
                    register(new CustomUrlSource(cs), "custom_" + cs.id);
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public static SourceManager getInstance(Context ctx) {
        if (instance == null) synchronized (SourceManager.class) {
            if (instance == null) instance = new SourceManager(ctx.getApplicationContext());
        }
        return instance;
    }

    public void register(Source s) { register(s, s.getId()); }

    private void register(Source s, String key) {
        sources.put(key, s);
        try { GlideManager.registerSite(s.getBaseUrl()); } catch (Exception ignored) { }
    }

    public Source getById(String id) { return sources.get(id); }

    /** Every registered source, including disabled and 18+ ones. */
    public List<Source> getAll() { return new ArrayList<>(sources.values()); }

    /** What the user may see: 18+ sources only when "Show 18+ content" is on. */
    public List<Source> getVisible() {
        boolean adult = prefs.isShow18Plus();
        List<Source> out = new ArrayList<>();
        for (Source s : getAll()) if (adult || !s.isNsfw()) out.add(s);
        return out;
    }

    /** Visible and switched on: the set used for browsing and global search. */
    public List<Source> getEnabled() {
        Set<String> off = prefs.getDisabledSources();
        List<Source> out = new ArrayList<>();
        for (Source s : getVisible()) if (!off.contains(s.getId())) out.add(s);
        return out;
    }

    /** Enabled sources the all-sources search should query. */
    public List<Source> getSearchable() {
        List<Source> out = new ArrayList<>();
        for (Source s : getEnabled()) if (s.supportsGlobalSearch()) out.add(s);
        return out;
    }

    public boolean isEnabled(String id) { return !prefs.getDisabledSources().contains(id); }
    public void setEnabled(String id, boolean enabled) { prefs.setSourceEnabled(id, enabled); }

    public List<Source> getCustom() {
        List<Source> l = new ArrayList<>();
        synchronized (sources) {
            for (Map.Entry<String, Source> e : sources.entrySet())
                if (e.getKey().startsWith("custom_")) l.add(e.getValue());
        }
        return l;
    }

    public Source getDefault() {
        Source s = sources.get(prefs.getDefaultSource());
        if (s != null) return s;
        synchronized (sources) { for (Source any : sources.values()) return any; }
        return null;
    }

    public void addCustomSource(CustomSource cs, Runnable onDone) {
        exec.execute(() -> {
            try {
                AppDatabase.getInstance(context).customSourceDao().insert(cs);
                register(new CustomUrlSource(cs), "custom_" + cs.id);
                if (onDone != null) onDone.run();
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public void removeCustomSource(String id) {
        sources.remove(id);
        String dbId = id.replace("custom_", "");
        exec.execute(() -> {
            try {
                CustomSource cs = AppDatabase.getInstance(context).customSourceDao().getById(dbId);
                if (cs != null) AppDatabase.getInstance(context).customSourceDao().delete(cs);
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public void updateCustomSourceUrl(String id, String url) {
        String dbId = id.replace("custom_", "");
        exec.execute(() -> {
            try { AppDatabase.getInstance(context).customSourceDao().updateUrl(dbId, url); }
            catch (Exception e) { e.printStackTrace(); }
        });
    }
}
CF_EOF_6
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/ui/detail/ChapterListAdapter.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/detail/ChapterListAdapter.java" <<'CF_EOF_7'
package com.fountainpdl.comifountain.ui.detail;

import android.view.*;
import androidx.annotation.NonNull;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageButton;
import android.widget.TextView;
import androidx.recyclerview.widget.DiffUtil;
import androidx.recyclerview.widget.ListAdapter;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Chapter;
import java.text.SimpleDateFormat;
import java.util.*;

public class ChapterListAdapter extends ListAdapter<Chapter, ChapterListAdapter.VH> {
    public interface Listener { void onRead(Chapter c); void onDownload(Chapter c); default void onPickSource(Chapter c) {} }

    private java.util.Map<String, Integer> sourceCounts = new java.util.HashMap<>();
    public void setSourceCounts(java.util.Map<String, Integer> m) { sourceCounts = m; notifyDataSetChanged(); }

    private final Listener listener;
    private static final SimpleDateFormat FMT = new SimpleDateFormat("MMM dd, yyyy", Locale.US);

    public ChapterListAdapter(Listener l) { super(DIFF); this.listener = l; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_chapter, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Chapter c = getItem(pos);
        h.title.setText(c.displayName());
        h.title.setAlpha(c.isRead ? 0.4f : 1.0f);
        h.date.setText(c.date > 0 ? FMT.format(new Date(c.date)) : "");
        h.bookmark.setVisibility(c.bookmarked ? View.VISIBLE : View.GONE);
        h.downloaded.setVisibility(c.isDownloaded() ? View.VISIBLE : View.GONE);
        Integer n = sourceCounts.get(c.id);
        // always offer the per-episode source picker (like choosing a server)
        h.sources.setVisibility(View.VISIBLE);
        h.sources.setText((n == null ? 1 : n) + ((n == null || n == 1) ? " source ▾" : " sources ▾"));
        h.sources.setOnClickListener(v -> listener.onPickSource(c));
        h.itemView.setOnClickListener(v -> listener.onRead(c));
        h.itemView.setOnLongClickListener(v -> { listener.onPickSource(c); return true; });
        h.downloadBtn.setOnClickListener(v -> listener.onDownload(c));
    }

    static class VH extends RecyclerView.ViewHolder {
        TextView title, date, sources; ImageButton downloadBtn; View bookmark, downloaded;
        VH(View v) { super(v);
            title       = v.findViewById(R.id.chapter_title);
            date        = v.findViewById(R.id.chapter_date);
            sources     = v.findViewById(R.id.chapter_sources);
            downloadBtn = v.findViewById(R.id.chapter_download_btn);
            bookmark    = v.findViewById(R.id.chapter_bookmark_icon);
            downloaded  = v.findViewById(R.id.chapter_download_icon); }
    }

    private static final DiffUtil.ItemCallback<Chapter> DIFF = new DiffUtil.ItemCallback<Chapter>() {
        @Override public boolean areItemsTheSame(@NonNull Chapter a, @NonNull Chapter b) { return a.id.equals(b.id); }
        @Override public boolean areContentsTheSame(@NonNull Chapter a, @NonNull Chapter b) {
            return a.isRead == b.isRead && a.bookmarked == b.bookmarked && a.isDownloaded() == b.isDownloaded(); }
    };
}
CF_EOF_7
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailFragment.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailFragment.java" <<'CF_EOF_8'
package com.fountainpdl.comifountain.ui.detail;

import android.os.Bundle;
import android.text.Html;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.databinding.FragmentMangaDetailBinding;
import com.fountainpdl.comifountain.network.GlideManager;
import com.fountainpdl.comifountain.sources.*;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import com.fountainpdl.comifountain.ui.reader.NovelReaderFragment;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import java.util.*;

public class MangaDetailFragment extends Fragment {

    private static final String ARG = "manga_id";
    private FragmentMangaDetailBinding binding;
    private MangaDetailViewModel vm;
    private ChapterListAdapter adapter;
    private String mangaId;
    private List<MangaSource> currentSources = new ArrayList<>();
    private List<Chapter> currentChapters = new ArrayList<>();
    private String contentType = ContentType.MANGA;

    public static MangaDetailFragment newInstance(String id) {
        MangaDetailFragment f = new MangaDetailFragment();
        Bundle b = new Bundle(); b.putString(ARG, id); f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        mangaId = getArguments() != null ? getArguments().getString(ARG) : "";
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentMangaDetailBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(this).get(MangaDetailViewModel.class);
        vm.init(mangaId);

        binding.detailBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.libraryBtn.setOnClickListener(v -> vm.toggleLibrary());
        binding.sourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.moreSourcesBtn.setOnClickListener(v -> {
            ToastManager.show(requireContext(), "Searching other sources…");
            vm.findMoreSources();
        });
        binding.continueBtn.setOnClickListener(v -> continueReading());
        binding.detailDescription.setOnClickListener(v ->
            binding.detailDescription.setMaxLines(binding.detailDescription.getMaxLines() == 4 ? Integer.MAX_VALUE : 4));

        adapter = new ChapterListAdapter(new ChapterListAdapter.Listener() {
            @Override public void onRead(Chapter c)       { openReader(c, vm.sourceFilter.getValue()); }
            @Override public void onDownload(Chapter c)   { download(c); }
            @Override public void onPickSource(Chapter c) { pickSourceForChapter(c); }
        });
        binding.chapterRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.chapterRecycler.setAdapter(adapter);

        vm.manga.observe(getViewLifecycleOwner(), m -> {
            if (m == null) return;
            contentType = ContentType.normalize(m.contentType);
            binding.detailTitle.setText(m.title);
            binding.detailAuthor.setText(m.author != null && !m.author.isEmpty() ? m.author : "Unknown");
            binding.detailStatus.setText(m.status != null ? capitalize(m.status) : "");
            if (m.description != null && !m.description.isEmpty())
                binding.detailDescription.setText(Html.fromHtml(m.description, Html.FROM_HTML_MODE_COMPACT));
            GlideManager.loadCover(requireContext(), m.cover, binding.detailCover);
            binding.libraryBtn.setText(m.inLibrary ? "✓ In Library" : "Add to Library");
        });

        vm.chapters.observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            currentChapters = list;
            adapter.submitList(new ArrayList<>(list));
            binding.chapterCount.setText(list.size() + " chapters");
            boolean busy = Boolean.TRUE.equals(vm.refreshing.getValue());
            binding.emptyChapters.setVisibility(list.isEmpty() && !busy ? View.VISIBLE : View.GONE);
            updateContinueLabel();
        });

        vm.sources.observe(getViewLifecycleOwner(), list -> {
            currentSources = list == null ? new ArrayList<>() : list;
            updateSourceButton();
        });
        vm.sourceFilter.observe(getViewLifecycleOwner(), f -> updateSourceButton());
        vm.chapterSourceCounts.observe(getViewLifecycleOwner(), m -> { if (m != null) adapter.setSourceCounts(m); });

        vm.refreshing.observe(getViewLifecycleOwner(), b ->
            binding.detailProgress.setVisibility(Boolean.TRUE.equals(b) ? View.VISIBLE : View.GONE));
        vm.message.observe(getViewLifecycleOwner(), msg -> {
            if (msg != null && !msg.isEmpty()) ToastManager.showLong(requireContext(), msg);
        });
    }

    private void updateSourceButton() {
        String f = vm.sourceFilter.getValue();
        String label = "Auto (" + currentSources.size() + " sources)";
        if (f != null) for (MangaSource s : currentSources)
            if (s.sourceId.equals(f)) { label = s.sourceTitle != null ? sourceName(s) : f; break; }
        binding.sourceBtn.setText("Source: " + label);
    }

    private String sourceName(MangaSource s) {
        Source src = SourceManager.getInstance(requireContext()).getById(s.sourceId);
        return src != null ? src.getName() : s.sourceId;
    }

    private void showSourcePicker() {
        if (currentSources.isEmpty()) { ToastManager.show(requireContext(), "No sources yet"); return; }
        List<String> labels = new ArrayList<>();
        labels.add("Auto — best available, falls back automatically");
        for (MangaSource s : currentSources)
            labels.add(sourceName(s) + " · " + s.chapterCount + " ch" + (s.failed ? " · unavailable" : ""));
        new AlertDialog.Builder(requireContext())
            .setTitle("Choose source")
            .setItems(labels.toArray(new String[0]), (d, which) ->
                vm.chooseSource(which == 0 ? null : currentSources.get(which - 1).sourceId))
            .show();
    }

    /** Every source carrying the title is listed; ones that lack this chapter are greyed out. */
    private void pickSourceForChapter(Chapter c) {
        vm.sourcesOfChapter(c.id, have -> {
            if (!isAdded()) return;
            java.util.Set<String> ids = new java.util.HashSet<>();
            if (have != null) for (ChapterSource cs : have) ids.add(cs.sourceId);
            final List<MangaSource> all = new ArrayList<>(currentSources);
            if (all.isEmpty()) { ToastManager.show(requireContext(), "No sources yet"); return; }
            android.widget.ArrayAdapter<MangaSource> ad = new android.widget.ArrayAdapter<MangaSource>(
                    requireContext(), android.R.layout.simple_list_item_1, all) {
                @NonNull @Override public View getView(int pos, View cv, @NonNull ViewGroup parent) {
                    android.widget.TextView tv = (android.widget.TextView) super.getView(pos, cv, parent);
                    MangaSource ms = getItem(pos);
                    Source s = SourceManager.getInstance(requireContext()).getById(ms.sourceId);
                    boolean ok = ids.contains(ms.sourceId);
                    String lang = s != null && s.getLang() != null ? "  [" + s.getLang().toUpperCase() + "]" : "";
                    tv.setText(sourceName(ms) + lang + (ok ? "" : "  — not available for this chapter"));
                    tv.setAlpha(ok ? 1f : 0.45f);
                    return tv;
                }
                @Override public boolean isEnabled(int pos) { return ids.contains(getItem(pos).sourceId); }
                @Override public boolean areAllItemsEnabled() { return false; }
            };
            new AlertDialog.Builder(requireContext())
                .setTitle(c.displayName() + " — read from")
                .setAdapter(ad, (d, which) -> openReader(c, all.get(which).sourceId))
                .show();
        });
    }

    private void download(Chapter c) {
        if (ContentType.NOVEL.equals(contentType)) { ToastManager.show(requireContext(), "Novel downloads aren't supported yet"); return; }
        android.content.Context app = requireContext().getApplicationContext();
        ToastManager.show(app, "Downloading " + c.displayName());
        com.fountainpdl.comifountain.download.DownloadManager.getInstance(app).download(mangaId, c, vm.sourceFilter.getValue(),
            new com.fountainpdl.comifountain.download.DownloadManager.DownloadCallback() {
                @Override public void onProgress(int d, int t) {}
                @Override public void onComplete(Chapter ch) { ToastManager.show(app, "Downloaded " + ch.displayName()); }
                @Override public void onError(Chapter ch, String e) { ToastManager.showLong(app, "Download failed: " + e); }
            });
    }

    private void continueReading() {
        Chapter target = null;
        // list is newest-first; the first unread from the oldest end is the "continue" chapter
        for (int i = currentChapters.size() - 1; i >= 0; i--) {
            if (!currentChapters.get(i).isRead) { target = currentChapters.get(i); break; }
        }
        if (target == null && !currentChapters.isEmpty()) target = currentChapters.get(0);
        if (target != null) openReader(target, vm.sourceFilter.getValue());
    }

    private void updateContinueLabel() {
        boolean any = false, all = !currentChapters.isEmpty();
        for (Chapter c : currentChapters) { if (c.isRead) any = true; else all = false; }
        binding.continueBtn.setVisibility(currentChapters.isEmpty() ? View.GONE : View.VISIBLE);
        binding.continueBtn.setText(all ? "Read again" : any ? "Continue reading" : "Start reading");
    }

    private void openReader(Chapter chapter, @Nullable String forcedSource) {
        if (!(getActivity() instanceof MainActivity)) return;
        Fragment f = ContentType.NOVEL.equals(contentType)
            ? NovelReaderFragment.newInstance(mangaId, chapter.id, forcedSource)
            : ReaderFragment.newInstance(mangaId, chapter.id, forcedSource);
        ((MainActivity) getActivity()).pushFragment(f, "reader_" + chapter.id);
    }

    private String capitalize(String s) {
        return s == null || s.isEmpty() ? s : Character.toUpperCase(s.charAt(0)) + s.substring(1);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_8
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/ui/reader/PageAdapter.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/PageAdapter.java" <<'CF_EOF_9'
package com.fountainpdl.comifountain.ui.reader;

import android.view.*;
import android.widget.ProgressBar;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.recyclerview.widget.RecyclerView;
import com.bumptech.glide.Glide;
import com.bumptech.glide.load.DataSource;
import com.bumptech.glide.load.engine.DiskCacheStrategy;
import com.bumptech.glide.load.engine.GlideException;
import com.bumptech.glide.request.RequestListener;
import com.bumptech.glide.request.target.Target;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.*;

/** One zoomable page per ViewPager2 item (left-to-right, right-to-left and vertical paged modes). */
public class PageAdapter extends RecyclerView.Adapter<PageAdapter.VH> {

    public interface TapListener { void onTap(float xFraction, float yFraction); }

    private List<Page> pages = new ArrayList<>();
    private boolean grayscale, invert;
    private TapListener tapListener;

    public void setPages(List<Page> p)   { pages = p != null ? p : new ArrayList<>(); notifyDataSetChanged(); }
    public void setFilters(boolean gray, boolean inv) { grayscale = gray; invert = inv; notifyDataSetChanged(); }
    public void setTapListener(TapListener l) { tapListener = l; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_reader_page, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Page page = pages.get(pos);
        h.progress.setVisibility(View.VISIBLE);
        h.error.setVisibility(View.GONE);
        h.image.setScale(1f, false);
        ReaderFilters.apply(h.image, grayscale, invert);

        // PhotoView swallows touches, so taps have to come from it (a parent touch listener never sees them)
        h.image.setOnViewTapListener((v, x, y) -> {
            if (tapListener != null && v.getWidth() > 0 && v.getHeight() > 0)
                tapListener.onTap(x / v.getWidth(), y / v.getHeight());
        });
        h.error.setOnClickListener(v -> onBindViewHolder(h, h.getBindingAdapterPosition() >= 0 ? h.getBindingAdapterPosition() : pos));

        Glide.with(h.image.getContext())
            .load(GlideManager.target(page.getLoadPath(), page.referer))
            .diskCacheStrategy(DiskCacheStrategy.ALL)
            .listener(new RequestListener<android.graphics.drawable.Drawable>() {
                @Override public boolean onLoadFailed(@Nullable GlideException e, Object m,
                        Target<android.graphics.drawable.Drawable> t, boolean f) {
                    h.progress.setVisibility(View.GONE); h.error.setVisibility(View.VISIBLE); return false; }
                @Override public boolean onResourceReady(android.graphics.drawable.Drawable r, Object m,
                        Target<android.graphics.drawable.Drawable> t, DataSource d, boolean f) {
                    h.progress.setVisibility(View.GONE); return false; }
            }).into(h.image);
    }

    @Override public void onViewRecycled(@NonNull VH h) {
        Glide.with(h.image.getContext()).clear(h.image);
    }

    @Override public int getItemCount() { return pages.size(); }

    static class VH extends RecyclerView.ViewHolder {
        final com.github.chrisbanes.photoview.PhotoView image;
        final ProgressBar progress; final View error;
        VH(View v) { super(v);
            image    = v.findViewById(R.id.page_image);
            progress = v.findViewById(R.id.page_progress);
            error    = v.findViewById(R.id.page_error); }
    }
}
CF_EOF_9
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderFilters.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderFilters.java" <<'CF_EOF_10'
package com.fountainpdl.comifountain.ui.reader;

import android.graphics.ColorMatrix;
import android.graphics.ColorMatrixColorFilter;
import android.widget.ImageView;

/** Grayscale / invert colour filters shared by every reading mode. */
final class ReaderFilters {
    private ReaderFilters() {}

    static void apply(ImageView iv, boolean grayscale, boolean invert) {
        if (!grayscale && !invert) { iv.clearColorFilter(); return; }
        ColorMatrix cm = new ColorMatrix();
        if (grayscale) cm.setSaturation(0);
        if (invert) {
            ColorMatrix inv = new ColorMatrix(new float[]{
                -1, 0, 0, 0, 255,
                 0,-1, 0, 0, 255,
                 0, 0,-1, 0, 255,
                 0, 0, 0, 1, 0});
            cm.postConcat(inv);
        }
        iv.setColorFilter(new ColorMatrixColorFilter(cm));
    }
}
CF_EOF_10
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderFragment.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderFragment.java" <<'CF_EOF_11'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.viewpager2.widget.ViewPager2;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.databinding.FragmentReaderBinding;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import java.util.*;

/**
 * Reader for every mode:
 *  ltr / rtl / vertical  -> ViewPager2 of zoomable pages (rtl lists pages in reverse, so layout direction never matters)
 *  webtoon / vertical-gaps -> continuous RecyclerView strip
 */
public class ReaderFragment extends Fragment {

    private static final String ARG_MANGA   = "manga_id";
    private static final String ARG_CHAPTER = "chapter_id";
    private static final String ARG_SOURCE  = "source_id";
    private static final long   AUTO_HIDE_MS = 4000;

    private FragmentReaderBinding binding;
    private ReaderViewModel vm;
    private PageAdapter    pagerAdapter;
    private WebtoonAdapter webtoonAdapter;
    private LinearLayoutManager webtoonLayout;

    private boolean barsVisible = false;
    private boolean webtoon = false, rtl = false, vertical = false;
    private String  mangaId, chapterId, forcedSource;
    private List<Page> pages = new ArrayList<>();
    private int pendingPage = 0;        // page to show once the (re)loaded pages arrive
    private int currentLogical = 0;     // 0-based page number in reading order
    private boolean updatingUi = false; // true while we move the slider/pager ourselves

    private final android.os.Handler handler = new android.os.Handler(android.os.Looper.getMainLooper());
    private final Runnable autoHide = () -> { if (binding != null && barsVisible) hideBars(); };

    public static ReaderFragment newInstance(String mangaId, String chapterId) {
        return newInstance(mangaId, chapterId, null);
    }

    public static ReaderFragment newInstance(String mangaId, String chapterId, @Nullable String forcedSource) {
        ReaderFragment f = new ReaderFragment();
        Bundle b = new Bundle();
        if (forcedSource != null) b.putString(ARG_SOURCE, forcedSource);
        b.putString(ARG_MANGA, mangaId);
        b.putString(ARG_CHAPTER, chapterId);
        f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        Bundle a = getArguments();
        if (a != null) {
            mangaId = a.getString(ARG_MANGA);
            chapterId = a.getString(ARG_CHAPTER);
            forcedSource = a.getString(ARG_SOURCE);
        }
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentReaderBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(this).get(ReaderViewModel.class);
        AppPreferences prefs = AppPreferences.getInstance(requireContext());

        if (prefs.isKeepScreen())
            requireActivity().getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).hideSystemBars();

        String mode = prefs.getReadingMode();
        webtoon  = "webtoon".equals(mode) || "vertical-gaps".equals(mode);
        rtl      = "rtl".equals(mode);
        vertical = "vertical".equals(mode);

        if (webtoon) setupWebtoon(prefs, "vertical-gaps".equals(mode) ? 8 : 0);
        else         setupPager(prefs);

        setupControls();
        observeViewModel();

        // a freshly opened chapter always starts at the top; resume point is applied once pages arrive
        vm.load(mangaId, chapterId, forcedSource);
        showBars(); // show controls briefly so the user can always find Back / Source / Settings
    }

    // ── Paged modes ───────────────────────────────────────────────────────────

    private void setupPager(AppPreferences prefs) {
        binding.readerPager.setVisibility(View.VISIBLE);
        binding.webtoonRecycler.setVisibility(View.GONE);

        pagerAdapter = new PageAdapter();
        pagerAdapter.setFilters(prefs.isGrayscale(), prefs.isInvert());
        pagerAdapter.setTapListener(this::onPageTap);

        binding.readerPager.setOrientation(vertical ? ViewPager2.ORIENTATION_VERTICAL : ViewPager2.ORIENTATION_HORIZONTAL);
        binding.readerPager.setOffscreenPageLimit(2);
        binding.readerPager.setAdapter(pagerAdapter);
        binding.readerPager.registerOnPageChangeCallback(new ViewPager2.OnPageChangeCallback() {
            @Override public void onPageSelected(int position) {
                if (pages.isEmpty()) return;
                onLogicalPageChanged(toLogical(position));
            }
            @Override public void onPageScrollStateChanged(int state) {
                if (state == ViewPager2.SCROLL_STATE_DRAGGING && barsVisible) hideBars();
            }
        });
    }

    /** rtl lists pages reversed: adapter position 0 is the LAST page. */
    private int toLogical(int adapterPos) { return rtl ? pages.size() - 1 - adapterPos : adapterPos; }
    private int toAdapter(int logical)    { return rtl ? pages.size() - 1 - logical    : logical; }

    private void onPageTap(float x, float y) {
        float lo = 0.3f, hi = 0.7f;
        if (vertical) {
            if (y < lo) goPrevPage(); else if (y > hi) goNextPage(); else toggleBars();
        } else {
            boolean left = x < lo, right = x > hi;
            if (!left && !right) { toggleBars(); return; }
            // in right-to-left the left edge moves forward
            boolean forward = rtl ? left : right;
            if (forward) goNextPage(); else goPrevPage();
        }
    }

    private void goNextPage() {
        if (pages.isEmpty()) return;
        if (currentLogical >= pages.size() - 1) { openAdjacentChapter(+1); return; }
        goToLogical(currentLogical + 1, true);
    }

    private void goPrevPage() {
        if (pages.isEmpty()) return;
        if (currentLogical <= 0) { openAdjacentChapter(-1); return; }
        goToLogical(currentLogical - 1, true);
    }

    private void goToLogical(int logical, boolean smooth) {
        if (pages.isEmpty()) return;
        logical = Math.max(0, Math.min(pages.size() - 1, logical));
        if (webtoon) webtoonLayout.scrollToPositionWithOffset(logical, 0);
        else binding.readerPager.setCurrentItem(toAdapter(logical), smooth);
    }

    // ── Webtoon ───────────────────────────────────────────────────────────────

    private void setupWebtoon(AppPreferences prefs, int gapDp) {
        binding.readerPager.setVisibility(View.GONE);
        binding.webtoonRecycler.setVisibility(View.VISIBLE);

        webtoonAdapter = new WebtoonAdapter();
        webtoonAdapter.setFilters(prefs.isGrayscale(), prefs.isInvert());
        webtoonAdapter.setGapDp(gapDp);

        webtoonLayout = new LinearLayoutManager(requireContext());
        binding.webtoonRecycler.setLayoutManager(webtoonLayout);
        binding.webtoonRecycler.setAdapter(webtoonAdapter);
        binding.webtoonRecycler.setItemViewCacheSize(4);

        binding.webtoonRecycler.addOnScrollListener(new RecyclerView.OnScrollListener() {
            @Override public void onScrolled(@NonNull RecyclerView rv, int dx, int dy) {
                if (pages.isEmpty()) return;
                int pos = webtoonLayout.findFirstVisibleItemPosition();
                int last = webtoonLayout.findLastVisibleItemPosition();
                if (last == pages.size() - 1) pos = last; // bottom of the strip counts as the last page
                if (pos >= 0) onLogicalPageChanged(pos);
                if (Math.abs(dy) > 8 && barsVisible) hideBars();
            }
        });

        GestureDetector gd = new GestureDetector(requireContext(), new GestureDetector.SimpleOnGestureListener() {
            @Override public boolean onSingleTapConfirmed(MotionEvent e) { toggleBars(); return true; }
        });
        binding.webtoonRecycler.setOnTouchListener((v, e) -> { gd.onTouchEvent(e); return false; });
    }

    // ── Shared ────────────────────────────────────────────────────────────────

    private void onLogicalPageChanged(int logical) {
        currentLogical = logical;
        vm.updatePage(logical);
        updatePageIndicator(logical + 1, pages.size());
        if (!updatingUi) {
            updatingUi = true;
            binding.pageSlider.setValue(Math.min(logical, Math.max(1, pages.size() - 1)));
            updatingUi = false;
        }
    }

    private void setupControls() {
        binding.readerBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.readerChapterPill.setOnClickListener(v -> openChapterSheet());
        binding.readerSourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.readerSettingsBtn.setOnClickListener(v -> {
            ReaderSettingsSheet sheet = ReaderSettingsSheet.newInstance();
            // mode and filters are applied at setup time, so rebuild this screen when something changes
            sheet.setCb(() -> {
                if (!isAdded()) return;
                getParentFragmentManager().beginTransaction().detach(this).attach(this).commit();
            });
            sheet.show(getChildFragmentManager(), "reader_settings");
        });
        binding.readerPrevChapter.setOnClickListener(v -> openAdjacentChapter(-1));
        binding.readerNextChapter.setOnClickListener(v -> openAdjacentChapter(+1));
        binding.pageSlider.addOnChangeListener((s, val, fromUser) -> {
            if (!fromUser || updatingUi) return;
            updatingUi = true;
            goToLogical((int) val, false);
            updatingUi = false;
            restartAutoHide();
        });
    }

    private void observeViewModel() {
        vm.pages.observe(getViewLifecycleOwner(), list -> {
            if (list == null || list.isEmpty()) return;
            pages = new ArrayList<>(list);
            int total = pages.size();
            binding.pageSlider.setValue(0);      // must be inside the new range before it changes
            binding.pageSlider.setValueFrom(0);
            binding.pageSlider.setValueTo(Math.max(1, total - 1));

            if (webtoon) {
                webtoonAdapter.setPages(pages);
            } else {
                List<Page> shown = new ArrayList<>(pages);
                if (rtl) Collections.reverse(shown);
                pagerAdapter.setPages(shown);
            }
            int start = Math.max(0, Math.min(total - 1, pendingPage));
            pendingPage = 0;
            binding.getRoot().post(() -> {
                if (binding == null) return;
                updatingUi = true;
                goToLogical(start, false);
                binding.pageSlider.setValue(Math.min(start, Math.max(1, total - 1)));
                updatingUi = false;
                currentLogical = start;
                updatePageIndicator(start + 1, total);
            });
        });

        vm.chapter.observe(getViewLifecycleOwner(), c -> {
            if (c != null) binding.readerChapterTitle.setText(c.displayName());
        });
        vm.usedSource.observe(getViewLifecycleOwner(), name -> {
            if (name != null) binding.readerChapterSubtitle.setText("Source: " + name);
        });
        vm.loading.observe(getViewLifecycleOwner(), loading ->
            binding.readerProgress.setVisibility(Boolean.TRUE.equals(loading) ? View.VISIBLE : View.GONE));
        vm.error.observe(getViewLifecycleOwner(), err -> {
            if (err == null || err.isEmpty()) return;
            ToastManager.showLong(requireContext(), err);
            showBars();                 // keep the controls reachable so the user can pick another source
        });
    }

    // ── Chapters ──────────────────────────────────────────────────────────────

    private void openChapterSheet() {
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null || list.isEmpty()) return;
        int cur = indexOfCurrent(list);
        ChapterListSheet sheet = ChapterListSheet.newInstance();
        sheet.setData(list, Math.max(0, cur), (c, i) -> switchChapter(c, 0));
        sheet.show(getChildFragmentManager(), "chapters");
    }

    private int indexOfCurrent(List<Chapter> list) {
        for (int i = 0; i < list.size(); i++) if (list.get(i).id.equals(vm.getChapterId())) return i;
        return -1;
    }

    /** direction +1 = next (newer) chapter. The list is newest-first. */
    private void openAdjacentChapter(int direction) {
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null) return;
        int i = indexOfCurrent(list);
        if (i < 0) return;
        int target = i - direction;
        if (target < 0 || target >= list.size()) {
            ToastManager.show(requireContext(), direction > 0 ? "This is the latest chapter" : "This is the first chapter");
            return;
        }
        switchChapter(list.get(target), 0);
    }

    private void switchChapter(Chapter c, int startPage) {
        chapterId = c.id;
        pendingPage = startPage;
        pages = new ArrayList<>();
        if (webtoon) webtoonAdapter.setPages(new ArrayList<>()); else pagerAdapter.setPages(new ArrayList<>());
        binding.readerChapterTitle.setText(c.displayName());
        // keep the user's source choice only when they picked one explicitly
        vm.load(mangaId, c.id, forcedSource);
        showBars();
    }

    // ── Source switching ("servers") ──────────────────────────────────────────

    private void showSourcePicker() {
        vm.loadSourceOptions(mangaId, options -> {
            if (!isAdded()) return;
            if (options.isEmpty()) {
                ToastManager.show(requireContext(), "Only one source for this title");
                return;
            }
            String usedId = vm.usedSourceId.getValue();
            // "Auto" first, then every source carrying the title; sources without this chapter are greyed out
            List<ReaderViewModel.SourceOption> rows = new ArrayList<>(options);
            android.widget.ArrayAdapter<ReaderViewModel.SourceOption> ad =
                new android.widget.ArrayAdapter<ReaderViewModel.SourceOption>(requireContext(),
                    android.R.layout.simple_list_item_1, rows) {
                    @NonNull @Override public View getView(int pos, View cv, @NonNull ViewGroup parent) {
                        android.widget.TextView tv = (android.widget.TextView) super.getView(pos, cv, parent);
                        ReaderViewModel.SourceOption o = getItem(pos);
                        StringBuilder sb = new StringBuilder();
                        if (o.sourceId.equals(usedId)) sb.append("▶ ");
                        sb.append(o.name);
                        if (!o.lang.isEmpty()) sb.append("  [").append(o.lang).append("]");
                        if (!o.availableForChapter) sb.append("  — not available for this chapter");
                        else if (o.failed) sb.append("  — was unavailable recently");
                        tv.setText(sb);
                        tv.setAlpha(o.availableForChapter ? 1f : 0.45f);
                        return tv;
                    }
                    @Override public boolean isEnabled(int pos) { return getItem(pos).availableForChapter; }
                    @Override public boolean areAllItemsEnabled() { return false; }
                };
            new AlertDialog.Builder(requireContext())
                .setTitle("Read this chapter from…")
                .setAdapter(ad, (d, which) -> {
                    ReaderViewModel.SourceOption o = rows.get(which);
                    forcedSource = o.sourceId;
                    pendingPage = currentLogical;        // stay on the same page after switching
                    pages = new ArrayList<>();
                    vm.load(mangaId, chapterId, forcedSource);
                })
                .setNeutralButton("Auto", (d, w) -> {
                    forcedSource = null;
                    pendingPage = currentLogical;
                    vm.load(mangaId, chapterId, null);
                })
                .setNegativeButton("Cancel", null)
                .show();
        });
    }

    // ── Bars ──────────────────────────────────────────────────────────────────

    private void updatePageIndicator(int current, int total) {
        if (binding != null) binding.pageIndicator.setText(current + " / " + total);
    }

    private void toggleBars() { if (barsVisible) hideBars(); else showBars(); }

    private void restartAutoHide() {
        handler.removeCallbacks(autoHide);
        handler.postDelayed(autoHide, AUTO_HIDE_MS);
    }

    private void showBars() {
        if (binding == null) return;
        barsVisible = true;
        restartAutoHide();
        binding.readerTopBar.animate().cancel();
        binding.readerBottomBar.animate().cancel();
        binding.readerTopBar.setVisibility(View.VISIBLE);
        binding.readerTopBar.animate().alpha(1).setDuration(180).start();
        binding.readerBottomBar.setVisibility(View.VISIBLE);
        binding.readerBottomBar.animate().alpha(1).setDuration(180).start();
    }

    private void hideBars() {
        if (binding == null) return;
        barsVisible = false;
        handler.removeCallbacks(autoHide);
        binding.readerTopBar.animate().cancel();
        binding.readerBottomBar.animate().cancel();
        binding.readerTopBar.animate().alpha(0).setDuration(180)
            .withEndAction(() -> { if (binding != null && !barsVisible) binding.readerTopBar.setVisibility(View.GONE); }).start();
        binding.readerBottomBar.animate().alpha(0).setDuration(180)
            .withEndAction(() -> { if (binding != null && !barsVisible) binding.readerBottomBar.setVisibility(View.GONE); }).start();
    }

    @Override
    public void onPause() {
        super.onPause();
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).showSystemBars();
        requireActivity().getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }

    @Override public void onResume() {
        super.onResume();
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).hideSystemBars();
    }

    @Override public void onDestroyView() { handler.removeCallbacks(autoHide); super.onDestroyView(); binding = null; }
}
CF_EOF_11
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderViewModel.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderViewModel.java" <<'CF_EOF_12'
package com.fountainpdl.comifountain.ui.reader;

import android.app.Application;
import androidx.annotation.NonNull;
import androidx.lifecycle.*;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.search.ChapterResolver;
import java.util.List;
import java.util.concurrent.*;

public class ReaderViewModel extends AndroidViewModel {
    public final MutableLiveData<List<Page>> pages       = new MutableLiveData<>();
    public final MutableLiveData<Integer>    currentPage = new MutableLiveData<>(0);
    public final MutableLiveData<Boolean>    loading     = new MutableLiveData<>(false);
    public final MutableLiveData<String>     error       = new MutableLiveData<>();
    /** Name of the source the pages actually came from (may differ from the requested one after a fallback). */
    public final MutableLiveData<String>     usedSource  = new MutableLiveData<>();
    public final MutableLiveData<String>     usedSourceId = new MutableLiveData<>();
    public final MutableLiveData<Chapter>    chapter     = new MutableLiveData<>();
    public final MutableLiveData<List<Chapter>> chapterList = new MutableLiveData<>();

    private final MangaRepository repo;
    private final ChapterResolver resolver;
    private final ExecutorService exec = Executors.newSingleThreadExecutor();
    private String chapterId;
    private int generation = 0;

    public ReaderViewModel(@NonNull Application app) {
        super(app);
        repo = ((ComiFountainApp) app).getRepository();
        resolver = new ChapterResolver(app, repo);
    }

    public String getChapterId() { return chapterId; }

    public void load(String mangaId, String chapterId, String forcedSourceId) {
        this.chapterId = chapterId;
        final int gen = ++generation;
        loading.setValue(true);
        error.setValue(null);
        exec.execute(() -> {
            try {
                Chapter ch = repo.getChapterBlocking(chapterId);
                chapter.postValue(ch);
                if (chapterList.getValue() == null) chapterList.postValue(repo.getChaptersBlocking(mangaId));
                ChapterResolver.Pages r = resolver.loadPages(mangaId, chapterId, forcedSourceId);
                if (gen != generation) return;
                usedSource.postValue(r.sourceName);
                usedSourceId.postValue(r.sourceId);
                pages.postValue(r.pages);
                loading.postValue(false);
                repo.markChapterRead(chapterId, mangaId);
                repo.recordHistory(mangaId, chapterId);
            } catch (Exception e) {
                if (gen != generation) return;
                error.postValue("Failed to load pages: " + e.getMessage());
                loading.postValue(false);
            }
        });
    }

    /** One row of the "choose source" list: every source that carries this title, and whether it has this chapter. */
    public static class SourceOption {
        public String sourceId, name, lang;
        public boolean availableForChapter, failed;
    }

    public interface OptionsCallback { void onOptions(java.util.List<SourceOption> options); }

    public void loadSourceOptions(String mangaId, OptionsCallback cb) {
        final String chId = chapterId;
        exec.execute(() -> {
            java.util.List<SourceOption> out = new java.util.ArrayList<>();
            java.util.Set<String> has = new java.util.HashSet<>();
            for (com.fountainpdl.comifountain.data.model.ChapterSource cs : repo.getChapterSourcesBlocking(chId)) has.add(cs.sourceId);
            for (com.fountainpdl.comifountain.data.model.MangaSource ms : repo.getSourcesBlocking(mangaId)) {
                SourceOption o = new SourceOption();
                o.sourceId = ms.sourceId;
                com.fountainpdl.comifountain.sources.Source s =
                    com.fountainpdl.comifountain.sources.SourceManager.getInstance(getApplication()).getById(ms.sourceId);
                o.name = s != null ? s.getName() : ms.sourceId;
                o.lang = s != null && s.getLang() != null ? s.getLang().toUpperCase() : "";
                o.availableForChapter = has.contains(ms.sourceId);
                o.failed = ms.failed;
                out.add(o);
            }
            new android.os.Handler(android.os.Looper.getMainLooper()).post(() -> cb.onOptions(out));
        });
    }

    public void updatePage(int index) {
        currentPage.setValue(index);
        if (chapterId != null) repo.updateLastPageRead(chapterId, index);
    }

    public int getTotalPages() {
        List<Page> p = pages.getValue();
        return p != null ? p.size() : 0;
    }

    @Override protected void onCleared() { exec.shutdownNow(); }
}
CF_EOF_12
mkdir -p "$(dirname "app/src/main/java/com/fountainpdl/comifountain/ui/reader/WebtoonAdapter.java")"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/WebtoonAdapter.java" <<'CF_EOF_13'
package com.fountainpdl.comifountain.ui.reader;

import android.graphics.*;
import android.view.*;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.recyclerview.widget.*;
import com.bumptech.glide.Glide;
import com.bumptech.glide.load.DataSource;
import com.bumptech.glide.load.engine.*;
import com.bumptech.glide.load.model.GlideUrl;
import com.bumptech.glide.load.model.LazyHeaders;
import com.bumptech.glide.request.RequestListener;
import com.bumptech.glide.request.target.Target;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Page;
import java.util.*;

/**
 * Adapter for webtoon mode — long vertical strip, no gaps by default.
 */
public class WebtoonAdapter extends RecyclerView.Adapter<WebtoonAdapter.VH> {

    private List<Page> pages = new ArrayList<>();
    private boolean grayscale = false, invert = false;
    private int gapDp = 0;

    public void setPages(List<Page> p)   { this.pages = p != null ? p : new ArrayList<>(); notifyDataSetChanged(); }
    public void setFilters(boolean gray, boolean inv) { grayscale = gray; invert = inv; notifyDataSetChanged(); }
    public void setGapDp(int dp)         { this.gapDp = dp; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        View v = LayoutInflater.from(p.getContext())
            .inflate(R.layout.item_webtoon_page, p, false);
        return new VH(v);
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Page page = pages.get(pos);
        h.progress.setVisibility(View.VISIBLE);
        h.error.setVisibility(View.GONE);

        // Margin gap between pages
        RecyclerView.LayoutParams lp = (RecyclerView.LayoutParams) h.itemView.getLayoutParams();
        lp.bottomMargin = (int)(gapDp * h.itemView.getContext().getResources().getDisplayMetrics().density);
        h.itemView.setLayoutParams(lp);

        ReaderFilters.apply(h.image, grayscale, invert);

        String url = page.getLoadPath();
        if (url == null) { h.progress.setVisibility(View.GONE); return; }

        Object loadTarget = com.fountainpdl.comifountain.network.GlideManager.target(url, page.referer);

        Glide.with(h.image.getContext())
            .load(loadTarget)
            .diskCacheStrategy(DiskCacheStrategy.ALL)
            .listener(new RequestListener<android.graphics.drawable.Drawable>() {
                @Override public boolean onLoadFailed(@Nullable GlideException e,
                    Object m, Target<android.graphics.drawable.Drawable> t, boolean f) {
                    h.progress.setVisibility(View.GONE);
                    h.error.setVisibility(View.VISIBLE);
                    return false;
                }
                @Override public boolean onResourceReady(android.graphics.drawable.Drawable r,
                    Object m, Target<android.graphics.drawable.Drawable> t,
                    DataSource d, boolean f) {
                    h.progress.setVisibility(View.GONE);
                    return false;
                }
            })
            .into(h.image);
    }

    @Override public int getItemCount() { return pages.size(); }

    static class VH extends RecyclerView.ViewHolder {
        ImageView image, error; ProgressBar progress;
        VH(View v) { super(v);
            image    = v.findViewById(R.id.webtoon_image);
            progress = v.findViewById(R.id.webtoon_progress);
            error    = v.findViewById(R.id.webtoon_error); }
    }
}
CF_EOF_13
mkdir -p "$(dirname "app/src/main/res/layout/fragment_reader.xml")"
cat > "app/src/main/res/layout/fragment_reader.xml" <<'CF_EOF_14'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="#000">

    <androidx.viewpager2.widget.ViewPager2
        android:id="@+id/reader_pager"
        android:layout_width="match_parent" android:layout_height="match_parent"/>

    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/webtoon_recycler"
        android:layout_width="match_parent" android:layout_height="match_parent"
        android:visibility="gone"/>

    <ProgressBar android:id="@+id/reader_progress"
        android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:layout_gravity="center" android:visibility="gone"/>

    <!-- TOP BAR -->
    <LinearLayout android:id="@+id/reader_top_bar"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="top" android:orientation="horizontal"
        android:gravity="center_vertical"
        android:paddingHorizontal="12dp" android:paddingTop="12dp"
        android:paddingBottom="8dp" android:visibility="gone">

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_back_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:src="@drawable/ic_back"
            app:fabSize="mini" app:backgroundTint="#CC1a1a2e" app:tint="#FFFFFF"
            android:contentDescription="Back"/>

        <!-- Tappable chapter pill -->
        <LinearLayout android:id="@+id/reader_chapter_pill"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:layout_marginHorizontal="8dp"
            android:orientation="vertical" android:gravity="center"
            android:background="@drawable/bg_reader_pill"
            android:paddingHorizontal="14dp" android:paddingVertical="8dp"
            android:clickable="true" android:focusable="true">
            <TextView android:id="@+id/reader_chapter_title"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:text="Chapter" android:textColor="#FFFFFF"
                android:textSize="14sp" android:textStyle="bold"
                android:gravity="center" android:singleLine="true" android:ellipsize="end"/>
            <TextView android:id="@+id/reader_chapter_subtitle"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:text="Page 1 of 1" android:textColor="#AAFFFFFF"
                android:textSize="11sp" android:gravity="center"/>
        </LinearLayout>

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_source_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:layout_marginEnd="8dp"
            android:src="@drawable/ic_sources"
            app:fabSize="mini" app:backgroundTint="#CC1a1a2e" app:tint="#FFFFFF"
            android:contentDescription="Choose source"/>

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_settings_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:src="@drawable/ic_settings"
            app:fabSize="mini" app:backgroundTint="#CC1a1a2e" app:tint="#FFFFFF"
            android:contentDescription="Settings"/>

    </LinearLayout>

    <!-- BOTTOM BAR -->
    <LinearLayout android:id="@+id/reader_bottom_bar"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="bottom" android:orientation="horizontal"
        android:gravity="center_vertical" android:background="#CC000000"
        android:paddingHorizontal="12dp" android:paddingVertical="10dp"
        android:visibility="gone">

        <TextView android:id="@+id/reader_prev_chapter"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="‹‹" android:textColor="#FFFFFF" android:textSize="20sp"
            android:padding="8dp" android:clickable="true" android:focusable="true"
            android:contentDescription="Previous chapter"/>

        <TextView android:id="@+id/page_indicator"
            android:layout_width="52dp" android:layout_height="wrap_content"
            android:textColor="#FFFFFF" android:textSize="12sp" android:gravity="center"/>

        <com.google.android.material.slider.Slider
            android:id="@+id/page_slider"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:valueFrom="0" android:valueTo="1"
            android:stepSize="1" app:thumbColor="?attr/colorPrimary"
            app:trackColorActive="?attr/colorPrimary"/>

        <TextView android:id="@+id/reader_next_chapter"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="››" android:textColor="#FFFFFF" android:textSize="20sp"
            android:padding="8dp" android:clickable="true" android:focusable="true"
            android:contentDescription="Next chapter"/>

    </LinearLayout>
</FrameLayout>
CF_EOF_14
mkdir -p "$(dirname "app/src/main/res/layout/item_chapter.xml")"
cat > "app/src/main/res/layout/item_chapter.xml" <<'CF_EOF_15'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:orientation="horizontal" android:gravity="center_vertical"
    android:paddingHorizontal="16dp" android:paddingVertical="12dp"
    android:background="?attr/selectableItemBackground">

    <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
        android:layout_weight="1" android:orientation="vertical">

        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="horizontal" android:gravity="center_vertical">
            <TextView android:id="@+id/chapter_title"
                android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:textSize="15sp"/>
            <ImageView android:id="@+id/chapter_bookmark_icon"
                android:layout_width="16dp" android:layout_height="16dp"
                android:src="@drawable/ic_settings" android:visibility="gone"
                android:layout_marginEnd="4dp"/>
            <ImageView android:id="@+id/chapter_download_icon"
                android:layout_width="16dp" android:layout_height="16dp"
                android:src="@drawable/ic_updates" android:visibility="gone"/>
        </LinearLayout>

        <TextView android:id="@+id/chapter_sources"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:textColor="?attr/colorPrimary" android:paddingVertical="4dp"
            android:clickable="true" android:focusable="true"/>

        <TextView android:id="@+id/chapter_date"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:alpha="0.6" android:paddingTop="2dp"/>

    </LinearLayout>

    <ImageButton android:id="@+id/chapter_download_btn"
        android:layout_width="40dp" android:layout_height="40dp"
        android:src="@drawable/ic_updates"
        android:background="?attr/selectableItemBackgroundBorderless"
        android:contentDescription="Download"/>

</LinearLayout>
CF_EOF_15
mkdir -p "$(dirname "docs/SOURCES.md")"
cat > "docs/SOURCES.md" <<'CF_EOF_16'
# ComiFountain sources

Generated from `SourceCatalog.java`. Every site from the ImperialReaderApp reference and from the ComiFountain specs is registered, except video sites.

**How sources are used.** Search is global and streaming-style: every enabled source is queried at once and the answers are
merged so each work appears once. Inside a title, every source that carries it is listed per episode (like choosing a server),
including sources that lack that episode (greyed out), so you can pick the one with the translation you want.

**Honesty note.** Native API sources (MangaDex, Comick, AllManga) follow documented/known APIs. WordPress and Generic
sources were written without access to the live sites from the build environment: expect some to need fixes, and some
(JavaScript-rendered, Cloudflare-protected or token-protected sites such as MangaFire) may never work with plain HTTP.
Failures appear as "unavailable" in search and never break the other sources.

## Native sources (10)

Dedicated Java implementations.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| AllManga | https://allmanga.to | GraphQL | manga |  |
| MangaDex | https://mangadex.org | Official API | manga |  |
| MangaRead | https://www.mangaread.org | Madara scraper | manga |  |
| MangaPuma | https://mangapuma.com | HTML scraper | manga |  |
| RavenScans | https://ravenscans.com | ts_reader parser | manga |  |
| Comick | https://comick.live | JSON API | manga |  |
| nhentai.xxx | https://nhentai.xxx | Gallery layout parser | gallery | yes |
| imhentai.xxx | https://imhentai.xxx | Gallery layout parser | gallery | yes |
| Cyrisia | https://cyrisia.com | Catalog JSON + text chapters | novel |  |
| Witch Cult Translations | https://witchculttranslation.com | Re:Zero arcs | novel |  |

## WordPress sources (22)

One shared engine (`WpEngineSource`) that detects Madara vs MangaThemesia on first use.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| Toonily | https://toonily.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| KingOfShojo | https://kingofshojo.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| Cocomic | https://cocomic.co | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| RokariComics | https://rokaricomics.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| ManhwaRead | https://manhwaread.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| TritiniaScans | https://tritinia.org | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| VortexScans | https://vortexscans.org | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| ThunderScans | https://en-thunderscans.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| OceComic | https://ocecomic.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| RoliaScans | https://roliascan.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| DrakeComic | https://drakecomic.net | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| PhiliaScans | https://philiascans.org | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| StoneScape | https://stonescape.xyz | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| DemonicScans | https://demonicscans.org | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| AsuraScans | https://asurascans.com | WordPress (Madara / MangaThemesia, auto-detected) | manga |  |
| ManhuaUS | https://manhuaus.com | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| ManhwaHub | https://manhwahub.to | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| Manhwa18 | https://manhwa18.cc | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| Hentara | https://hentara.com | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| Manga18 ME | https://manga18.me | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| NightScan | https://www.nightscan.net | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |
| AllPornComic | https://allporncomic.com | WordPress (Madara / MangaThemesia, auto-detected) | manga | yes |

## Generic HTML sources (31)

`GenericHtmlSource`: heuristic parser driven by a search URL template. Experimental.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| QiManga | https://qimanga.com | Generic HTML engine, experimental | manga |  |
| WEBTOON | https://www.webtoons.com | Generic HTML engine, experimental | manga |  |
| MangaK | https://mangak.io | Generic HTML engine, experimental | manga |  |
| MangaKatana | https://mangakatana.com | Generic HTML engine, experimental | manga |  |
| MangaPill | https://mangapill.com | Generic HTML engine, experimental | manga |  |
| MangaFreak | https://ww3.mangafreak.me | Generic HTML engine, experimental | manga |  |
| MangaBuddy | https://mangabuddy.com | Generic HTML engine, experimental | manga |  |
| MangaTown | https://m.mangatown.com | Generic HTML engine, experimental | manga |  |
| MangaBerri | https://mangaberri.com | Generic HTML engine, experimental | manga |  |
| MangaDot | https://mangadot.net | Generic HTML engine, experimental | manga |  |
| MangaBall | https://mangaball.com | Generic HTML engine, experimental | manga |  |
| Atsumaru | https://atsu.moe | Generic HTML engine, experimental | manga |  |
| Toonkotsu | https://toonkotsu.com | Generic HTML engine, experimental | manga |  |
| Tapas | https://tapas.io | Generic HTML engine, experimental | manga |  |
| ReadComicsOnline | https://readcomicsonline.ru | Generic HTML engine, experimental | manga |  |
| MangaFire | https://mangafire.to | Generic HTML engine, experimental | manga |  |
| ManhwaFan | https://www.manhwafan.com | Generic HTML engine, experimental | manga |  |
| ManhwaZone | https://manhwazone.com | Generic HTML engine, experimental | manga |  |
| Mgeko | https://www.mgeko.cc | Generic HTML engine, experimental | manga |  |
| 9hentai.so | https://9hentai.so | Generic HTML engine, experimental | gallery | yes |
| Doujins.com | https://doujins.com | Generic HTML engine, experimental | gallery | yes |
| E-Hentai | https://e-hentai.org | Generic HTML engine, experimental | gallery | yes |
| HentaiDB | https://hentaidb.xyz | Generic HTML engine, experimental | gallery | yes |
| Hentai Cosplay | https://hentai-cosplay-xxx.com | Generic HTML engine, experimental | gallery | yes |
| Pawchive | https://pawchive.pw | Generic HTML engine, experimental | gallery | yes |
| SFM Compile | https://sfmcompile.club | Generic HTML engine, experimental | gallery | yes |
| Rule34 World | https://rule34.world | Generic HTML engine, experimental | gallery | yes |
| Rule34 Tube | https://rule34.tube | Generic HTML engine, experimental | gallery | yes |
| Baka-Tsuki | https://www.baka-tsuki.org | Generic HTML engine, experimental | novel |  |
| NovelPing | https://novelping.com | Generic HTML engine, experimental | novel |  |
| RoliaScans Novels | https://roliascan.com | Generic HTML engine, experimental | novel |  |

## Excluded (2)

Video/anime sites need a video player, which ComiFountain does not have yet.

| Name | URL | Notes | Type | 18+ |
|---|---|---|---|---|
| AnimePahe, AnimeFlixer, Anikoto, AnimeParadise, Gogoanime, AnimeStream | - | Anime streaming (needs a video player) | video |  |
| HentaiMama, HentaiPlay, MioHentai, XAnimePorn | - | Adult video sites (need a video player) | video |  |
CF_EOF_16
echo Done
