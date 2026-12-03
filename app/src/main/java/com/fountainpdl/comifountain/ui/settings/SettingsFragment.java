package com.fountainpdl.comifountain.ui.settings;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.databinding.FragmentSettingsBinding;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;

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
        LinearLayout root = binding.settingsRoot;
        android.content.Context c = requireContext();

        LinearLayout header = new LinearLayout(c);
        header.setOrientation(LinearLayout.HORIZONTAL);
        header.setGravity(Gravity.CENTER_VERTICAL);
        ImageView logo = new ImageView(c);
        logo.setImageResource(R.drawable.cf_icon);
        int sz = Math.round(48 * c.getResources().getDisplayMetrics().density);
        header.addView(logo, new LinearLayout.LayoutParams(sz, sz));
        TextView t = new TextView(c);
        t.setText("Settings"); t.setTextSize(26); t.setTypeface(t.getTypeface(), android.graphics.Typeface.BOLD);
        t.setPadding(Math.round(12 * c.getResources().getDisplayMetrics().density), 0, 0, 0);
        header.addView(t);
        root.addView(header);

        LinearLayout app = SettingsKit.section(c, root, "App");
        SettingsKit.action(c, app, "Appearance", "Theme, colors, accent", x -> open(new SettingsAppearanceFragment(), "s_appearance"));
        SettingsKit.action(c, app, "Library", "Display, badges, updates, 18+", x -> open(new SettingsLibraryFragment(), "s_library"));
        SettingsKit.action(c, app, "Reader", "Reading mode, display, navigation", x -> open(new SettingsReaderFragment(), "s_reader"));

        LinearLayout data = SettingsKit.section(c, root, "Data");
        SettingsKit.action(c, data, "Downloads", "Queue and downloaded chapters", x -> open(new DownloadsFragment(), "downloads"));
        SettingsKit.action(c, data, "Download settings", "Quality, Wi-Fi only", x -> open(new SettingsDownloadsFragment(), "s_downloads"));
        SettingsKit.action(c, data, "Data and storage", "Backup, restore, clear data", x -> open(new SettingsDataFragment(), "s_data"));

        LinearLayout about = SettingsKit.section(c, root, "About");
        SettingsKit.action(c, about, "About ComiFountain", "Version, credits", x -> open(new SettingsAboutFragment(), "s_about"));
    }

    private void open(Fragment target, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(target, tag);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
