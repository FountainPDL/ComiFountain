package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import com.google.android.material.tabs.TabLayout;

/**
 * Mihon-style reader settings: three tabs (Reading mode, General, Custom filter).
 * Settings that only apply when the reader is built call the callback (the reader rebuilds itself);
 * the rest are applied live so the sheet stays open.
 */
public class ReaderSettingsSheet extends BottomSheetDialogFragment {
    public interface Cb { void onChange(); }
    private Cb cb;
    public static ReaderSettingsSheet newInstance() { return new ReaderSettingsSheet(); }
    public void setCb(Cb c) { this.cb = c; }
    private static int lastTab = 0;

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        android.content.Context c = requireContext();
        LinearLayout root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);

        TabLayout tabs = new TabLayout(c);
        tabs.setTabMode(TabLayout.MODE_FIXED);
        tabs.addTab(tabs.newTab().setText("Reading mode"));
        tabs.addTab(tabs.newTab().setText("General"));
        tabs.addTab(tabs.newTab().setText("Custom filter"));
        root.addView(tabs, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        ScrollView sv = new ScrollView(c);
        LinearLayout body = new LinearLayout(c);
        body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(0, 0, 0, SettingsKit.dp(c, 16));
        sv.addView(body);
        root.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, SettingsKit.dp(c, 380)));

        tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(TabLayout.Tab t) { lastTab = t.getPosition(); fill(body, lastTab); }
            @Override public void onTabUnselected(TabLayout.Tab t) { }
            @Override public void onTabReselected(TabLayout.Tab t) { }
        });
        TabLayout.Tab first = tabs.getTabAt(lastTab);
        if (first != null) first.select();
        fill(body, lastTab);
        return root;
    }

    private void fill(LinearLayout body, int tab) {
        body.removeAllViews();
        android.content.Context c = requireContext();
        AppPreferences p = AppPreferences.getInstance(c);
        Runnable rebuild = () -> { if (cb != null) cb.onChange(); };
        if (tab == 0) {
            SettingsKit.choice(c, body, "Reading mode",
                new String[]{"Right to left (manga)", "Left to right", "Vertical pages", "Webtoon", "Webtoon with gaps"},
                new String[]{"rtl", "ltr", "vertical", "webtoon", "vertical-gaps"},
                p::getReadingMode, p::setReadingMode, rebuild);
            SettingsKit.toggle(c, body, "Crop borders", "Trim blank margins around pages", p.isCropBorders(), v -> { p.setCropBorders(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Page transitions", "Animate page turns", p.isPageAnim(), v -> { p.setPageAnim(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Invert tap zones", "Left tap = next page", p.isInvertTaps(), v -> { p.setInvertTaps(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Double-tap to zoom", null, p.isDoubleTapZoom(), v -> { p.setDoubleTapZoom(v); rebuild.run(); });
        } else if (tab == 1) {
            SettingsKit.choice(c, body, "Background colour", new String[]{"Black", "Dark gray", "White"},
                new String[]{"black", "gray", "white"}, p::getBgColor, p::setBgColor, rebuild);
            SettingsKit.toggle(c, body, "Fullscreen", "Hide the status and navigation bars", p.isFullscreen(), v -> { p.setFullscreen(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Keep screen on", null, p.isKeepScreen(), v -> { p.setKeepScreen(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Show page number", null, p.isShowPageNumber(), v -> { p.setShowPageNumber(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Volume keys", "Up = previous, down = next page", p.isVolumeKeys(), p::setVolumeKeys);
        } else {
            SettingsKit.toggle(c, body, "Custom brightness", "Overrides the system brightness while reading", p.isCustomBrightness(), v -> {
                p.setCustomBrightness(v); rebuild.run(); });
            SettingsKit.slider(c, body, "Brightness", 1, 100, 1, p::getBrightness, v -> { p.setBrightness(v); rebuild.run(); }, " %");
            SettingsKit.toggle(c, body, "Grayscale", null, p.isGrayscale(), v -> { p.setGrayscale(v); rebuild.run(); });
            SettingsKit.toggle(c, body, "Invert colours", null, p.isInvert(), v -> { p.setInvert(v); rebuild.run(); });
        }
    }

    private void applyBrightness(AppPreferences p) {
        if (getActivity() == null) return;
        WindowManager.LayoutParams wp = getActivity().getWindow().getAttributes();
        wp.screenBrightness = p.isCustomBrightness() ? Math.max(0.01f, p.getBrightness() / 100f)
                                                     : WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE;
        getActivity().getWindow().setAttributes(wp);
    }
}
