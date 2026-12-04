package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsLibraryFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Library"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout display = SettingsKit.section(ctx, c, "Display");
        SettingsKit.choice(ctx, display, "Layout", new String[]{"Grid", "List"}, new String[]{"grid", "list"},
            p::getLibDisplay, p::setLibDisplay, null);
        SettingsKit.choice(ctx, display, "Sort by", new String[]{"Recently read", "Title (A–Z)", "Unread count", "Recently added"},
            new String[]{"recent", "title", "unread", "added"}, p::getLibSort, p::setLibSort, null);
        SettingsKit.choice(ctx, display, "Grid columns", new String[]{"2", "3", "4", "5", "6"}, new String[]{"2", "3", "4", "5", "6"},
            () -> String.valueOf(p.getLibraryCols()), v -> p.setLibraryCols(Integer.parseInt(v)), null);
        SettingsKit.toggle(ctx, display, "Compact cards", null, p.isLibCompact(), p::setLibCompact);
        SettingsKit.toggle(ctx, display, "Unread badge", null, p.isShowUnread(), p::setShowUnread);
        SettingsKit.toggle(ctx, display, "Downloaded badge", null, p.isShowDownloaded(), p::setShowDownloaded);

        LinearLayout upd = SettingsKit.section(ctx, c, "Updates");
        SettingsKit.toggle(ctx, upd, "Auto-update library", "Check for new chapters when the app opens", p.isAutoUpdate(), p::setAutoUpdate);
        SettingsKit.choice(ctx, upd, "Update interval", new String[]{"6 hours", "12 hours", "24 hours", "48 hours"},
            new String[]{"6", "12", "24", "48"},
            () -> String.valueOf(p.getUpdateInterval()), v -> p.setUpdateInterval(Integer.parseInt(v)), null);

        LinearLayout content = SettingsKit.section(ctx, c, "Content");
        SettingsKit.toggle(ctx, content, "Show 18+ content", "Adult manga, galleries and sources", p.isShow18Plus(), p::setShow18Plus);
    }
}
