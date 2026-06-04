package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsLibraryFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Library"; }
    @Override protected void buildContent(LinearLayout c) {
        AppPreferences p = AppPreferences.getInstance(requireContext());
        addHeader(c, "DISPLAY");
        addSwitch(c, "Show unread badge",     null, p.isShowUnread(),     (b,ch) -> {});
        addSwitch(c, "Show downloaded badge", null, p.isShowDownloaded(), (b,ch) -> {});
        addSwitch(c, "Compact grid",          null, p.isLibCompact(),     (b,ch) -> p.setLibCompact(ch));
        addHeader(c, "UPDATES");
        addSwitch(c, "Auto-update library",   null, p.isAutoUpdate(), (b,ch) -> p.setAutoUpdate(ch));
        addPicker(c, "Update interval", p.getUpdateInterval() + " hours", v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Interval")
                .setItems(new String[]{"6 h","12 h","24 h","48 h"},
                    (d,w) -> p.setUpdateInterval(new int[]{6,12,24,48}[w])).show());
        addHeader(c, "CONTENT");
        addSwitch(c, "Show 18+ content",
            "Show adult manga from supported sources",
            p.isShow18Plus(), (b,ch) -> p.setShow18Plus(ch));
    }
}
