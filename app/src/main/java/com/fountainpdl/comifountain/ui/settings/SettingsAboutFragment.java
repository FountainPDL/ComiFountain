package com.fountainpdl.comifountain.ui.settings;

import android.view.Gravity;
import android.widget.*;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.util.CrashLog;

public class SettingsAboutFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "About"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        // both brand images: the full logo on top, the square icon beside the name
        ImageView logo = new ImageView(ctx);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setAdjustViewBounds(true);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, SettingsKit.dp(ctx, 170));
        lp.gravity = Gravity.CENTER;
        c.addView(logo, lp);

        String ver = "";
        try { ver = ctx.getPackageManager().getPackageInfo(ctx.getPackageName(), 0).versionName; } catch (Exception ignored) { }
        LinearLayout card = SettingsKit.section(ctx, c, "ComiFountain");
        SettingsKit.action(ctx, card, "Version", ver, R.drawable.ic_info, null);
        SettingsKit.action(ctx, card, "Developer", "FountainPDL Ministry", null);
        SettingsKit.action(ctx, card, "Sources", "Full list in docs/SOURCES.md on GitHub", null);

        LinearLayout dbg = SettingsKit.section(ctx, c, "Troubleshooting");
        SettingsKit.action(ctx, dbg, "Crash log", "Show the last crash so it can be fixed", R.drawable.ic_bug, x -> showCrash());
    }

    private void showCrash() {
        String log = CrashLog.read(requireContext());
        if (log == null) { com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext(), "No crash recorded"); return; }
        TextView tv = new TextView(requireContext());
        tv.setText(log); tv.setTextSize(11); tv.setTextIsSelectable(true);
        tv.setTypeface(android.graphics.Typeface.MONOSPACE);
        tv.setPadding(SettingsKit.dp(requireContext(), 16), SettingsKit.dp(requireContext(), 8), SettingsKit.dp(requireContext(), 16), 0);
        ScrollView sv = new ScrollView(requireContext());
        sv.addView(tv);
        new androidx.appcompat.app.AlertDialog.Builder(requireContext())
            .setTitle("Last crash").setView(sv)
            .setPositiveButton("Share", (d, w) -> {
                android.content.Intent i = new android.content.Intent(android.content.Intent.ACTION_SEND);
                i.setType("text/plain"); i.putExtra(android.content.Intent.EXTRA_TEXT, log);
                startActivity(android.content.Intent.createChooser(i, "Share crash log"));
            })
            .setNeutralButton("Clear", (d, w) -> CrashLog.clear(requireContext()))
            .setNegativeButton("Close", null).show();
    }
}
