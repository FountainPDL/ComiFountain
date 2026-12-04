package com.fountainpdl.comifountain.ui.settings;

import android.animation.ValueAnimator;
import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.databinding.FragmentSettingsBinding;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;

public class SettingsFragment extends Fragment {
    private FragmentSettingsBinding binding;
    private ValueAnimator shift;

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
        int pad = SettingsKit.dp(c, 16);

        // hero card: brand icon + name on the two-colour accent (it slowly shifts when "dual" style is on)
        LinearLayout hero = new LinearLayout(c);
        hero.setOrientation(LinearLayout.HORIZONTAL);
        hero.setGravity(Gravity.CENTER_VERTICAL);
        hero.setPadding(pad, pad, pad, pad);
        ImageView logo = new ImageView(c);
        logo.setImageResource(R.drawable.cf_icon);
        logo.setClipToOutline(true);
        logo.setOutlineProvider(android.view.ViewOutlineProvider.BACKGROUND);
        int sz = SettingsKit.dp(c, 56);
        hero.addView(logo, new LinearLayout.LayoutParams(sz, sz));
        LinearLayout col = new LinearLayout(c);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(pad, 0, 0, 0);
        TextView t = new TextView(c);
        t.setText("ComiFountain"); t.setTextSize(22); t.setTypeface(t.getTypeface(), android.graphics.Typeface.BOLD);
        t.setTextColor(c.getColor(R.color.cf_on_scrim));
        TextView sub = new TextView(c);
        sub.setText("Settings"); sub.setTextSize(14);
        sub.setTextColor(c.getColor(R.color.cf_on_scrim_dim));
        col.addView(t); col.addView(sub);
        hero.addView(col);
        LinearLayout.LayoutParams hp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        hp.setMargins(pad, pad, pad, 0);
        root.addView(hero, hp);
        shift = ThemeHelper.dualShift(hero);

        LinearLayout look = SettingsKit.section(c, root, "Customize");
        SettingsKit.action(c, look, "Appearance", "Theme, accent colours, Material You", R.drawable.ic_palette, x -> open(new SettingsAppearanceFragment(), "s_appearance"));
        SettingsKit.action(c, look, "Library", "Layout, cards, badges, updates, 18+", R.drawable.ic_library, x -> open(new SettingsLibraryFragment(), "s_library"));
        SettingsKit.action(c, look, "Reader", "Reading mode, display, gestures", R.drawable.ic_reader, x -> open(new SettingsReaderFragment(), "s_reader"));
        SettingsKit.action(c, look, "General", "Start screen, navigation bar", R.drawable.ic_tune, x -> open(new SettingsGeneralFragment(), "s_general"));

        LinearLayout data = SettingsKit.section(c, root, "Data");
        SettingsKit.action(c, data, "Downloads", "Queue and downloaded chapters", R.drawable.ic_cloud_download, x -> open(new DownloadsFragment(), "downloads"));
        SettingsKit.action(c, data, "Download settings", "Quality, Wi-Fi only, auto-delete", R.drawable.ic_download, x -> open(new SettingsDownloadsFragment(), "s_downloads"));
        SettingsKit.action(c, data, "History", "Everything you've read", R.drawable.ic_history, x -> open(new com.fountainpdl.comifountain.ui.history.HistoryFragment(), "history"));
        SettingsKit.action(c, data, "Data and storage", "Backup, restore, clear cache", R.drawable.ic_storage, x -> open(new SettingsDataFragment(), "s_data"));

        LinearLayout about = SettingsKit.section(c, root, "About");
        SettingsKit.action(c, about, "About ComiFountain", "Version, credits, crash log", R.drawable.ic_info, x -> open(new SettingsAboutFragment(), "s_about"));
    }

    private void open(Fragment target, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(target, tag);
    }

    @Override public void onDestroyView() {
        if (shift != null) { shift.cancel(); shift = null; }
        super.onDestroyView(); binding = null;
    }
}
