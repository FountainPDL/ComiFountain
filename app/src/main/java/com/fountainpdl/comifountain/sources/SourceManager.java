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
