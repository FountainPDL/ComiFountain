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
        SettingsKit.choice(ctx, display, "Grid style", new String[]{"Compact (title on cover)", "Comfortable (title below)", "Cover only"},
            new String[]{"compact", "comfortable", "cover"}, p::getLibStyle, p::setLibStyle, null);
        SettingsKit.toggle(ctx, display, "Unread badge", null, p.isShowUnread(), p::setShowUnread);
        SettingsKit.toggle(ctx, display, "Downloaded badge", null, p.isShowDownloaded(), p::setShowDownloaded);

        LinearLayout ch = SettingsKit.section(ctx, c, "Chapter list");
        String[] acts = {"Nothing", "Mark read / unread", "Bookmark", "Download"};
        String[] vals = {"none", "read", "bookmark", "download"};
        SettingsKit.choice(ctx, ch, "Swipe left", acts, vals, p::getSwipeLeft, p::setSwipeLeft, null);
        SettingsKit.choice(ctx, ch, "Swipe right", acts, vals, p::getSwipeRight, p::setSwipeRight, null);
        SettingsKit.choice(ctx, ch, "Press and hold", new String[]{"Chapter options menu", "Choose source"}, new String[]{"menu", "source"},
            p::getChapterLongPress, p::setChapterLongPress, null);
        SettingsKit.toggle(ctx, ch, "Hide read chapters", null, p.isHideReadChapters(), p::setHideReadChapters);
        SettingsKit.toggle(ctx, ch, "Oldest first", "Sort the chapter list from chapter 1 up", p.isChapterAscending(), p::setChapterAscending);

        LinearLayout upd = SettingsKit.section(ctx, c, "Updates");
        SettingsKit.toggle(ctx, upd, "Auto-update library", "Check for new chapters in the background and notify you", p.isAutoUpdate(), v -> {
            p.setAutoUpdate(v);
            com.fountainpdl.comifountain.services.UpdateWorker.schedule(ctx);
            if (v && android.os.Build.VERSION.SDK_INT >= 33 && ctx.checkSelfPermission(android.Manifest.permission.POST_NOTIFICATIONS) != android.content.pm.PackageManager.PERMISSION_GRANTED)
                requestPermissions(new String[]{android.Manifest.permission.POST_NOTIFICATIONS}, 71);
        });
        SettingsKit.choice(ctx, upd, "Update interval", new String[]{"6 hours", "12 hours", "24 hours", "48 hours"},
            new String[]{"6", "12", "24", "48"},
            () -> String.valueOf(p.getUpdateInterval()), v -> p.setUpdateInterval(Integer.parseInt(v)),
            () -> com.fountainpdl.comifountain.services.UpdateWorker.schedule(ctx));
        SettingsKit.toggle(ctx, upd, "Only on Wi-Fi", "Don't update over mobile data", p.isUpdateWifiOnly(), v -> { p.setUpdateWifiOnly(v); com.fountainpdl.comifountain.services.UpdateWorker.schedule(ctx); });
        SettingsKit.toggle(ctx, upd, "Only while charging", "Wait until the phone is plugged in", p.isUpdateCharging(), v -> { p.setUpdateCharging(v); com.fountainpdl.comifountain.services.UpdateWorker.schedule(ctx); });

        LinearLayout content = SettingsKit.section(ctx, c, "Content");
        SettingsKit.toggle(ctx, content, "Show 18+ content", "Adult manga, galleries and sources", p.isShow18Plus(), p::setShow18Plus);
    }
}

