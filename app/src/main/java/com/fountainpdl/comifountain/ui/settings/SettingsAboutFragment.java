package com.fountainpdl.comifountain.ui.settings;

import android.view.Gravity;
import android.widget.*;
import com.fountainpdl.comifountain.R;

public class SettingsAboutFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "About"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        ImageView logo = new ImageView(ctx);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setAdjustViewBounds(true);
        int h = Math.round(180 * ctx.getResources().getDisplayMetrics().density);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, h);
        lp.gravity = Gravity.CENTER;
        c.addView(logo, lp);
        LinearLayout card = SettingsKit.section(ctx, c, "ComiFountain");
        SettingsKit.action(ctx, card, "Version", "1.0.0", null);
        SettingsKit.action(ctx, card, "Developer", "FountainPDL Ministry", null);
        SettingsKit.action(ctx, card, "Sources", "Full list in docs/SOURCES.md on GitHub", null);
    }
}
