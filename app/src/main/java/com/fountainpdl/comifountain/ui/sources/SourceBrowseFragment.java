package com.fountainpdl.comifountain.ui.sources;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.widget.SearchView;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.*;
import androidx.recyclerview.widget.GridLayoutManager;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.databinding.FragmentSourceBrowseBinding;
import com.fountainpdl.comifountain.sources.Source;
import com.fountainpdl.comifountain.sources.SourceManager;
import com.fountainpdl.comifountain.ui.detail.MangaDetailFragment;
import com.fountainpdl.comifountain.ui.library.MangaGridAdapter;
import java.util.*;
import java.util.concurrent.*;

public class SourceBrowseFragment extends Fragment {

    private static final String ARG_SOURCE = "source_id";
    private FragmentSourceBrowseBinding binding;
    private MangaGridAdapter adapter;
    private String sourceId;
    private int currentPage = 1;
    private boolean isLoading = false;
    private boolean endReached = false;

    private final MutableLiveData<List<Manga>> results = new MutableLiveData<>(new ArrayList<>());
    private final ExecutorService exec = Executors.newSingleThreadExecutor();

    public static SourceBrowseFragment newInstance(String sourceId) {
        SourceBrowseFragment f = new SourceBrowseFragment();
        Bundle b = new Bundle(); b.putString(ARG_SOURCE, sourceId); f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        sourceId = getArguments() != null ? getArguments().getString(ARG_SOURCE) : "";
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSourceBrowseBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);

        Source source = SourceManager.getInstance(requireContext()).getById(sourceId);
        String name = source != null ? source.getName() : sourceId;
        binding.browseTitle.setText(name);
        binding.browseBack.setOnClickListener(v -> requireActivity().onBackPressed());

        adapter = new MangaGridAdapter(new MangaGridAdapter.Listener() {
            @Override public void onClick(Manga m)     { openDetail(m); }
            @Override public void onLongClick(Manga m) {}
        });
        binding.browseRecycler.setLayoutManager(new GridLayoutManager(requireContext(), 2));
        binding.browseRecycler.setAdapter(adapter);

        // Search within source
        binding.browseSearch.setOnQueryTextListener(new SearchView.OnQueryTextListener() {
            @Override public boolean onQueryTextSubmit(String q) {
                loadSource(q, 1, true); return true;
            }
            @Override public boolean onQueryTextChange(String t) {
                if (t.isEmpty()) loadSource("", 1, true);
                return false;
            }
        });

        // Load more on scroll
        binding.browseRecycler.addOnScrollListener(new androidx.recyclerview.widget.RecyclerView.OnScrollListener() {
            @Override public void onScrolled(@NonNull androidx.recyclerview.widget.RecyclerView rv, int dx, int dy) {
                androidx.recyclerview.widget.GridLayoutManager lm =
                    (androidx.recyclerview.widget.GridLayoutManager) rv.getLayoutManager();
                if (lm != null && !isLoading) {
                    int last    = lm.findLastVisibleItemPosition();
                    int total   = lm.getItemCount();
                    if (last >= total - 4) {
                        loadSource(binding.browseSearch.getQuery().toString(), currentPage + 1, false);
                    }
                }
            }
        });

        results.observe(getViewLifecycleOwner(), list -> adapter.setFullList(list));

        // Initial browse
        loadSource("", 1, true);
    }

    private void loadSource(String query, int page, boolean reset) {
        if (isLoading || (!reset && endReached)) return;
        if (reset) { endReached = false; currentPage = 1; page = 1; }
        isLoading = true;
        binding.browseProgress.setVisibility(View.VISIBLE);
        final int reqPage = page;
        final Source src = SourceManager.getInstance(requireContext()).getById(sourceId);

        exec.execute(() -> {
            List<Manga> found = null; Exception err = null;
            try {
                if (src == null) throw new Exception("Source unavailable");
                found = (query == null || query.isEmpty()) ? src.browse(reqPage) : src.search(query, reqPage);
            } catch (Exception e) { err = e; }
            final List<Manga> fFound = found; final Exception fErr = err;
            if (getActivity() == null) return;
            getActivity().runOnUiThread(() -> {
                if (binding == null || !isAdded()) return;   // screen closed while loading
                isLoading = false;
                binding.browseProgress.setVisibility(View.GONE);
                if (fErr != null) {
                    com.fountainpdl.comifountain.ui.common.ToastManager.showLong(requireContext(), "Failed: " + fErr.getMessage());
                    return;
                }
                if (fFound == null || fFound.isEmpty()) { endReached = true; if (reqPage == 1) results.setValue(new ArrayList<>()); return; }
                currentPage = reqPage;
                List<Manga> current = results.getValue();
                if (reqPage == 1 || current == null) {
                    results.setValue(fFound);
                } else {
                    List<Manga> combined = new ArrayList<>(current);
                    for (Manga m : fFound) { boolean dup = false; for (Manga c : current) if (c.id != null && c.id.equals(m.id)) { dup = true; break; } if (!dup) combined.add(m); }
                    if (combined.size() == current.size()) endReached = true;   // page repeated: source has no more
                    results.setValue(combined);
                }
            });
        });
    }

    /** Opening from a single source still produces a unified title, so it merges with search results later. */
    private void openDetail(Manga manga) {
        Source src = SourceManager.getInstance(requireContext()).getById(sourceId);
        String type = src != null ? com.fountainpdl.comifountain.sources.ContentType.normalize(src.getContentType()) : "manga";
        com.fountainpdl.comifountain.data.MangaRepository repo = ((ComiFountainApp) requireActivity().getApplication()).getRepository();
        com.fountainpdl.comifountain.data.model.SourceHit hit = com.fountainpdl.comifountain.data.model.SourceHit.from(manga);
        if (hit.sourceId == null) hit.sourceId = sourceId;
        repo.run(() -> {
            String id = repo.ensureUnified(manga.title, type, manga.cover, java.util.Collections.singletonList(hit));
            if (getActivity() != null) getActivity().runOnUiThread(() -> {
                if (getActivity() instanceof MainActivity)
                    ((MainActivity) getActivity()).pushFragment(MangaDetailFragment.newInstance(id), "detail_" + id);
            });
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
