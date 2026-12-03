package com.fountainpdl.comifountain.ui.settings;

import android.widget.EditText;
import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ToastManager;

public class SettingsAppearanceFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Appearance"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout theme = SettingsKit.section(ctx, c, "Theme");
        SettingsKit.choice(ctx, theme, "App theme", new String[]{"Dark", "AMOLED", "Light"},
            new String[]{"dark", "amoled", "light"}, p::getTheme, p::setTheme,
            () -> { if (getActivity() != null) getActivity().recreate(); });
        SettingsKit.choice(ctx, theme, "Accent style", new String[]{"Solid", "Dual-shift", "Material You"},
            new String[]{"solid", "dual-shift", "material-you"}, p::getSubTheme, p::setSubTheme,
            () -> { if (getActivity() != null) getActivity().recreate(); });

        LinearLayout colors = SettingsKit.section(ctx, c, "Colors");
        SettingsKit.action(ctx, colors, "Primary color", p.getPrimaryColor(), v -> colorPick(p, true));
        SettingsKit.action(ctx, colors, "Secondary color", p.getSecondaryColor(), v -> colorPick(p, false));
    }

    private void colorPick(AppPreferences p, boolean primary) {
        EditText et = new EditText(requireContext());
        et.setText(primary ? p.getPrimaryColor() : p.getSecondaryColor());
        new androidx.appcompat.app.AlertDialog.Builder(requireContext())
            .setTitle(primary ? "Primary color (#RRGGBB)" : "Secondary color (#RRGGBB)").setView(et)
            .setPositiveButton("Apply", (d, w) -> {
                String v = et.getText().toString().trim();
                try {
                    android.graphics.Color.parseColor(v);
                    if (primary) p.setPrimaryColor(v); else p.setSecondaryColor(v);
                    if (getActivity() != null) getActivity().recreate();
                } catch (Exception e) { ToastManager.show(requireContext(), "Invalid color"); }
            }).setNegativeButton("Cancel", null).show();
    }
}
