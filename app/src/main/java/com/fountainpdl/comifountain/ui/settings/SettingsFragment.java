package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;

/** Mihon-style settings hub: back bar and a plain list of categories, each with icon, title and a one-line summary. */
public class SettingsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Settings"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        SettingsKit.action(ctx, c, "Appearance", "Theme, accent colours, cards", R.drawable.ic_palette, x -> open(new SettingsAppearanceFragment(), "s_appearance"));
        SettingsKit.action(ctx, c, "Library", "Layout, chapter list, updates, 18+", R.drawable.ic_library, x -> open(new SettingsLibraryFragment(), "s_library"));
        SettingsKit.action(ctx, c, "Reader", "Reading mode, display, colour filter", R.drawable.ic_reader, x -> open(new SettingsReaderFragment(), "s_reader"));
        SettingsKit.action(ctx, c, "Downloads", "Quality, Wi-Fi only, auto-delete", R.drawable.ic_download, x -> open(new SettingsDownloadsFragment(), "s_downloads"));
        SettingsKit.action(ctx, c, "General", "Start screen, text size, navigation bar", R.drawable.ic_tune, x -> open(new SettingsGeneralFragment(), "s_general"));
        SettingsKit.action(ctx, c, "Security and privacy", "PIN, hidden galleries", R.drawable.ic_lock, x -> open(new SettingsSecurityFragment(), "s_security"));
        SettingsKit.action(ctx, c, "Data and storage", "Backup, restore, cache", R.drawable.ic_storage, x -> open(new SettingsDataFragment(), "s_data"));
        SettingsKit.action(ctx, c, "About", "Version, credits, crash log", R.drawable.ic_info, x -> open(new SettingsAboutFragment(), "s_about"));
    }

    private void open(Fragment target, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(target, tag);
    }
}
