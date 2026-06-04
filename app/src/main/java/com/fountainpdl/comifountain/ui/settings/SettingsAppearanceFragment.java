package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ToastManager;

public class SettingsAppearanceFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Appearance"; }
    @Override protected void buildContent(LinearLayout c) {
        AppPreferences p = AppPreferences.getInstance(requireContext());
        addHeader(c, "THEME");
        addPicker(c, "App Theme", p.getTheme(), v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Theme")
                .setItems(new String[]{"Dark","AMOLED","Light"}, (d,w) -> {
                    p.setTheme(new String[]{"dark","amoled","light"}[w]);
                    ToastManager.show(requireContext(), "Restart to apply");
                }).show());
        addPicker(c, "Sub-theme", p.getSubTheme(), v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Accent Sub-theme")
                .setItems(new String[]{"Solid","Dual-Shift","Material You"}, (d,w) ->
                    p.setSubTheme(new String[]{"solid","dual-shift","material-you"}[w])
                ).show());
        addHeader(c, "COLORS");
        addPicker(c, "Primary Color", p.getPrimaryColor(), v -> colorPick(p, true));
        addPicker(c, "Secondary Color", p.getSecondaryColor(), v -> colorPick(p, false));
    }
    private void colorPick(AppPreferences p, boolean primary) {
        android.widget.EditText et = new android.widget.EditText(requireContext());
        et.setText(primary ? p.getPrimaryColor() : p.getSecondaryColor());
        new androidx.appcompat.app.AlertDialog.Builder(requireContext())
            .setTitle(primary ? "Primary (#hex)" : "Secondary (#hex)").setView(et)
            .setPositiveButton("Apply", (d,w) -> {
                try { android.graphics.Color.parseColor(et.getText().toString());
                    if (primary) p.setPrimaryColor(et.getText().toString());
                    else p.setSecondaryColor(et.getText().toString());
                } catch (Exception e) {
                    com.fountainpdl.comifountain.ui.common.ToastManager
                        .show(requireContext(), "Invalid hex");
                }
            }).setNegativeButton("Cancel", null).show();
    }
}
