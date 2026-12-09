package com.fountainpdl.comifountain.ui.library;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.*;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.databinding.FragmentLibraryBinding;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.detail.MangaDetailFragment;

public class LibraryFragment extends Fragment {

    private FragmentLibraryBinding binding;
    private LibraryViewModel viewModel;
    private MangaGridAdapter adapter;
    private AppPreferences prefs;
    private boolean isGrid = true;

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentLibraryBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        prefs     = AppPreferences.getInstance(requireContext());
        viewModel = new ViewModelProvider(this).get(LibraryViewModel.class);
        isGrid    = "grid".equals(prefs.getLibDisplay());

        setupAdapter();
        setupToggles();

        setupTabs();
        pinListener = () -> { if (binding == null) return; setupTabs(); updateLockButton(); };
        com.fountainpdl.comifountain.security.PinManager.addListener(pinListener);
        binding.unlockBtn.setOnClickListener(x -> com.fountainpdl.comifountain.security.PinDialog.show(
            getParentFragmentManager(), com.fountainpdl.comifountain.security.PinDialog.Mode.VERIFY, "Unlock galleries",
            new com.fountainpdl.comifountain.security.PinDialog.Callback() {
                @Override public void onSuccess() { com.fountainpdl.comifountain.security.PinManager.unlock(); }
            }));
        updateLockButton();
        setupCategories();
        com.fountainpdl.comifountain.ComiFountainApp.getInstance().getRepository().observeDownloadCounts().observe(getViewLifecycleOwner(), counts -> {
            java.util.Map<String, Integer> map = new java.util.HashMap<>();
            if (counts != null) for (com.fountainpdl.comifountain.data.model.DownloadCount d : counts) map.put(d.mangaId, d.n);
            adapter.setDownloadCounts(map);
        });
        binding.filterBtn.setOnClickListener(x -> LibraryDisplaySheet.create(() -> {
            if (binding == null) return;
            isGrid = "grid".equals(prefs.getLibDisplay());
            adapter.setUnreadOnly(prefs.isLibUnreadOnly());
            applyLayout();
            viewModel.setType(viewModel.getType());        // re-read the list so the new sort order applies
        }).show(getChildFragmentManager(), "lib_display"));
        adapter.setUnreadOnly(prefs.isLibUnreadOnly());
        binding.swipeRefresh.setOnRefreshListener(() ->
            new com.fountainpdl.comifountain.search.LibraryUpdater(requireContext(),
                    ((com.fountainpdl.comifountain.ComiFountainApp) requireActivity().getApplication()).getRepository())
                .run((titles, added) -> {
                    if (binding == null) return;
                    binding.swipeRefresh.setRefreshing(false);
                    com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext(),
                        added > 0 ? added + " new chapters" : "Library is up to date");
                }));
        binding.searchLibrary.addTextChangedListener(new android.text.TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int st, int c, int a) {}
            @Override public void onTextChanged(CharSequence s, int st, int b, int c) {
                adapter.filter(s.toString());
            }
            @Override public void afterTextChanged(android.text.Editable s) {}
        });

        viewModel.getLibraryOfType().observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            adapter.setFullList(list);
            binding.emptyState.setVisibility(list.isEmpty() ? View.VISIBLE : View.GONE);
            binding.libraryCount.setText(list.size() + " titles");
        });
    }

    private void setupTabs() {
        boolean adult = prefs.isShow18Plus() && com.fountainpdl.comifountain.security.PinManager.galleriesVisible();
        binding.libraryTabs.removeAllTabs();
        binding.libraryTabs.clearOnTabSelectedListeners();
        java.util.List<String> types = new java.util.ArrayList<>();
        types.add(com.fountainpdl.comifountain.sources.ContentType.MANGA);
        if (adult) types.add(com.fountainpdl.comifountain.sources.ContentType.GALLERY);
        types.add(com.fountainpdl.comifountain.sources.ContentType.NOVEL);
        // galleries are hidden again if 18+ was switched off
        if (!types.contains(viewModel.getType())) viewModel.setType(types.get(0));
        for (String t : types) {
            com.google.android.material.tabs.TabLayout.Tab tab =
                binding.libraryTabs.newTab().setText(com.fountainpdl.comifountain.sources.ContentType.label(t)).setTag(t);
            binding.libraryTabs.addTab(tab, t.equals(viewModel.getType()));
        }
        binding.libraryTabs.addOnTabSelectedListener(new com.google.android.material.tabs.TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(com.google.android.material.tabs.TabLayout.Tab t) { viewModel.setType((String) t.getTag()); }
            @Override public void onTabUnselected(com.google.android.material.tabs.TabLayout.Tab t) {}
            @Override public void onTabReselected(com.google.android.material.tabs.TabLayout.Tab t) {}
        });
    }

    private void setupAdapter() {
        adapter = new MangaGridAdapter(new MangaGridAdapter.Listener() {
            @Override public void onClick(Manga m)     { openDetail(m); }
            @Override public void onLongClick(Manga m) { showOptions(m); }
        });
        applyLayout();
        binding.libraryRecycler.setAdapter(adapter);
        binding.libraryRecycler.setHasFixedSize(true);
    }

    private void applyLayout() {
        int cols = prefs.getLibraryCols();
        if (isGrid) {
            binding.libraryRecycler.setLayoutManager(new GridLayoutManager(requireContext(), cols));
        } else {
            binding.libraryRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        }
        adapter.setDisplayMode(isGrid, prefs.getLibStyle());
    }

    private void setupToggles() {
        binding.toggleGrid.setOnClickListener(v -> {
            isGrid = true;
            prefs.setLibDisplay("grid");
            applyLayout();
        });
        binding.downloadsBtn.setOnClickListener(v ->
            ((com.fountainpdl.comifountain.MainActivity) requireActivity()).pushFragment(
                new com.fountainpdl.comifountain.ui.downloads.DownloadsFragment(), "downloads"));
        binding.toggleList.setOnClickListener(v -> {
            isGrid = false;
            prefs.setLibDisplay("list");
            applyLayout();
        });
    }

    private void openDetail(Manga manga) {
        if (getActivity() instanceof MainActivity)
            ((MainActivity) getActivity()).pushFragment(
                MangaDetailFragment.newInstance(manga.id), "detail_" + manga.id);
    }

    private void showOptions(Manga manga) {
        new androidx.appcompat.app.AlertDialog.Builder(requireContext())
            .setTitle(manga.title)
            .setItems(new String[]{
                "Remove from library", "Mark all read",
                "Mark all unread", "Categories…"
            }, (d, which) -> {
                switch (which) {
                    case 0: viewModel.removeFromLibrary(manga.id); break;
                    case 1: viewModel.markAllRead(manga.id);      break;
                    case 2: viewModel.markAllUnread(manga.id);    break;
                    case 3: showCategoryPicker(manga);            break;
                }
            }).show();
    }

    private void showCategoryPicker(Manga manga) {
        viewModel.getCategories().observe(getViewLifecycleOwner(), cats -> {
            if (cats == null || cats.isEmpty()) {
                com.fountainpdl.comifountain.ui.common.ToastManager
                    .show(requireContext(), "No categories yet. Create one in More → Categories.");
                return;
            }
            String[] names = cats.stream()
                .map(c -> c.name).toArray(String[]::new);
            boolean[] checked = new boolean[cats.size()];
            // Pre-check existing
            if (manga.categories != null) {
                for (int i = 0; i < cats.size(); i++) {
                    checked[i] = manga.categories.contains(cats.get(i).name);
                }
            }
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Move to Category")
                .setMultiChoiceItems(names, checked, (d, which, isChecked) -> checked[which] = isChecked)
                .setPositiveButton("Apply", (d, w) -> {
                    java.util.List<String> selected = new java.util.ArrayList<>();
                    for (int i = 0; i < cats.size(); i++) if (checked[i]) selected.add(cats.get(i).name);
                    viewModel.updateCategories(manga.id, selected);
                })
                .setNegativeButton("Cancel", null)
                .show();
        });
    }

    private Runnable pinListener;
    private String selectedCategory = "";

    /** Category chips under the type tabs ("All" plus each category); hidden while there are none. */
    private void setupCategories() {
        viewModel.getCategories().observe(getViewLifecycleOwner(), cats -> {
            if (binding == null) return;
            binding.categoryChips.removeAllViews();
            boolean any = cats != null && !cats.isEmpty();
            binding.categoryScroll.setVisibility(any ? View.VISIBLE : View.GONE);
            if (!any) { selectedCategory = ""; adapter.setCategory(""); return; }
            boolean found = selectedCategory.isEmpty();
            addChip("All", "");
            for (com.fountainpdl.comifountain.data.model.Category c : cats) {
                addChip(c.name, c.name);
                if (c.name.equals(selectedCategory)) found = true;
            }
            if (!found) { selectedCategory = ""; adapter.setCategory(""); }
        });
    }

    private void addChip(String label, String value) {
        com.google.android.material.chip.Chip chip = new com.google.android.material.chip.Chip(requireContext());
        chip.setText(label);
        chip.setCheckable(true);
        chip.setId(View.generateViewId());
        chip.setChecked(value.equals(selectedCategory));
        chip.setOnClickListener(v -> { selectedCategory = value; adapter.setCategory(value); });
        binding.categoryChips.addView(chip);
    }

    private void updateLockButton() {
        if (binding == null) return;
        boolean show = prefs.isShow18Plus() && com.fountainpdl.comifountain.security.PinManager.isLocked(requireContext());
        binding.unlockBtn.setVisibility(show ? View.VISIBLE : View.GONE);
    }

    @Override public void onDestroyView() {
        com.fountainpdl.comifountain.security.PinManager.removeListener(pinListener);
        super.onDestroyView(); binding = null;
    }
}
