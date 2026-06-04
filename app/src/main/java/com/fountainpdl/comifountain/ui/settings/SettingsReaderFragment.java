package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsReaderFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Reader"; }
    @Override protected void buildContent(LinearLayout c) {
        AppPreferences p = AppPreferences.getInstance(requireContext());
        addHeader(c, "READING MODE");
        String[] ml = {"Right to Left","Left to Right","Vertical","Webtoon","Vertical + Gaps"};
        String[] mv = {"rtl","ltr","vertical","webtoon","vertical-gaps"};
        addPicker(c, "Default mode", label(p.getReadingMode()), v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Reading Mode").setItems(ml, (d,w) -> p.setReadingMode(mv[w])).show());
        addHeader(c, "DISPLAY");
        addSwitch(c, "Fullscreen",        null, p.isFullscreen(),  (b,ch) -> p.setFullscreen(ch));
        addSwitch(c, "Keep screen on",    null, p.isKeepScreen(),  (b,ch) -> {});
        addSwitch(c, "Grayscale",         null, p.isGrayscale(),   (b,ch) -> p.setGrayscale(ch));
        addSwitch(c, "Invert colors",     null, p.isInvert(),      (b,ch) -> p.setInvert(ch));
        addSwitch(c, "Crop borders",      null, p.isCropBorders(), (b,ch) -> p.setCropBorders(ch));
        addSwitch(c, "Page animations",   null, p.isPageAnim(),    (b,ch) -> {});
        addHeader(c, "NAVIGATION");
        addSwitch(c, "Volume key navigation",     null, false, null);
        addSwitch(c, "Overscroll to next chapter",null, true,  null);
        addSwitch(c, "Auto-detect webtoon",       "Switch to continuous for long-strip", true, null);
    }
    private String label(String m) {
        switch(m) {
            case "ltr": return "Left to Right";
            case "vertical": return "Vertical";
            case "webtoon": return "Webtoon";
            case "vertical-gaps": return "Vertical + Gaps";
            default: return "Right to Left";
        }
    }
}
