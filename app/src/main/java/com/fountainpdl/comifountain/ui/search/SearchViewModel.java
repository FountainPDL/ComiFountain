package com.fountainpdl.comifountain.ui.search;

import android.app.Application;
import androidx.annotation.NonNull;
import androidx.lifecycle.*;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.search.GlobalSearch;
import com.fountainpdl.comifountain.sources.*;
import java.util.*;

/** Activity-scoped: one global search across every enabled source; each work appears once. */
public class SearchViewModel extends AndroidViewModel {

    public final MutableLiveData<List<GlobalSearch.Result>> results = new MutableLiveData<>(new ArrayList<>());
    public final MutableLiveData<String> status = new MutableLiveData<>("");
    public final MutableLiveData<Boolean> loading = new MutableLiveData<>(false);
    /** "" = all, otherwise a ContentType constant. */
    public final MutableLiveData<String> typeFilter = new MutableLiveData<>("");
    public final MutableLiveData<String> openedTitle = new MutableLiveData<>();

    private final GlobalSearch search = new GlobalSearch();
    private String currentQuery = "";
    private List<GlobalSearch.Result> all = new ArrayList<>();
    private long lastPublish = 0;

    public SearchViewModel(@NonNull Application app) { super(app); }

    public String getCurrentQuery() { return currentQuery; }

    public void search(String q) {
        currentQuery = q == null ? "" : q.trim();
        SourceManager mgr = SourceManager.getInstance(getApplication());
        List<Source> sources = mgr.getSearchable();
        if (currentQuery.isEmpty() && sources.size() > 6) sources = sources.subList(0, 6); // featured feed: keep it light
        all = new ArrayList<>();
        results.setValue(new ArrayList<>());
        loading.setValue(true);
        search.start(currentQuery, sources, 1, new GlobalSearch.Listener() {
            @Override public void onResults(List<GlobalSearch.Result> merged, int done, int total, List<String> failed) {
                all = merged;
                long now = android.os.SystemClock.uptimeMillis();
                if (now - lastPublish > 300) { lastPublish = now; publish(); }
                status.setValue("Searched " + done + "/" + total + " sources"
                        + (failed.isEmpty() ? "" : " · " + failed.size() + " unavailable"));
            }
            @Override public void onFinished(List<GlobalSearch.Result> merged, List<String> failed) {
                all = merged;
                publish();
                loading.setValue(false);
                status.setValue(merged.size() + " titles"
                        + (failed.isEmpty() ? "" : " · unavailable: " + join(failed)));
            }
        });
    }

    public void setTypeFilter(String type) { typeFilter.setValue(type == null ? "" : type); publish(); }

    private void publish() {
        String t = typeFilter.getValue();
        if (t == null || t.isEmpty()) { results.setValue(new ArrayList<>(all)); return; }
        List<GlobalSearch.Result> out = new ArrayList<>();
        for (GlobalSearch.Result r : all) if (t.equals(r.contentType)) out.add(r);
        results.setValue(out);
    }

    /** Creates (or finds) the unified title for a result off the main thread; posts its id to {@link #openedTitle}. */
    public void open(GlobalSearch.Result r) {
        ComiFountainApp.getInstance().getRepository().run(() -> {
            String id = ComiFountainApp.getInstance().getRepository()
                    .ensureUnified(r.title, r.contentType, r.cover, r.hits);
            openedTitle.postValue(id);
        });
    }

    private static String join(List<String> l) {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < l.size() && i < 3; i++) { if (i > 0) sb.append(", "); sb.append(l.get(i)); }
        if (l.size() > 3) sb.append(" +").append(l.size() - 3);
        return sb.toString();
    }

    @Override protected void onCleared() { search.cancel(); }
}
