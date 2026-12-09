package com.fountainpdl.comifountain.ui.library;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import com.google.android.material.tabs.TabLayout;

/** Mihon-style Filter / Sort / Display sheet for the library. Changes apply immediately through the callback. */
public class LibraryDisplaySheet extends BottomSheetDialogFragment {
    public interface Cb { void onChanged(); }
    private Cb cb;
    private static int lastTab = 0;
    public static LibraryDisplaySheet create(Cb cb) { LibraryDisplaySheet s = new LibraryDisplaySheet(); s.cb = cb; return s; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        android.content.Context c = requireContext();
        LinearLayout root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);
        TabLayout tabs = new TabLayout(c);
        tabs.addTab(tabs.newTab().setText("Filter"));
        tabs.addTab(tabs.newTab().setText("Sort"));
        tabs.addTab(tabs.newTab().setText("Display"));
        root.addView(tabs);
        ScrollView sv = new ScrollView(c);
        LinearLayout body = new LinearLayout(c);
        body.setOrientation(LinearLayout.VERTICAL);
        body.setPadding(0, 0, 0, SettingsKit.dp(c, 16));
        sv.addView(body);
        root.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, SettingsKit.dp(c, 340)));
        tabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(TabLayout.Tab t) { lastTab = t.getPosition(); fill(body, lastTab); }
            @Override public void onTabUnselected(TabLayout.Tab t) { }
            @Override public void onTabReselected(TabLayout.Tab t) { }
        });
        TabLayout.Tab t = tabs.getTabAt(lastTab);
        if (t != null) t.select();
        fill(body, lastTab);
        return root;
    }

    private void fill(LinearLayout body, int tab) {
        body.removeAllViews();
        android.content.Context c = requireContext();
        AppPreferences p = AppPreferences.getInstance(c);
        Runnable fire = () -> { if (cb != null) cb.onChanged(); };
        if (tab == 0) {
            SettingsKit.toggle(c, body, "Unread only", "Hide titles with nothing left to read", p.isLibUnreadOnly(), v -> { p.setLibUnreadOnly(v); fire.run(); });
        } else if (tab == 1) {
            SettingsKit.choice(c, body, "Sort by", new String[]{"Recently read", "Title (A–Z)", "Unread count", "Recently added"},
                new String[]{"recent", "title", "unread", "added"}, p::getLibSort, p::setLibSort, fire);
        } else {
            SettingsKit.choice(c, body, "Display", new String[]{"Grid", "List"}, new String[]{"grid", "list"}, p::getLibDisplay, p::setLibDisplay, fire);
            SettingsKit.slider(c, body, "Columns (grid)", 2, 6, 1, p::getLibraryCols, v -> { p.setLibraryCols(v); fire.run(); }, "");
            SettingsKit.choice(c, body, "Grid style", new String[]{"Compact (title on cover)", "Comfortable (title below)", "Cover only"},
                new String[]{"compact", "comfortable", "cover"}, p::getLibStyle, p::setLibStyle, fire);
            SettingsKit.toggle(c, body, "Unread badge", null, p.isShowUnread(), v -> { p.setShowUnread(v); fire.run(); });
            SettingsKit.toggle(c, body, "Downloaded badge", "Number of downloaded chapters", p.isShowDownloaded(), v -> { p.setShowDownloaded(v); fire.run(); });
        }
    }
}
