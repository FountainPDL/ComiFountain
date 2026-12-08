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
        boolean galleries = com.fountainpdl.comifountain.security.PinManager.galleriesVisible();   // PIN-hidden when locked
        for (Source s : getAll()) {
            if (!adult && s.isNsfw()) continue;
            if (!galleries && ContentType.GALLERY.equals(s.getContentType())) continue;
            out.add(s);
        }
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
