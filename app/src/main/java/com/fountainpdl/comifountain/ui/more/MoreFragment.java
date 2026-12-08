package com.fountainpdl.comifountain.ui.more;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;
import com.fountainpdl.comifountain.ui.settings.*;

/** Mihon-style "More" tab: logo, Downloaded only / Incognito switches, then a plain list of destinations. */
public class MoreFragment extends Fragment {

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater i, @Nullable ViewGroup c, @Nullable Bundle s) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);
        ScrollView sv = new ScrollView(ctx);
        sv.setFillViewport(true);
        LinearLayout root = new LinearLayout(ctx);
        root.setOrientation(LinearLayout.VERTICAL);
        sv.addView(root);

        ImageView logo = new ImageView(ctx);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setAdjustViewBounds(true);
        logo.setContentDescription("ComiFountain");
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(SettingsKit.dp(ctx, 200), SettingsKit.dp(ctx, 150));
        lp.gravity = Gravity.CENTER_HORIZONTAL;
        lp.topMargin = SettingsKit.dp(ctx, 24); lp.bottomMargin = SettingsKit.dp(ctx, 12);
        logo.setScaleType(ImageView.ScaleType.FIT_CENTER);
        root.addView(logo, lp);
        addDivider(ctx, root);

        LinearLayout toggles = new LinearLayout(ctx);
        toggles.setOrientation(LinearLayout.VERTICAL);
        root.addView(toggles);
        SettingsKit.toggle(ctx, toggles, "Downloaded only", "Filters all entries to those you have downloaded", R.drawable.ic_offline,
            p.isDownloadedOnly(), p::setDownloadedOnly);
        SettingsKit.toggle(ctx, toggles, "Incognito mode", "Pauses reading history", R.drawable.ic_incognito,
            p.isIncognito(), p::setIncognito);
        pinHolder = new LinearLayout(ctx);
        pinHolder.setOrientation(LinearLayout.VERTICAL);
        root.addView(pinHolder);
        fillPin(ctx);
        pinListener = () -> { if (isAdded()) fillPin(requireContext()); };
        com.fountainpdl.comifountain.security.PinManager.addListener(pinListener);
        addDivider(ctx, root);

        LinearLayout list = new LinearLayout(ctx);
        list.setOrientation(LinearLayout.VERTICAL);
        root.addView(list);
        SettingsKit.action(ctx, list, "Download queue", "Pending and finished downloads", R.drawable.ic_cloud_download,
            x -> open(new DownloadsFragment(), "downloads"));
        SettingsKit.action(ctx, list, "Categories", "Group your library", R.drawable.ic_label,
            x -> open(new com.fountainpdl.comifountain.ui.library.CategoriesFragment(), "categories"));
        SettingsKit.action(ctx, list, "Statistics", "Library, reading and storage numbers", R.drawable.ic_stats,
            x -> open(new com.fountainpdl.comifountain.ui.stats.StatsFragment(), "stats"));
        SettingsKit.action(ctx, list, "Data and storage", "Backup, restore, cache", R.drawable.ic_storage,
            x -> open(new SettingsDataFragment(), "s_data"));
        addDivider(ctx, root);
        LinearLayout list2 = new LinearLayout(ctx);
        list2.setOrientation(LinearLayout.VERTICAL);
        root.addView(list2);
        SettingsKit.action(ctx, list2, "Settings", null, R.drawable.ic_settings,
            x -> open(new SettingsFragment(), "settings"));
        SettingsKit.action(ctx, list2, "About", "Version, credits, crash log", R.drawable.ic_info,
            x -> open(new SettingsAboutFragment(), "s_about"));
        return sv;
    }

    private LinearLayout pinHolder;
    private Runnable pinListener;

    /** Shows "Unlock galleries" / "Lock galleries" only when galleries are hidden behind a PIN. */
    private void fillPin(android.content.Context ctx) {
        pinHolder.removeAllViews();
        if (!com.fountainpdl.comifountain.security.PinManager.isHidingGalleries(ctx)) return;
        boolean locked = com.fountainpdl.comifountain.security.PinManager.isLocked(ctx);
        SettingsKit.action(ctx, pinHolder, locked ? "Unlock galleries" : "Lock galleries",
            locked ? "Galleries are hidden. Enter your PIN to show them" : "Galleries are visible until you leave the app",
            R.drawable.ic_lock, x -> {
                if (com.fountainpdl.comifountain.security.PinManager.isLocked(requireContext()))
                    com.fountainpdl.comifountain.security.PinDialog.show(getParentFragmentManager(),
                        com.fountainpdl.comifountain.security.PinDialog.Mode.VERIFY, "Unlock galleries",
                        new com.fountainpdl.comifountain.security.PinDialog.Callback() {
                            @Override public void onSuccess() { com.fountainpdl.comifountain.security.PinManager.unlock(); }
                        });
                else com.fountainpdl.comifountain.security.PinManager.lock();
            });
    }

    @Override public void onDestroyView() {
        com.fountainpdl.comifountain.security.PinManager.removeListener(pinListener);
        super.onDestroyView();
    }

    private static void addDivider(android.content.Context c, LinearLayout parent) {
        View d = new View(c);
        d.setBackgroundColor(SettingsKit.color(c, com.google.android.material.R.attr.colorOutlineVariant));
        parent.addView(d, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 1));
    }

    private void open(Fragment f, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(f, tag);
    }
}
