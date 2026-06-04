package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsDownloadsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Downloads"; }
    @Override protected void buildContent(LinearLayout c) {
        AppPreferences p = AppPreferences.getInstance(requireContext());
        addHeader(c, "STORAGE");
        addPicker(c, "Download quality", p.getDownloadQuality(), v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Quality")
                .setItems(new String[]{"Original","High (90%)","Medium (75%)","Low (50%)"},
                    (d,w) -> p.setDownloadQuality(new String[]{"original","high","medium","low"}[w])
                ).show());
        addHeader(c, "BEHAVIOUR");
        addSwitch(c, "Wi-Fi only",          null, p.isWifiOnly(),       (b,ch) -> p.setWifiOnly(ch));
        addSwitch(c, "Delete after reading", null, p.isAutoDeleteRead(),(b,ch) -> p.setAutoDeleteRead(ch));
    }
}
