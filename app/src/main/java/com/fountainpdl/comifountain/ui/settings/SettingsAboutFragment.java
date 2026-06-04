package com.fountainpdl.comifountain.ui.settings;
import android.widget.*;
public class SettingsAboutFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "About"; }
    @Override protected void buildContent(LinearLayout c) {
        addPicker(c, "App",       "ComiFountain",          null);
        addPicker(c, "Version",   "1.0.0",                 null);
        addPicker(c, "Developer", "FountainPDL + Claude",  null);
    }
}
