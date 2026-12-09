package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsDownloadsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Download settings"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);
        LinearLayout q = SettingsKit.section(ctx, c, "Quality");
        SettingsKit.choice(ctx, q, "Image quality",
            new String[]{"Original — saved exactly as the source serves it", "Data saver — re-compressed, smaller files"},
            new String[]{"original", "saver"},
            p::getDownloadQuality, p::setDownloadQuality, null);
        LinearLayout b = SettingsKit.section(ctx, c, "Behaviour");
        SettingsKit.toggle(ctx, b, "Delete after reading", "Remove a downloaded chapter once it is marked read", p.isAutoDeleteRead(), p::setAutoDeleteRead);
        SettingsKit.toggle(ctx, b, "Download new chapters", "Automatically download chapters found by library updates", p.isAutoDownloadNew(), p::setAutoDownloadNew);
        SettingsKit.toggle(ctx, b, "Wi-Fi only", "Only download on unmetered connections", p.isWifiOnly(), p::setWifiOnly);
    }
}

