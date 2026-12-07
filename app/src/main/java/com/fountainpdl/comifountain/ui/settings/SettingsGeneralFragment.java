package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsGeneralFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "General"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);
        LinearLayout nav = SettingsKit.section(ctx, c, "Navigation");
        SettingsKit.choice(ctx, nav, "Start screen", new String[]{"Library", "Updates", "History", "Browse"},
            new String[]{"library", "updates", "history", "sources"}, p::getStartTab, p::setStartTab, null);
        SettingsKit.choice(ctx, nav, "Bottom bar labels", new String[]{"Always", "Selected only", "Never"},
            new String[]{"labeled", "selected", "unlabeled"}, p::getNavLabels, p::setNavLabels,
            () -> { if (getActivity() != null) getActivity().recreate(); });
        SettingsKit.toggle(ctx, nav, "Confirm before exiting", "Ask when pressing back on the first screen", p.isConfirmExit(), p::setConfirmExit);
        LinearLayout look = SettingsKit.section(ctx, c, "Text");
        SettingsKit.choice(ctx, look, "Text size", new String[]{"Small (85%)", "Default", "Large (115%)", "Extra large (130%)"},
            new String[]{"85", "100", "115", "130"}, () -> String.valueOf(p.getFontScale()),
            v -> p.setFontScale(Integer.parseInt(v)), () -> { if (getActivity() != null) getActivity().recreate(); });
        LinearLayout upd = SettingsKit.section(ctx, c, "Recents");
        SettingsKit.toggle(ctx, upd, "Only unread in Updates", "Hide chapters you have already read", p.isUpdatesOnlyUnread(), p::setUpdatesOnlyUnread);
    }
}
