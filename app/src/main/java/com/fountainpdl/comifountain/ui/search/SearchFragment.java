package com.fountainpdl.comifountain.ui.search;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.widget.SearchView;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.GridLayoutManager;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.databinding.FragmentSearchBinding;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.ui.detail.MangaDetailFragment;

public class SearchFragment extends Fragment {

    private FragmentSearchBinding binding;
    private SearchViewModel vm;
    private SearchResultAdapter adapter;

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSearchBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(requireActivity()).get(SearchViewModel.class);

        binding.searchBack.setOnClickListener(x -> requireActivity().onBackPressed());
        adapter = new SearchResultAdapter(vm::open);
        binding.searchRecycler.setLayoutManager(new GridLayoutManager(requireContext(), 2));
        binding.searchRecycler.setAdapter(adapter);

        boolean adult = AppPreferences.getInstance(requireContext()).isShow18Plus()
            && com.fountainpdl.comifountain.security.PinManager.galleriesVisible();
        binding.chipGallery.setVisibility(adult ? View.VISIBLE : View.GONE);

        binding.typeChips.setOnCheckedStateChangeListener((g, ids) -> {
            int id = ids.isEmpty() ? binding.chipAll.getId() : ids.get(0);
            String t = "";
            if (id == binding.chipManga.getId()) t = ContentType.MANGA;
            else if (id == binding.chipGallery.getId()) t = ContentType.GALLERY;
            else if (id == binding.chipNovel.getId()) t = ContentType.NOVEL;
            vm.setTypeFilter(t);
        });

        binding.searchView.setOnQueryTextListener(new SearchView.OnQueryTextListener() {
            @Override public boolean onQueryTextSubmit(String q) { vm.search(q); binding.searchView.clearFocus(); return true; }
            @Override public boolean onQueryTextChange(String t) { if (t.isEmpty() && !vm.getCurrentQuery().isEmpty()) vm.search(""); return false; }
        });
        String existing = vm.getCurrentQuery();
        if (!existing.isEmpty()) binding.searchView.setQuery(existing, false);

        vm.results.observe(getViewLifecycleOwner(), list -> {
            adapter.submitList(list == null ? null : new java.util.ArrayList<>(list));
            boolean empty = list == null || list.isEmpty();
            boolean busy = Boolean.TRUE.equals(vm.loading.getValue());
            binding.emptySearch.setVisibility(empty && !busy ? View.VISIBLE : View.GONE);
        });
        vm.loading.observe(getViewLifecycleOwner(), b ->
                binding.progressBar.setVisibility(Boolean.TRUE.equals(b) ? View.VISIBLE : View.GONE));
        vm.status.observe(getViewLifecycleOwner(), s -> binding.statusLine.setText(s));

        vm.openedTitle.observe(getViewLifecycleOwner(), id -> {
            if (id == null) return;
            vm.openedTitle.setValue(null);
            if (getActivity() instanceof MainActivity)
                ((MainActivity) getActivity()).pushFragment(MangaDetailFragment.newInstance(id), "detail_" + id);
        });

        if (vm.results.getValue() == null || vm.results.getValue().isEmpty()) vm.search(existing);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
