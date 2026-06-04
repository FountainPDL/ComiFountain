package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import com.google.android.material.tabs.TabLayout;

public class ReaderSettingsSheet extends BottomSheetDialogFragment {
    public interface Cb { void onChange(); }
    private Cb cb;
    public static ReaderSettingsSheet newInstance() { return new ReaderSettingsSheet(); }
    public void setCb(Cb c) { this.cb = c; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        View root = inf.inflate(com.fountainpdl.comifountain.R.layout.sheet_reader_settings, vg, false);
        AppPreferences p = AppPreferences.getInstance(requireContext());
        TabLayout tabs   = root.findViewById(com.fountainpdl.comifountain.R.id.reader_settings_tabs);
        FrameLayout body = root.findViewById(com.fountainpdl.comifountain.R.id.reader_settings_content);
        tabs.addTab(tabs.newTab().setText("Reading Mode"));
        tabs.addTab(tabs.newTab().setText("General"));
        tabs.addTab(tabs.newTab().setText("Color Filter"));
        show(body, 0, p);
        tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(TabLayout.Tab t) { body.removeAllViews(); show(body, t.getPosition(), p); }
            @Override public void onTabUnselected(TabLayout.Tab t) {}
            @Override public void onTabReselected(TabLayout.Tab t) {}
        });
        return root;
    }

    private void show(FrameLayout host, int tab, AppPreferences p) {
        ScrollView sv = new ScrollView(requireContext());
        LinearLayout c = new LinearLayout(requireContext());
        c.setOrientation(LinearLayout.VERTICAL); c.setPadding(24,8,24,16); sv.addView(c);
        if (tab == 0) { // Reading Mode
            String[] labs = {"Right to Left (default)","Left to Right","Vertical","Webtoon","Vertical + Gaps"};
            String[] vals = {"rtl","ltr","vertical","webtoon","vertical-gaps"};
            RadioGroup rg = new RadioGroup(requireContext());
            for (int i = 0; i < labs.length; i++) {
                RadioButton rb = new RadioButton(requireContext());
                rb.setText(labs[i]); rb.setTag(vals[i]);
                rb.setChecked(vals[i].equals(p.getReadingMode())); rg.addView(rb);
            }
            rg.setOnCheckedChangeListener((g,id) -> {
                RadioButton rb = g.findViewById(id);
                if (rb != null) { p.setReadingMode((String)rb.getTag()); fire(); }
            });
            c.addView(rg);
        } else if (tab == 1) { // General
            sw(c,"Fullscreen",        p.isFullscreen(),  (b,ch)->{ p.setFullscreen(ch); fire(); });
            sw(c,"Keep screen on",    false,             null);
            sw(c,"Crop borders",      p.isCropBorders(), (b,ch)->{ p.setCropBorders(ch); fire(); });
            sw(c,"Volume key nav",    false,             null);
            sw(c,"Long-press actions",true,              null);
            sw(c,"Auto-scroll",       false,             null);
        } else { // Color Filter
            sw(c,"Grayscale",      p.isGrayscale(), (b,ch)->{ p.setGrayscale(ch); fire(); });
            sw(c,"Invert colors",  p.isInvert(),    (b,ch)->{ p.setInvert(ch);    fire(); });
            sw(c,"Color filter",   false,           null);
            sw(c,"Custom brightness",false,         null);
        }
        host.addView(sv);
    }

    private void sw(LinearLayout c, String label, boolean checked, CompoundButton.OnCheckedChangeListener l) {
        LinearLayout row = new LinearLayout(requireContext());
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(android.view.Gravity.CENTER_VERTICAL);
        row.setPadding(0,10,0,10);
        TextView tv = new TextView(requireContext()); tv.setText(label); tv.setTextSize(14);
        tv.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        row.addView(tv);
        com.google.android.material.switchmaterial.SwitchMaterial sw =
            new com.google.android.material.switchmaterial.SwitchMaterial(requireContext());
        sw.setChecked(checked); if (l!=null) sw.setOnCheckedChangeListener(l); row.addView(sw);
        c.addView(row);
    }

    private void fire() { if (cb != null) cb.onChange(); }
}
