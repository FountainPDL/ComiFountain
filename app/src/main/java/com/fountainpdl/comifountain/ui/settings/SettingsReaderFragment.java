package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsReaderFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Reader"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout mode = SettingsKit.section(ctx, c, "Reading mode");
        SettingsKit.choice(ctx, mode, "Default mode",
            new String[]{"Right to left", "Left to right", "Vertical pages", "Webtoon (continuous)", "Webtoon with gaps"},
            new String[]{"rtl", "ltr", "vertical", "webtoon", "vertical-gaps"},
            p::getReadingMode, p::setReadingMode, null);
        SettingsKit.choice(ctx, mode, "Background",
            new String[]{"Black", "Dark gray", "White"},
            new String[]{"black", "gray", "white"},
            p::getBgColor, p::setBgColor, null);

        LinearLayout display = SettingsKit.section(ctx, c, "Display");
        SettingsKit.toggle(ctx, display, "Fullscreen", "Hide the status and navigation bars", p.isFullscreen(), p::setFullscreen);
        SettingsKit.toggle(ctx, display, "Keep screen on", null, p.isKeepScreen(), p::setKeepScreen);
        SettingsKit.toggle(ctx, display, "Page animations", "Animate page turns", p.isPageAnim(), p::setPageAnim);
        SettingsKit.toggle(ctx, display, "Crop borders", "Trim blank margins around pages", p.isCropBorders(), p::setCropBorders);

        LinearLayout color = SettingsKit.section(ctx, c, "Color filter");
        SettingsKit.toggle(ctx, color, "Grayscale", null, p.isGrayscale(), p::setGrayscale);
        SettingsKit.toggle(ctx, color, "Invert colors", null, p.isInvert(), p::setInvert);

        LinearLayout nav = SettingsKit.section(ctx, c, "Navigation");
        SettingsKit.toggle(ctx, nav, "Show page number", null, p.isShowPageNumber(), p::setShowPageNumber);
        SettingsKit.toggle(ctx, nav, "Invert tap zones", "Left tap = next page", p.isInvertTaps(), p::setInvertTaps);
        SettingsKit.toggle(ctx, nav, "Double-tap to zoom", null, p.isDoubleTapZoom(), p::setDoubleTapZoom);
        SettingsKit.toggle(ctx, nav, "Volume keys", "Volume up = previous, down = next page", p.isVolumeKeys(), p::setVolumeKeys);
    }
}
