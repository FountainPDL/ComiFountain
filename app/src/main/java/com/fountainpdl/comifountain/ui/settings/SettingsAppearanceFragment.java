package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;

public class SettingsAppearanceFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Appearance"; }

    private void restyle() { if (getActivity() != null) getActivity().recreate(); }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout theme = SettingsKit.section(ctx, c, "Theme");
        SettingsKit.choice(ctx, theme, "Light / dark", R.drawable.ic_palette,
            new String[]{"Follow system", "Light", "Dark"}, new String[]{"system", "light", "dark"},
            p::getThemeMode, v -> { p.setThemeMode(v); ThemeHelper.applyNightMode(ctx); }, null);
        SettingsKit.toggle(ctx, theme, "AMOLED black", "Pure black backgrounds in dark mode", p.isAmoled(), v -> { p.setAmoled(v); restyle(); });

        LinearLayout acc = SettingsKit.section(ctx, c, "Accent colours");
        String[] styleLabels = ThemeHelper.isMaterialYouAvailable()
            ? new String[]{"Single colour", "Dual shift (two colours)", "Material You (wallpaper)"}
            : new String[]{"Single colour", "Dual shift (two colours)"};
        String[] styleValues = ThemeHelper.isMaterialYouAvailable()
            ? new String[]{"solid", "dual", "material-you"} : new String[]{"solid", "dual"};
        SettingsKit.choice(ctx, acc, "Accent style", styleLabels, styleValues, p::getAccentStyle, p::setAccentStyle, this::restyle);
        if (!"material-you".equals(p.getAccentStyle())) {
            SettingsKit.swatches(ctx, acc, "Primary colour", ThemeHelper.ACCENTS, p::getAccent, p::setAccent, this::restyle);
            if ("dual".equals(p.getAccentStyle())) {
                SettingsKit.swatches(ctx, acc, "Second colour", ThemeHelper.ACCENTS, p::getAccent2, p::setAccent2, this::restyle);
                SettingsKit.toggle(ctx, acc, "Shift animation", "The two colours slowly trade places on headers", p.isShiftAnim(), p::setShiftAnim);
            }
        } else {
            SettingsKit.action(ctx, acc, "Colours follow your wallpaper", "Material You is on", null);
        }

        LinearLayout cards = SettingsKit.section(ctx, c, "Cards");
        SettingsKit.slider(ctx, cards, "Cover corner radius", 0, 28, 2, p::getCoverRadius, p::setCoverRadius, " dp");
        SettingsKit.toggle(ctx, cards, "Title on cover", "Show the title over the cover in grid view", p.isTitleOverlay(), p::setTitleOverlay);
        SettingsKit.toggle(ctx, cards, "Source badge", "Show how many sources carry a title", p.isShowSourceBadge(), p::setShowSourceBadge);
        SettingsKit.toggle(ctx, cards, "Type badge", "Manga / gallery / novel label", p.isShowTypeBadge(), p::setShowTypeBadge);
    }
}
