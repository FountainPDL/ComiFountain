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
        final Runnable[] refresh = { () -> { } };
        Runnable fire = () -> refresh[0].run();
        refresh[0] = addCardPreview(ctx, cards, p);
        SettingsKit.slider(ctx, cards, "Cover corner radius", 0, 28, 2, p::getCoverRadius, v -> { p.setCoverRadius(v); fire.run(); }, " dp");
        SettingsKit.toggle(ctx, cards, "Title on cover", "Show the title over the cover in grid view", p.isTitleOverlay(), v -> { p.setTitleOverlay(v); fire.run(); });
        SettingsKit.toggle(ctx, cards, "Unread badge", "Number of unread chapters", p.isShowUnread(), v -> { p.setShowUnread(v); fire.run(); });
        SettingsKit.toggle(ctx, cards, "Source badge", "Show how many sources carry a title", p.isShowSourceBadge(), v -> { p.setShowSourceBadge(v); fire.run(); });
        SettingsKit.toggle(ctx, cards, "Type badge", "Manga / gallery / novel label", p.isShowTypeBadge(), v -> { p.setShowTypeBadge(v); fire.run(); });
    }

    /** Live preview: the real card layout with sample data; the returned Runnable re-reads the preferences. */
    private static Runnable addCardPreview(android.content.Context ctx, LinearLayout parent, AppPreferences p) {
        android.widget.FrameLayout box = new android.widget.FrameLayout(ctx);
        int pad = SettingsKit.dp(ctx, 12);
        box.setPadding(pad, pad, pad, pad);
        android.view.View card = android.view.LayoutInflater.from(ctx).inflate(R.layout.item_manga_card, box, false);
        android.widget.FrameLayout.LayoutParams lp = new android.widget.FrameLayout.LayoutParams(SettingsKit.dp(ctx, 130), android.view.ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.gravity = android.view.Gravity.CENTER_HORIZONTAL;
        box.addView(card, lp);
        parent.addView(box);
        android.widget.TextView title = card.findViewById(R.id.manga_title);
        android.widget.TextView unread = card.findViewById(R.id.manga_unread_badge);
        android.widget.TextView src = card.findViewById(R.id.manga_source_badge);
        android.widget.TextView type = card.findViewById(R.id.manga_type_badge);
        android.widget.ImageView cover = card.findViewById(R.id.manga_cover);
        title.setText("Sample Title Goes Here");
        unread.setText("12"); src.setText("3 sources"); type.setText("Manga");
        cover.setImageResource(R.drawable.ic_manga_placeholder);
        cover.setScaleType(android.widget.ImageView.ScaleType.CENTER);
        card.setClickable(false);
        Runnable r = () -> {
            ((com.google.android.material.card.MaterialCardView) card).setRadius(SettingsKit.dp(ctx, p.getCoverRadius()));
            card.findViewById(R.id.manga_title_bar).setVisibility(p.isTitleOverlay() ? android.view.View.VISIBLE : android.view.View.GONE);
            unread.setVisibility(p.isShowUnread() ? android.view.View.VISIBLE : android.view.View.GONE);
            src.setVisibility(p.isShowSourceBadge() ? android.view.View.VISIBLE : android.view.View.GONE);
            type.setVisibility(p.isShowTypeBadge() ? android.view.View.VISIBLE : android.view.View.GONE);
        };
        r.run();
        return r;
    }
}

