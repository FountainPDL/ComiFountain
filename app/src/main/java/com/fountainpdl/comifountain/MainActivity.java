package com.fountainpdl.comifountain;

import android.os.Bundle;
import android.view.View;
import android.view.WindowInsetsController;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.view.WindowCompat;
import androidx.fragment.app.Fragment;
import androidx.fragment.app.FragmentManager;
import com.fountainpdl.comifountain.databinding.ActivityMainBinding;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.fountainpdl.comifountain.ui.history.HistoryFragment;
import com.fountainpdl.comifountain.ui.library.LibraryFragment;
import com.fountainpdl.comifountain.ui.search.SearchFragment;
import com.fountainpdl.comifountain.ui.sources.SourcesFragment;
import com.fountainpdl.comifountain.ui.updates.UpdatesFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsFragment;

public class MainActivity extends AppCompatActivity {
    private ActivityMainBinding binding;
    public static final String TAG_LIBRARY  = "library";
    public static final String TAG_SEARCH   = "search";
    public static final String TAG_SOURCES  = "sources";
    public static final String TAG_UPDATES  = "updates";
    public static final String TAG_SETTINGS = "settings";
    public static final String TAG_HISTORY  = "history";
    public static final String TAG_MORE     = "more";

    /** App-wide text size (Settings -> General). Applied by overriding the font scale of this activity's configuration. */
    @Override protected void attachBaseContext(android.content.Context base) {
        try {
            int pct = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(base).getFontScale();
            if (pct != 100) {
                android.content.res.Configuration cfg = new android.content.res.Configuration(base.getResources().getConfiguration());
                cfg.fontScale = base.getResources().getConfiguration().fontScale * pct / 100f;
                base = base.createConfigurationContext(cfg);
            }
        } catch (Throwable ignored) { }
        super.attachBaseContext(base);
    }

    @Override protected void onStop() {
        super.onStop();
        if (!isChangingConfigurations()) com.fountainpdl.comifountain.security.PinManager.lock();   // leaving the app re-hides galleries
    }

    @Override protected void onCreate(Bundle saved) {
        ThemeHelper.apply(this);
        super.onCreate(saved);
        WindowCompat.setDecorFitsSystemWindows(getWindow(), true);
        binding = ActivityMainBinding.inflate(getLayoutInflater());
        setContentView(binding.getRoot());
        setupNav();
        // The bottom bar is visible exactly when no detail/reader page is stacked on top.
        // (popBackStack() is asynchronous, so the count must be read from this listener, never right after the call.)
        getSupportFragmentManager().addOnBackStackChangedListener(this::syncNavVisibility);
        syncNavVisibility();
        getOnBackPressedDispatcher().addCallback(this, new androidx.activity.OnBackPressedCallback(true) {
            @Override public void handleOnBackPressed() {
                FragmentManager fm = getSupportFragmentManager();
                if (fm.getBackStackEntryCount() > 0) { fm.popBackStack(); return; }
                if (binding.bottomNav.getSelectedItemId() != R.id.nav_library) {
                    binding.bottomNav.setSelectedItemId(R.id.nav_library);
                    return;
                }
                if (com.fountainpdl.comifountain.preference.AppPreferences.getInstance(MainActivity.this).isConfirmExit()
                        && System.currentTimeMillis() - lastBack > 2000) {
                    lastBack = System.currentTimeMillis();
                    com.fountainpdl.comifountain.ui.common.ToastManager.show(MainActivity.this, "Press back again to exit");
                    return;
                }
                setEnabled(false);
                getOnBackPressedDispatcher().onBackPressed();
            }
        });
        applyNavLabels();
        if (saved == null) {
            String start = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(this).getStartTab();
            int id = "updates".equals(start) ? R.id.nav_updates : "history".equals(start) ? R.id.nav_history
                   : ("sources".equals(start) || "search".equals(start)) ? R.id.nav_sources : R.id.nav_library;
            binding.bottomNav.setSelectedItemId(id);   // also shows the matching fragment
            autoUpdateLibrary();
        }
    }

    /** At most every 6 hours, refresh all library titles in the background. */
    private void autoUpdateLibrary() {
        com.fountainpdl.comifountain.preference.AppPreferences prefs =
            com.fountainpdl.comifountain.preference.AppPreferences.getInstance(this);
        if (!prefs.isAutoUpdate()) return;
        android.content.SharedPreferences sp = getSharedPreferences("cf_meta", MODE_PRIVATE);
        long last = sp.getLong("last_library_update", 0);
        if (System.currentTimeMillis() - last < prefs.getUpdateInterval() * 60L * 60 * 1000) return;
        sp.edit().putLong("last_library_update", System.currentTimeMillis()).apply();
        // run well after launch so start-up and the first screens stay fast
        new android.os.Handler(android.os.Looper.getMainLooper()).postDelayed(() ->
            new com.fountainpdl.comifountain.search.LibraryUpdater(this,
                ((ComiFountainApp) getApplication()).getRepository()).run(null), 20_000);
    }

    private long lastBack = 0;

    private void applyNavLabels() {
        String m = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(this).getNavLabels();
        binding.bottomNav.setLabelVisibilityMode("unlabeled".equals(m)
            ? com.google.android.material.navigation.NavigationBarView.LABEL_VISIBILITY_UNLABELED
            : "selected".equals(m) ? com.google.android.material.navigation.NavigationBarView.LABEL_VISIBILITY_SELECTED
            : com.google.android.material.navigation.NavigationBarView.LABEL_VISIBILITY_LABELED);
    }

    private void setupNav() {
        binding.bottomNav.setOnItemSelectedListener(item -> {
            int id = item.getItemId();
            if (id == R.id.nav_library)  { showFragment(TAG_LIBRARY);  return true; }
            if (id == R.id.nav_sources)  { showFragment(TAG_SOURCES);  return true; }
            if (id == R.id.nav_updates)  { showFragment(TAG_UPDATES);  return true; }
            if (id == R.id.nav_history)  { showFragment(TAG_HISTORY);  return true; }
            if (id == R.id.nav_more)     { showFragment(TAG_MORE);     return true; }
            return false;
        });
    }

    @Override public boolean dispatchKeyEvent(android.view.KeyEvent e) {
        int k = e.getKeyCode();
        if ((k == android.view.KeyEvent.KEYCODE_VOLUME_UP || k == android.view.KeyEvent.KEYCODE_VOLUME_DOWN)
                && e.getAction() == android.view.KeyEvent.ACTION_DOWN) {
            Fragment f = getSupportFragmentManager().findFragmentById(R.id.fragment_container);
            if (f instanceof com.fountainpdl.comifountain.ui.reader.ReaderFragment
                    && ((com.fountainpdl.comifountain.ui.reader.ReaderFragment) f).onVolumeKey(k == android.view.KeyEvent.KEYCODE_VOLUME_UP))
                return true;
        }
        return super.dispatchKeyEvent(e);
    }

    private void syncNavVisibility() {
        boolean stacked = getSupportFragmentManager().getBackStackEntryCount() > 0;
        binding.bottomNav.setVisibility(stacked ? View.GONE : View.VISIBLE);
        if (!stacked) showSystemBars();
    }

    public void showFragment(String tag) {
        FragmentManager fm = getSupportFragmentManager();
        // clear stacked pages first, synchronously, so they cannot be restored on top of the new tab
        fm.popBackStackImmediate(null, FragmentManager.POP_BACK_STACK_INCLUSIVE);
        Fragment f = fm.findFragmentByTag(tag);
        if (f == null) f = make(tag);
        fm.beginTransaction().replace(R.id.fragment_container, f, tag).commit();
        syncNavVisibility();
    }

    public void pushFragment(Fragment f, String tag) {
        getSupportFragmentManager().beginTransaction()
            .replace(R.id.fragment_container, f, tag)
            .addToBackStack(tag).commit();
    }

    private Fragment make(String tag) {
        switch (tag) {
            case TAG_LIBRARY:  return new LibraryFragment();
            case TAG_SEARCH:   return new SearchFragment();
            case TAG_SOURCES:  return new SourcesFragment();
            case TAG_UPDATES:  return com.fountainpdl.comifountain.ui.updates.RecentsFragment.of(false);
            case TAG_HISTORY:  return com.fountainpdl.comifountain.ui.updates.RecentsFragment.of(true);
            case TAG_MORE:     return new com.fountainpdl.comifountain.ui.more.MoreFragment();
            case TAG_SETTINGS: return new SettingsFragment();
            default:           return new LibraryFragment();
        }
    }

    public void hideSystemBars() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R) {
            getWindow().getInsetsController().hide(
                android.view.WindowInsets.Type.statusBars() |
                android.view.WindowInsets.Type.navigationBars());
            getWindow().getInsetsController().setSystemBarsBehavior(
                WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
        }
    }

    public void showSystemBars() {
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.R)
            getWindow().getInsetsController().show(
                android.view.WindowInsets.Type.statusBars() |
                android.view.WindowInsets.Type.navigationBars());
    }
}
