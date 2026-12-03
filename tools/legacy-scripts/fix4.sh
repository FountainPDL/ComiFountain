#!/bin/bash
set -e
echo "🔧 ComiFountain Fix4 — running all parts..."
set -e
J="app/src/main/java/com/fountainpdl/comifountain"
R="app/src/main/res"
mkdir -p "$J/sources" "$J/ui/reader" "$J/ui/settings" "$R/layout"

echo "=== Part 1 ==="

# ── activity_main.xml — LinearLayout so nav NEVER overlaps ──────────────────
cat > "$R/layout/activity_main.xml" << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical">
    <FrameLayout android:id="@+id/fragment_container"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1"/>
    <com.google.android.material.bottomnavigation.BottomNavigationView
        android:id="@+id/bottom_nav"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:background="?attr/colorSurface"
        app:menu="@menu/bottom_nav_menu"
        app:labelVisibilityMode="labeled"/>
</LinearLayout>
EOF

# ── MainActivity — back never exits, no inset juggling needed ───────────────
cat > "$J/MainActivity.java" << 'EOF'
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
        if (saved == null) showFragment(TAG_LIBRARY);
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

    public void showFragment(String tag) {
        Fragment f = getSupportFragmentManager().findFragmentByTag(tag);
        if (f == null) f = make(tag);
        getSupportFragmentManager().beginTransaction()
            .replace(R.id.fragment_container, f, tag).commit();
        getSupportFragmentManager().popBackStack(null, FragmentManager.POP_BACK_STACK_INCLUSIVE);
        binding.bottomNav.setVisibility(View.VISIBLE);
    }

    public void pushFragment(Fragment f, String tag) {
        getSupportFragmentManager().beginTransaction()
            .replace(R.id.fragment_container, f, tag)
            .addToBackStack(tag).commit();
        binding.bottomNav.setVisibility(View.GONE);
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

    @Override public void onBackPressed() {
        FragmentManager fm = getSupportFragmentManager();
        if (fm.getBackStackEntryCount() > 0) {
            fm.popBackStack();
            if (fm.getBackStackEntryCount() == 0)
                binding.bottomNav.setVisibility(View.VISIBLE);
        }
        // Never calls super — app never exits via back button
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
EOF

# ── MangaRead source ─────────────────────────────────────────────────────────
cat > "$J/sources/MangaReadSource.java" << 'EOF'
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
EOF

# ── SourceManager — register MangaRead, thread-safe add ─────────────────────
cat > "$J/sources/SourceManager.java" << 'EOF'
package com.fountainpdl.comifountain.sources;

import android.content.Context;
import com.fountainpdl.comifountain.data.db.AppDatabase;
import com.fountainpdl.comifountain.data.model.CustomSource;
import java.util.*;
import java.util.concurrent.*;

public class SourceManager {
    private static SourceManager instance;
    private final Context context;
    private final Map<String,Source> sources = Collections.synchronizedMap(new LinkedHashMap<>());
    private final ExecutorService exec = Executors.newSingleThreadExecutor();

    private SourceManager(Context ctx) {
        this.context = ctx.getApplicationContext();
        register(new AllMangaSource());
        register(new MangaPumaSource());
        register(new RavenScansSource());
        register(new MangaReadSource());
        register(new LocalSource(ctx));
        exec.execute(() -> {
            try {
                for (CustomSource cs : AppDatabase.getInstance(context)
                        .customSourceDao().getAllEnabledSync())
                    sources.put("custom_" + cs.id, new CustomUrlSource(cs));
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public static SourceManager getInstance(Context ctx) {
        if (instance == null) synchronized (SourceManager.class) {
            if (instance == null) instance = new SourceManager(ctx.getApplicationContext());
        }
        return instance;
    }

    public void register(Source s)   { sources.put(s.getId(), s); }
    public Source getById(String id) { return sources.get(id); }
    public List<Source> getAll()     { return new ArrayList<>(sources.values()); }
    public List<Source> getCustom()  {
        List<Source> l = new ArrayList<>();
        for (Source s : sources.values()) if (s.getId().startsWith("custom_")) l.add(s);
        return l;
    }
    public Source getDefault() {
        for (Source s : sources.values()) return s; return null;
    }

    public void addCustomSource(CustomSource cs, Runnable onDone) {
        exec.execute(() -> {
            try {
                AppDatabase.getInstance(context).customSourceDao().insert(cs);
                sources.put("custom_" + cs.id, new CustomUrlSource(cs));
                if (onDone != null) onDone.run();
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public void removeCustomSource(String id) {
        sources.remove(id);
        String dbId = id.replace("custom_","");
        exec.execute(() -> {
            try {
                CustomSource cs = AppDatabase.getInstance(context).customSourceDao().getById(dbId);
                if (cs != null) AppDatabase.getInstance(context).customSourceDao().delete(cs);
            } catch (Exception e) { e.printStackTrace(); }
        });
    }

    public void updateCustomSourceUrl(String id, String url) {
        String dbId = id.replace("custom_","");
        exec.execute(() -> {
            try { AppDatabase.getInstance(context).customSourceDao().updateUrl(dbId, url); }
            catch (Exception e) { e.printStackTrace(); }
        });
    }
}
EOF

# ── LocalSource — null-safe, never crashes ───────────────────────────────────
cat > "$J/sources/LocalSource.java" << 'EOF'
package com.fountainpdl.comifountain.sources;

import android.content.Context;
import android.net.Uri;
import androidx.documentfile.provider.DocumentFile;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.*;
import java.io.*;
import java.util.*;
import java.util.zip.*;

public class LocalSource implements Source {
    public static final String ID = "local";
    private final Context ctx;
    private Uri rootUri;

    public LocalSource(Context c) { ctx = c.getApplicationContext(); }
    public void setRootUri(Uri u) { rootUri = u; }
    public Uri  getRootUri()      { return rootUri; }

    @Override public String getId()        { return ID; }
    @Override public String getName()      { return "Local"; }
    @Override public String getLang()      { return "local"; }
    @Override public String getBaseUrl()   { return ""; }
    @Override public int    getIconResId() { return R.drawable.ic_source_local; }

    @Override public List<Manga> browse(int page) throws Exception {
        List<Manga> r = new ArrayList<>();
        if (rootUri == null) return r;
        DocumentFile root = safe(rootUri.toString());
        if (root == null || !root.isDirectory()) return r;
        DocumentFile[] kids = root.listFiles();
        if (kids == null) return r;
        for (DocumentFile k : kids) {
            try {
                if (k.isDirectory()) { Manga m = toManga(k); if (m != null) r.add(m); }
                else if (cbz(k.getName())) r.add(cbzManga(k));
            } catch (Exception e) { e.printStackTrace(); }
        }
        return r;
    }

    @Override public List<Manga> search(String q, int p) throws Exception {
        String ql = q.toLowerCase(); List<Manga> r = new ArrayList<>();
        for (Manga m : browse(p)) if (m.title != null && m.title.toLowerCase().contains(ql)) r.add(m);
        return r;
    }

    @Override public Manga getMangaDetails(String id) throws Exception {
        DocumentFile f = safe(raw(id));
        return f == null ? null : f.isDirectory() ? toManga(f) : cbzManga(f);
    }

    @Override public List<Chapter> getChapterList(String id) throws Exception {
        DocumentFile dir = safe(raw(id));
        if (dir == null || !dir.isDirectory()) return new ArrayList<>();
        List<Chapter> r = new ArrayList<>();
        DocumentFile[] kids = dir.listFiles();
        if (kids == null) return r;
        Arrays.sort(kids, (a,b) -> nat(a.getName(), b.getName()));
        int idx = 0;
        for (DocumentFile k : kids) {
            if (!k.isDirectory() && !cbz(k.getName())) continue;
            Chapter c = new Chapter(Chapter.buildId(ID, k.getUri().toString()),
                id, ID, k.getName(), num(k.getName()), k.lastModified());
            c.index = idx++;
            r.add(c);
        }
        return r;
    }

    @Override public List<Page> getPageList(String mangaId, String chapId) throws Exception {
        DocumentFile f = safe(raw(chapId));
        if (f == null) throw new Exception("Chapter not found");
        return f.isDirectory() ? pagesDir(f) : pagesCbz(f);
    }

    private DocumentFile safe(String uriStr) {
        if (uriStr == null || uriStr.isEmpty()) return null;
        try {
            Uri u = Uri.parse(uriStr);
            if ("content".equals(u.getScheme())) {
                try { DocumentFile f = DocumentFile.fromTreeUri(ctx, u);
                    if (f != null && f.exists()) return f; } catch (Exception ignored) {}
                try { DocumentFile f = DocumentFile.fromSingleUri(ctx, u);
                    if (f != null && f.exists()) return f; } catch (Exception ignored) {}
            } else if ("file".equals(u.getScheme())) {
                File file = new File(u.getPath());
                if (file.exists()) return DocumentFile.fromFile(file);
            }
        } catch (Exception e) { e.printStackTrace(); }
        return null;
    }

    private Manga toManga(DocumentFile dir) {
        if (dir == null) return null;
        String uri = dir.getUri().toString();
        Manga m = new Manga(Manga.buildId(ID,uri), dir.getName(), null, ID, getName());
        m.url = uri;
        DocumentFile[] kids = dir.listFiles();
        if (kids == null) return m;
        for (DocumentFile f : kids) {
            String n = f.getName() != null ? f.getName().toLowerCase() : "";
            if (n.startsWith("cover") && img(n)) { m.cover = f.getUri().toString(); return m; }
        }
        Arrays.sort(kids, (a,b) -> nat(a.getName(), b.getName()));
        for (DocumentFile f : kids) {
            if (f.isDirectory()) {
                DocumentFile[] inner = f.listFiles();
                if (inner != null) {
                    Arrays.sort(inner, (a,b) -> nat(a.getName(), b.getName()));
                    for (DocumentFile i : inner) {
                        if (img(i.getName())) { m.cover = i.getUri().toString(); return m; }
                    }
                }
            } else if (img(f.getName())) { m.cover = f.getUri().toString(); return m; }
        }
        return m;
    }

    private Manga cbzManga(DocumentFile f) {
        String t = f.getName();
        if (t != null && t.toLowerCase().endsWith(".cbz")) t = t.substring(0, t.length()-4);
        return new Manga(Manga.buildId(ID, f.getUri().toString()), t, null, ID, getName());
    }

    private List<Page> pagesDir(DocumentFile dir) {
        List<Page> r = new ArrayList<>();
        DocumentFile[] kids = dir.listFiles();
        if (kids == null) return r;
        Arrays.sort(kids, (a,b) -> nat(a.getName(), b.getName()));
        int idx = 0;
        for (DocumentFile f : kids) if (f.isFile() && img(f.getName()))
            r.add(new Page(idx++, null, f.getUri().toString()));
        return r;
    }

    private List<Page> pagesCbz(DocumentFile cbz) throws Exception {
        List<Page> r = new ArrayList<>();
        File cache = new File(ctx.getCacheDir(), "cbz_" + Math.abs(cbz.getName().hashCode()));
        cache.mkdirs();
        try (InputStream is = ctx.getContentResolver().openInputStream(cbz.getUri());
             ZipInputStream zis = new ZipInputStream(is)) {
            ZipEntry e;
            while ((e = zis.getNextEntry()) != null) {
                if (!e.isDirectory() && img(e.getName())) {
                    File out = new File(cache, new File(e.getName()).getName());
                    if (!out.exists()) {
                        try (FileOutputStream fos = new FileOutputStream(out)) {
                            byte[] buf = new byte[8192]; int n;
                            while ((n = zis.read(buf)) > 0) fos.write(buf, 0, n);
                        }
                    }
                }
                zis.closeEntry();
            }
        }
        File[] files = cache.listFiles();
        if (files == null) return r;
        Arrays.sort(files, (a,b) -> nat(a.getName(), b.getName()));
        int idx = 0;
        for (File f : files) if (img(f.getName())) r.add(new Page(idx++, null, f.getAbsolutePath()));
        return r;
    }

    private String raw(String id) {
        int c = id.indexOf(':'); return c >= 0 ? id.substring(c+1) : id;
    }
    private boolean cbz(String n) { return n != null && n.toLowerCase().endsWith(".cbz"); }
    private boolean img(String n) {
        if (n == null) return false; String l = n.toLowerCase();
        return l.endsWith(".jpg")||l.endsWith(".jpeg")||l.endsWith(".png")
             ||l.endsWith(".webp")||l.endsWith(".gif");
    }
    private float num(String n) {
        if (n == null) return 0;
        java.util.regex.Matcher m = java.util.regex.Pattern.compile("(\\d+\\.?\\d*)").matcher(n);
        if (m.find()) try { return Float.parseFloat(m.group(1)); } catch (Exception ignored) {}
        return 0;
    }
    private int nat(String a, String b) {
        if (a==null) a=""; if (b==null) b="";
        int i=0,j=0;
        while (i<a.length() && j<b.length()) {
            if (Character.isDigit(a.charAt(i)) && Character.isDigit(b.charAt(j))) {
                int na=0,nb=0;
                while (i<a.length()&&Character.isDigit(a.charAt(i))) na=na*10+(a.charAt(i++)-'0');
                while (j<b.length()&&Character.isDigit(b.charAt(j))) nb=nb*10+(b.charAt(j++)-'0');
                if (na!=nb) return Integer.compare(na,nb);
            } else { if (a.charAt(i)!=b.charAt(j)) return a.charAt(i)-b.charAt(j); i++; j++; }
        }
        return a.length()-b.length();
    }
}
EOF

# ── AppDatabase — ensure Migration import ────────────────────────────────────
grep -q "import androidx.room.migration.Migration" \
    "$J/data/db/AppDatabase.java" || \
  sed -i 's/import androidx.room.\*;/import androidx.room.*;\nimport androidx.room.migration.Migration;/' \
    "$J/data/db/AppDatabase.java"

echo "✅ Part 1 complete"
echo ""
set -e
J="app/src/main/java/com/fountainpdl/comifountain"
R="app/src/main/res"
mkdir -p "$J/ui/settings" "$J/ui/reader" "$R/layout"

echo "=== Part 2 ==="

# ── Settings navigation list layout ─────────────────────────────────────────
cat > "$R/layout/fragment_settings.xml" << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<ScrollView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="?android:attr/colorBackground">
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
        android:orientation="vertical">
        <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
            android:text="Settings" android:textSize="24sp" android:textStyle="bold"
            android:paddingHorizontal="16dp" android:paddingTop="16dp" android:paddingBottom="8dp"/>

        <!-- Row helper macro: id | icon | title | subtitle -->
        <LinearLayout android:id="@+id/row_appearance"
            android:layout_width="match_parent" android:layout_height="64dp"
            android:orientation="horizontal" android:gravity="center_vertical"
            android:paddingHorizontal="16dp" android:background="?attr/selectableItemBackground">
            <ImageView android:layout_width="28dp" android:layout_height="28dp"
                android:src="@drawable/ic_settings" android:layout_marginEnd="16dp"/>
            <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:orientation="vertical">
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Appearance" android:textSize="16sp"/>
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Theme, colors, accent" android:textSize="12sp" android:alpha="0.6"/>
            </LinearLayout>
            <ImageView android:layout_width="18dp" android:layout_height="18dp"
                android:src="@drawable/ic_back" android:rotation="180" android:alpha="0.4"/>
        </LinearLayout>

        <LinearLayout android:id="@+id/row_library"
            android:layout_width="match_parent" android:layout_height="64dp"
            android:orientation="horizontal" android:gravity="center_vertical"
            android:paddingHorizontal="16dp" android:background="?attr/selectableItemBackground">
            <ImageView android:layout_width="28dp" android:layout_height="28dp"
                android:src="@drawable/ic_library" android:layout_marginEnd="16dp"/>
            <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:orientation="vertical">
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Library" android:textSize="16sp"/>
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Categories, display, updates, 18+" android:textSize="12sp" android:alpha="0.6"/>
            </LinearLayout>
            <ImageView android:layout_width="18dp" android:layout_height="18dp"
                android:src="@drawable/ic_back" android:rotation="180" android:alpha="0.4"/>
        </LinearLayout>

        <LinearLayout android:id="@+id/row_reader"
            android:layout_width="match_parent" android:layout_height="64dp"
            android:orientation="horizontal" android:gravity="center_vertical"
            android:paddingHorizontal="16dp" android:background="?attr/selectableItemBackground">
            <ImageView android:layout_width="28dp" android:layout_height="28dp"
                android:src="@drawable/ic_sources" android:layout_marginEnd="16dp"/>
            <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:orientation="vertical">
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Reader" android:textSize="16sp"/>
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Reading mode, display, navigation" android:textSize="12sp" android:alpha="0.6"/>
            </LinearLayout>
            <ImageView android:layout_width="18dp" android:layout_height="18dp"
                android:src="@drawable/ic_back" android:rotation="180" android:alpha="0.4"/>
        </LinearLayout>

        <LinearLayout android:id="@+id/row_downloads"
            android:layout_width="match_parent" android:layout_height="64dp"
            android:orientation="horizontal" android:gravity="center_vertical"
            android:paddingHorizontal="16dp" android:background="?attr/selectableItemBackground">
            <ImageView android:layout_width="28dp" android:layout_height="28dp"
                android:src="@drawable/ic_updates" android:layout_marginEnd="16dp"/>
            <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:orientation="vertical">
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Downloads" android:textSize="16sp"/>
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Location, quality, Wi-Fi only" android:textSize="12sp" android:alpha="0.6"/>
            </LinearLayout>
            <ImageView android:layout_width="18dp" android:layout_height="18dp"
                android:src="@drawable/ic_back" android:rotation="180" android:alpha="0.4"/>
        </LinearLayout>

        <LinearLayout android:id="@+id/row_data_storage"
            android:layout_width="match_parent" android:layout_height="64dp"
            android:orientation="horizontal" android:gravity="center_vertical"
            android:paddingHorizontal="16dp" android:background="?attr/selectableItemBackground">
            <ImageView android:layout_width="28dp" android:layout_height="28dp"
                android:src="@drawable/ic_updates" android:layout_marginEnd="16dp"/>
            <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:orientation="vertical">
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Data and Storage" android:textSize="16sp"/>
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="Backup, restore, clear data" android:textSize="12sp" android:alpha="0.6"/>
            </LinearLayout>
            <ImageView android:layout_width="18dp" android:layout_height="18dp"
                android:src="@drawable/ic_back" android:rotation="180" android:alpha="0.4"/>
        </LinearLayout>

        <LinearLayout android:id="@+id/row_about"
            android:layout_width="match_parent" android:layout_height="64dp"
            android:orientation="horizontal" android:gravity="center_vertical"
            android:paddingHorizontal="16dp" android:background="?attr/selectableItemBackground">
            <ImageView android:layout_width="28dp" android:layout_height="28dp"
                android:src="@drawable/ic_sources" android:layout_marginEnd="16dp"/>
            <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:orientation="vertical">
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="About" android:textSize="16sp"/>
                <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
                    android:text="ComiFountain" android:textSize="12sp" android:alpha="0.6"/>
            </LinearLayout>
            <ImageView android:layout_width="18dp" android:layout_height="18dp"
                android:src="@drawable/ic_back" android:rotation="180" android:alpha="0.4"/>
        </LinearLayout>

    </LinearLayout>
</ScrollView>
EOF

# ── Sub-setting shared layout ────────────────────────────────────────────────
cat > "$R/layout/fragment_settings_sub.xml" << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">
    <LinearLayout android:layout_width="match_parent" android:layout_height="56dp"
        android:orientation="horizontal" android:gravity="center_vertical"
        android:background="?attr/colorSurface">
        <ImageButton android:id="@+id/sub_back"
            android:layout_width="48dp" android:layout_height="48dp"
            android:src="@drawable/ic_back"
            android:background="?attr/selectableItemBackgroundBorderless"/>
        <TextView android:id="@+id/sub_title"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:textSize="18sp" android:textStyle="bold"/>
    </LinearLayout>
    <ScrollView android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1">
        <LinearLayout android:id="@+id/sub_content"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="vertical" android:padding="16dp"/>
    </ScrollView>
</LinearLayout>
EOF

# ── SettingsFragment — navigation list ──────────────────────────────────────
cat > "$J/ui/settings/SettingsFragment.java" << 'EOF'
package com.fountainpdl.comifountain.ui.settings;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.databinding.FragmentSettingsBinding;

public class SettingsFragment extends Fragment {
    private FragmentSettingsBinding binding;

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSettingsBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        wire(binding.rowAppearance,  new SettingsAppearanceFragment(), "s_appearance");
        wire(binding.rowLibrary,     new SettingsLibraryFragment(),    "s_library");
        wire(binding.rowReader,      new SettingsReaderFragment(),     "s_reader");
        wire(binding.rowDownloads,   new SettingsDownloadsFragment(),  "s_downloads");
        wire(binding.rowDataStorage, new SettingsDataFragment(),       "s_data");
        wire(binding.rowAbout,       new SettingsAboutFragment(),      "s_about");
    }

    private void wire(View row, Fragment target, String tag) {
        if (row == null) return;
        row.setOnClickListener(v -> {
            if (getActivity() instanceof MainActivity)
                ((MainActivity) getActivity()).pushFragment(target, tag);
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
EOF

# ── BaseSettingsSubFragment ──────────────────────────────────────────────────
cat > "$J/ui/settings/BaseSettingsSubFragment.java" << 'EOF'
package com.fountainpdl.comifountain.ui.settings;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.databinding.FragmentSettingsSubBinding;

public abstract class BaseSettingsSubFragment extends Fragment {
    protected FragmentSettingsSubBinding binding;
    protected abstract String getTitle();
    protected abstract void buildContent(LinearLayout c);

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSettingsSubBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        binding.subTitle.setText(getTitle());
        binding.subBack.setOnClickListener(x -> requireActivity().onBackPressed());
        buildContent(binding.subContent);
    }

    protected void addHeader(LinearLayout c, String text) {
        TextView tv = new TextView(requireContext());
        tv.setText(text); tv.setTextSize(11);
        tv.setTypeface(tv.getTypeface(), android.graphics.Typeface.BOLD);
        tv.setAlpha(0.6f); tv.setLetterSpacing(0.1f);
        tv.setPadding(0, 20, 0, 6);
        c.addView(tv);
    }

    protected com.google.android.material.switchmaterial.SwitchMaterial
    addSwitch(LinearLayout c, String title, String sub, boolean checked,
              CompoundButton.OnCheckedChangeListener l) {
        LinearLayout row = new LinearLayout(requireContext());
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(android.view.Gravity.CENTER_VERTICAL);
        row.setPadding(0, 10, 0, 10);
        LinearLayout text = new LinearLayout(requireContext());
        text.setOrientation(LinearLayout.VERTICAL);
        text.setLayoutParams(new LinearLayout.LayoutParams(0,
            LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        TextView tv = new TextView(requireContext()); tv.setText(title); tv.setTextSize(15);
        text.addView(tv);
        if (sub != null && !sub.isEmpty()) {
            TextView sv = new TextView(requireContext()); sv.setText(sub);
            sv.setTextSize(12); sv.setAlpha(0.6f); text.addView(sv);
        }
        row.addView(text);
        com.google.android.material.switchmaterial.SwitchMaterial sw =
            new com.google.android.material.switchmaterial.SwitchMaterial(requireContext());
        sw.setChecked(checked);
        if (l != null) sw.setOnCheckedChangeListener(l);
        row.addView(sw);
        c.addView(row);
        View div = new View(requireContext());
        div.setLayoutParams(new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, 1));
        div.setBackgroundColor(0x1AFFFFFF);
        c.addView(div);
        return sw;
    }

    protected void addPicker(LinearLayout c, String title, String value,
                              View.OnClickListener onClick) {
        LinearLayout row = new LinearLayout(requireContext());
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(android.view.Gravity.CENTER_VERTICAL);
        row.setPadding(0, 14, 0, 14);
        row.setClickable(true); row.setFocusable(true);
        if (onClick != null) row.setOnClickListener(onClick);
        LinearLayout text = new LinearLayout(requireContext());
        text.setOrientation(LinearLayout.VERTICAL);
        text.setLayoutParams(new LinearLayout.LayoutParams(0,
            LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        TextView tv = new TextView(requireContext()); tv.setText(title); tv.setTextSize(15);
        text.addView(tv);
        TextView vv = new TextView(requireContext()); vv.setText(value);
        vv.setTextSize(12);
        vv.setTextColor(requireContext().getColor(com.fountainpdl.comifountain.R.color.cf_purple));
        text.addView(vv);
        row.addView(text);
        ImageView arr = new ImageView(requireContext());
        arr.setImageResource(com.fountainpdl.comifountain.R.drawable.ic_back);
        arr.setRotation(180); arr.setAlpha(0.4f);
        LinearLayout.LayoutParams alp = new LinearLayout.LayoutParams(18, 18);
        arr.setLayoutParams(alp);
        row.addView(arr);
        c.addView(row);
        View div = new View(requireContext());
        div.setLayoutParams(new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, 1));
        div.setBackgroundColor(0x1AFFFFFF);
        c.addView(div);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
EOF

# ── 5 sub-fragments ──────────────────────────────────────────────────────────
cat > "$J/ui/settings/SettingsAppearanceFragment.java" << 'EOF'
package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ToastManager;

public class SettingsAppearanceFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Appearance"; }
    @Override protected void buildContent(LinearLayout c) {
        AppPreferences p = AppPreferences.getInstance(requireContext());
        addHeader(c, "THEME");
        addPicker(c, "App Theme", p.getTheme(), v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Theme")
                .setItems(new String[]{"Dark","AMOLED","Light"}, (d,w) -> {
                    p.setTheme(new String[]{"dark","amoled","light"}[w]);
                    ToastManager.show(requireContext(), "Restart to apply");
                }).show());
        addPicker(c, "Sub-theme", p.getSubTheme(), v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Accent Sub-theme")
                .setItems(new String[]{"Solid","Dual-Shift","Material You"}, (d,w) ->
                    p.setSubTheme(new String[]{"solid","dual-shift","material-you"}[w])
                ).show());
        addHeader(c, "COLORS");
        addPicker(c, "Primary Color", p.getPrimaryColor(), v -> colorPick(p, true));
        addPicker(c, "Secondary Color", p.getSecondaryColor(), v -> colorPick(p, false));
    }
    private void colorPick(AppPreferences p, boolean primary) {
        android.widget.EditText et = new android.widget.EditText(requireContext());
        et.setText(primary ? p.getPrimaryColor() : p.getSecondaryColor());
        new androidx.appcompat.app.AlertDialog.Builder(requireContext())
            .setTitle(primary ? "Primary (#hex)" : "Secondary (#hex)").setView(et)
            .setPositiveButton("Apply", (d,w) -> {
                try { android.graphics.Color.parseColor(et.getText().toString());
                    if (primary) p.setPrimaryColor(et.getText().toString());
                    else p.setSecondaryColor(et.getText().toString());
                } catch (Exception e) {
                    com.fountainpdl.comifountain.ui.common.ToastManager
                        .show(requireContext(), "Invalid hex");
                }
            }).setNegativeButton("Cancel", null).show();
    }
}
EOF

cat > "$J/ui/settings/SettingsReaderFragment.java" << 'EOF'
package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsReaderFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Reader"; }
    @Override protected void buildContent(LinearLayout c) {
        AppPreferences p = AppPreferences.getInstance(requireContext());
        addHeader(c, "READING MODE");
        String[] ml = {"Right to Left","Left to Right","Vertical","Webtoon","Vertical + Gaps"};
        String[] mv = {"rtl","ltr","vertical","webtoon","vertical-gaps"};
        addPicker(c, "Default mode", label(p.getReadingMode()), v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Reading Mode").setItems(ml, (d,w) -> p.setReadingMode(mv[w])).show());
        addHeader(c, "DISPLAY");
        addSwitch(c, "Fullscreen",        null, p.isFullscreen(),  (b,ch) -> p.setFullscreen(ch));
        addSwitch(c, "Keep screen on",    null, p.isKeepScreen(),  (b,ch) -> {});
        addSwitch(c, "Grayscale",         null, p.isGrayscale(),   (b,ch) -> p.setGrayscale(ch));
        addSwitch(c, "Invert colors",     null, p.isInvert(),      (b,ch) -> p.setInvert(ch));
        addSwitch(c, "Crop borders",      null, p.isCropBorders(), (b,ch) -> p.setCropBorders(ch));
        addSwitch(c, "Page animations",   null, p.isPageAnim(),    (b,ch) -> {});
        addHeader(c, "NAVIGATION");
        addSwitch(c, "Volume key navigation",     null, false, null);
        addSwitch(c, "Overscroll to next chapter",null, true,  null);
        addSwitch(c, "Auto-detect webtoon",       "Switch to continuous for long-strip", true, null);
    }
    private String label(String m) {
        switch(m) {
            case "ltr": return "Left to Right";
            case "vertical": return "Vertical";
            case "webtoon": return "Webtoon";
            case "vertical-gaps": return "Vertical + Gaps";
            default: return "Right to Left";
        }
    }
}
EOF

cat > "$J/ui/settings/SettingsLibraryFragment.java" << 'EOF'
package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsLibraryFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Library"; }
    @Override protected void buildContent(LinearLayout c) {
        AppPreferences p = AppPreferences.getInstance(requireContext());
        addHeader(c, "DISPLAY");
        addSwitch(c, "Show unread badge",     null, p.isShowUnread(),     (b,ch) -> {});
        addSwitch(c, "Show downloaded badge", null, p.isShowDownloaded(), (b,ch) -> {});
        addSwitch(c, "Compact grid",          null, p.isLibCompact(),     (b,ch) -> p.setLibCompact(ch));
        addHeader(c, "UPDATES");
        addSwitch(c, "Auto-update library",   null, p.isAutoUpdate(), (b,ch) -> p.setAutoUpdate(ch));
        addPicker(c, "Update interval", p.getUpdateInterval() + " hours", v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Interval")
                .setItems(new String[]{"6 h","12 h","24 h","48 h"},
                    (d,w) -> p.setUpdateInterval(new int[]{6,12,24,48}[w])).show());
        addHeader(c, "CONTENT");
        addSwitch(c, "Show 18+ content",
            "Show adult manga from supported sources",
            p.isShow18Plus(), (b,ch) -> p.setShow18Plus(ch));
    }
}
EOF

cat > "$J/ui/settings/SettingsDownloadsFragment.java" << 'EOF'
package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsDownloadsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Downloads"; }
    @Override protected void buildContent(LinearLayout c) {
        AppPreferences p = AppPreferences.getInstance(requireContext());
        addHeader(c, "STORAGE");
        addPicker(c, "Download quality", p.getDownloadQuality(), v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Quality")
                .setItems(new String[]{"Original","High (90%)","Medium (75%)","Low (50%)"},
                    (d,w) -> p.setDownloadQuality(new String[]{"original","high","medium","low"}[w])
                ).show());
        addHeader(c, "BEHAVIOUR");
        addSwitch(c, "Wi-Fi only",          null, p.isWifiOnly(),       (b,ch) -> p.setWifiOnly(ch));
        addSwitch(c, "Delete after reading", null, p.isAutoDeleteRead(),(b,ch) -> p.setAutoDeleteRead(ch));
    }
}
EOF

cat > "$J/ui/settings/SettingsDataFragment.java" << 'EOF'
package com.fountainpdl.comifountain.ui.settings;
import android.net.Uri;
import android.widget.*;
import androidx.activity.result.*;
import androidx.activity.result.contract.ActivityResultContracts;
import com.fountainpdl.comifountain.backup.BackupManager;
import com.fountainpdl.comifountain.ui.common.ToastManager;

public class SettingsDataFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Data and Storage"; }

    private final ActivityResultLauncher<String> bkpPicker =
        registerForActivityResult(new ActivityResultContracts.CreateDocument("application/json"), uri -> {
            if (uri == null) return;
            new BackupManager(requireContext()).createBackup(uri, new BackupManager.BackupCallback() {
                @Override public void onSuccess(String m) { ToastManager.show(requireContext(),"✅ "+m); }
                @Override public void onError(String e)   { ToastManager.showLong(requireContext(),"❌ "+e); }
            });
        });

    private final ActivityResultLauncher<String[]> rstPicker =
        registerForActivityResult(new ActivityResultContracts.OpenDocument(), uri -> {
            if (uri == null) return;
            new BackupManager(requireContext()).restoreBackup(uri, new BackupManager.BackupCallback() {
                @Override public void onSuccess(String m) { ToastManager.show(requireContext(),"✅ "+m); }
                @Override public void onError(String e)   { ToastManager.showLong(requireContext(),"❌ "+e); }
            });
        });

    @Override protected void buildContent(LinearLayout c) {
        addHeader(c, "BACKUP");
        addPicker(c, "Create backup",  "Save to JSON", v -> bkpPicker.launch(BackupManager.suggestFileName()));
        addPicker(c, "Restore backup", "Load from JSON",v -> rstPicker.launch(new String[]{"application/json","*/*"}));
        addHeader(c, "HISTORY");
        addPicker(c, "Clear history", "Remove all entries", v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Clear History?")
                .setPositiveButton("Clear",(d,w) -> {
                    ((com.fountainpdl.comifountain.ComiFountainApp)requireActivity().getApplication())
                        .getRepository().clearHistory();
                    ToastManager.show(requireContext(),"History cleared");
                }).setNegativeButton("Cancel",null).show());
    }
}
EOF

cat > "$J/ui/settings/SettingsAboutFragment.java" << 'EOF'
package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
public class SettingsAboutFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "About"; }
    @Override protected void buildContent(LinearLayout c) {
        addPicker(c, "App",       "ComiFountain",          null);
        addPicker(c, "Version",   "1.0.0",                 null);
        addPicker(c, "Developer", "FountainPDL + Claude",  null);
    }
}
EOF

echo "✅ Settings done"

# ── Reader settings bottom sheet layout ─────────────────────────────────────
cat > "$R/layout/sheet_reader_settings.xml" << 'EOF'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:orientation="vertical" android:background="?attr/colorSurface">
    <View android:layout_width="40dp" android:layout_height="4dp"
        android:layout_gravity="center_horizontal" android:layout_marginTop="8dp"
        android:background="@drawable/bg_badge"/>
    <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
        android:text="Reader Settings" android:textSize="16sp" android:textStyle="bold"
        android:gravity="center" android:padding="12dp"/>
    <com.google.android.material.tabs.TabLayout
        android:id="@+id/reader_settings_tabs"
        android:layout_width="match_parent" android:layout_height="wrap_content"/>
    <FrameLayout android:id="@+id/reader_settings_content"
        android:layout_width="match_parent" android:layout_height="360dp"/>
</LinearLayout>
EOF

# ── ReaderSettingsSheet ──────────────────────────────────────────────────────
cat > "$J/ui/reader/ReaderSettingsSheet.java" << 'EOF'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import com.google.android.material.tabs.TabLayout;

public class ReaderSettingsSheet extends BottomSheetDialogFragment {
    public interface Cb { void onChange(); }
    private Cb cb;
    public static ReaderSettingsSheet newInstance() { return new ReaderSettingsSheet(); }
    public void setCb(Cb c) { this.cb = c; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        View root = inf.inflate(com.fountainpdl.comifountain.R.layout.sheet_reader_settings, vg, false);
        AppPreferences p = AppPreferences.getInstance(requireContext());
        TabLayout tabs   = root.findViewById(com.fountainpdl.comifountain.R.id.reader_settings_tabs);
        FrameLayout body = root.findViewById(com.fountainpdl.comifountain.R.id.reader_settings_content);
        tabs.addTab(tabs.newTab().setText("Reading Mode"));
        tabs.addTab(tabs.newTab().setText("General"));
        tabs.addTab(tabs.newTab().setText("Color Filter"));
        show(body, 0, p);
        tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(TabLayout.Tab t) { body.removeAllViews(); show(body, t.getPosition(), p); }
            @Override public void onTabUnselected(TabLayout.Tab t) {}
            @Override public void onTabReselected(TabLayout.Tab t) {}
        });
        return root;
    }

    private void show(FrameLayout host, int tab, AppPreferences p) {
        ScrollView sv = new ScrollView(requireContext());
        LinearLayout c = new LinearLayout(requireContext());
        c.setOrientation(LinearLayout.VERTICAL); c.setPadding(24,8,24,16); sv.addView(c);
        if (tab == 0) { // Reading Mode
            String[] labs = {"Right to Left (default)","Left to Right","Vertical","Webtoon","Vertical + Gaps"};
            String[] vals = {"rtl","ltr","vertical","webtoon","vertical-gaps"};
            RadioGroup rg = new RadioGroup(requireContext());
            for (int i = 0; i < labs.length; i++) {
                RadioButton rb = new RadioButton(requireContext());
                rb.setText(labs[i]); rb.setTag(vals[i]);
                rb.setChecked(vals[i].equals(p.getReadingMode())); rg.addView(rb);
            }
            rg.setOnCheckedChangeListener((g,id) -> {
                RadioButton rb = g.findViewById(id);
                if (rb != null) { p.setReadingMode((String)rb.getTag()); fire(); }
            });
            c.addView(rg);
        } else if (tab == 1) { // General
            sw(c,"Fullscreen",        p.isFullscreen(),  (b,ch)->{ p.setFullscreen(ch); fire(); });
            sw(c,"Keep screen on",    false,             null);
            sw(c,"Crop borders",      p.isCropBorders(), (b,ch)->{ p.setCropBorders(ch); fire(); });
            sw(c,"Volume key nav",    false,             null);
            sw(c,"Long-press actions",true,              null);
            sw(c,"Auto-scroll",       false,             null);
        } else { // Color Filter
            sw(c,"Grayscale",      p.isGrayscale(), (b,ch)->{ p.setGrayscale(ch); fire(); });
            sw(c,"Invert colors",  p.isInvert(),    (b,ch)->{ p.setInvert(ch);    fire(); });
            sw(c,"Color filter",   false,           null);
            sw(c,"Custom brightness",false,         null);
        }
        host.addView(sv);
    }

    private void sw(LinearLayout c, String label, boolean checked, CompoundButton.OnCheckedChangeListener l) {
        LinearLayout row = new LinearLayout(requireContext());
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(android.view.Gravity.CENTER_VERTICAL);
        row.setPadding(0,10,0,10);
        TextView tv = new TextView(requireContext()); tv.setText(label); tv.setTextSize(14);
        tv.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        row.addView(tv);
        com.google.android.material.switchmaterial.SwitchMaterial sw =
            new com.google.android.material.switchmaterial.SwitchMaterial(requireContext());
        sw.setChecked(checked); if (l!=null) sw.setOnCheckedChangeListener(l); row.addView(sw);
        c.addView(row);
    }

    private void fire() { if (cb != null) cb.onChange(); }
}
EOF

# ── ChapterListSheet ─────────────────────────────────────────────────────────
cat > "$J/ui/reader/ChapterListSheet.java" << 'EOF'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.recyclerview.widget.*;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import java.util.List;

public class ChapterListSheet extends BottomSheetDialogFragment {
    public interface Sel { void onSelect(Chapter c, int i); }
    private List<Chapter> chapters; private int cur; private Sel sel;
    public static ChapterListSheet newInstance() { return new ChapterListSheet(); }
    public void setData(List<Chapter> ch, int cur, Sel s) { chapters=ch; this.cur=cur; sel=s; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        LinearLayout root = new LinearLayout(requireContext());
        root.setOrientation(LinearLayout.VERTICAL); root.setPadding(0,8,0,0);
        TextView title = new TextView(requireContext());
        title.setText("Chapters (" + (chapters!=null?chapters.size():0) + ")");
        title.setTextSize(18); title.setTypeface(title.getTypeface(), android.graphics.Typeface.BOLD);
        title.setPadding(20,12,20,12); root.addView(title);
        RecyclerView rv = new RecyclerView(requireContext());
        rv.setLayoutManager(new LinearLayoutManager(requireContext()));
        rv.setAdapter(new RecyclerView.Adapter<RecyclerView.ViewHolder>() {
            @NonNull @Override
            public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup p, int t) {
                TextView tv = new TextView(p.getContext());
                tv.setPadding(20,14,20,14); tv.setTextSize(15);
                tv.setLayoutParams(new RecyclerView.LayoutParams(
                    RecyclerView.LayoutParams.MATCH_PARENT, RecyclerView.LayoutParams.WRAP_CONTENT));
                return new RecyclerView.ViewHolder(tv){};
            }
            @Override public int getItemCount() { return chapters!=null?chapters.size():0; }
            @Override public void onBindViewHolder(@NonNull RecyclerView.ViewHolder h, int pos) {
                TextView tv = (TextView)h.itemView;
                Chapter c = chapters.get(pos);
                tv.setText(c.displayName());
                if (pos == cur) { tv.setTextColor(0xFF9b30ff);
                    tv.setTypeface(tv.getTypeface(), android.graphics.Typeface.BOLD); }
                else { tv.setTextColor(0xDDFFFFFF);
                    tv.setTypeface(android.graphics.Typeface.DEFAULT); }
                tv.setOnClickListener(v -> { if(sel!=null) sel.onSelect(c,pos); dismiss(); });
            }
        });
        root.addView(rv);
        rv.post(() -> { if(chapters!=null&&cur>=0) rv.scrollToPosition(cur); });
        return root;
    }
}
EOF

# ── Reader fragment layout ────────────────────────────────────────────────────
cat > "$R/layout/fragment_reader.xml" << 'EOF'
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

        <TextView android:id="@+id/page_indicator"
            android:layout_width="52dp" android:layout_height="wrap_content"
            android:textColor="#FFFFFF" android:textSize="12sp" android:gravity="center"/>

        <com.google.android.material.slider.Slider
            android:id="@+id/page_slider"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:valueFrom="0" android:valueTo="1"
            android:stepSize="1" app:thumbColor="?attr/colorPrimary"
            app:trackColorActive="?attr/colorPrimary"/>

    </LinearLayout>
</FrameLayout>
EOF

echo "✅ Part 2 complete"

echo ""
echo "✅  Fix4 complete — commit and push:"
echo "  git add ."
echo "  git commit -m 'fix4: nav overlay, back, MangaRead, LocalSource, settings sub-pages, reader sheets'"
echo "  git push"
