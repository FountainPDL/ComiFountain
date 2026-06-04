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
