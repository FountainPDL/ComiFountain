#!/data/data/com.termux/files/usr/bin/bash
# ComiFountain update #3: themes (Material You, dual shift, AMOLED), Recents (Updates+History), downloads options, UI refresh, fixed signing key, crash log
set -e
mkdir -p "app"
cat > "app/build.gradle" << 'CF_EOF_0'
plugins {
    id 'com.android.application'
}

android {
    namespace 'com.fountainpdl.comifountain'
    compileSdk 34

    defaultConfig {
        applicationId "com.fountainpdl.comifountain"
        minSdk 28
        targetSdk 34
        versionCode 1
        versionName "1.0.0"
        testInstrumentationRunner "androidx.test.runner.AndroidJUnitRunner"

        javaCompileOptions {
            annotationProcessorOptions {
                arguments += ["room.schemaLocation": "$projectDir/schemas".toString()]
            }
        }
    }

    // Same signing key on every build (CI included), so a new build installs over the previous one
    // instead of failing with "package conflicts with an existing package".
    signingConfigs {
        debug {
            storeFile file('debug.keystore')
            storePassword 'android'
            keyAlias 'androiddebugkey'
            keyPassword 'android'
        }
    }

    buildTypes {
        debug {
            applicationIdSuffix ".debug"
            versionNameSuffix "-debug"
            debuggable true
        }
        release {
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }

    buildFeatures {
        viewBinding true
    }

    lint {
        abortOnError false
    }
}

dependencies {
    // ── Core ──────────────────────────────────────────────────────────────────
    implementation 'androidx.core:core:1.12.0'
    implementation 'androidx.appcompat:appcompat:1.6.1'
    implementation 'androidx.activity:activity:1.8.2'

    // ── UI ────────────────────────────────────────────────────────────────────
    implementation 'com.google.android.material:material:1.11.0'
    implementation 'androidx.constraintlayout:constraintlayout:2.1.4'
    implementation 'androidx.recyclerview:recyclerview:1.3.2'
    implementation 'androidx.viewpager2:viewpager2:1.0.0'
    implementation 'androidx.swiperefreshlayout:swiperefreshlayout:1.1.0'
    implementation 'androidx.coordinatorlayout:coordinatorlayout:1.2.0'

    // ── Fragment / Navigation ─────────────────────────────────────────────────
    implementation 'androidx.fragment:fragment:1.6.2'
    implementation 'androidx.navigation:navigation-fragment:2.7.6'
    implementation 'androidx.navigation:navigation-ui:2.7.6'

    // ── Lifecycle ─────────────────────────────────────────────────────────────
    implementation 'androidx.lifecycle:lifecycle-viewmodel:2.7.0'
    implementation 'androidx.lifecycle:lifecycle-livedata:2.7.0'
    implementation 'androidx.lifecycle:lifecycle-runtime:2.7.0'
    implementation 'androidx.lifecycle:lifecycle-common-java8:2.7.0'

    // ── Room ──────────────────────────────────────────────────────────────────
    implementation 'androidx.room:room-runtime:2.6.1'
    annotationProcessor 'androidx.room:room-compiler:2.6.1'

    // ── Network ───────────────────────────────────────────────────────────────
    implementation 'com.squareup.okhttp3:okhttp:4.12.0'
    implementation 'com.squareup.okhttp3:logging-interceptor:4.12.0'

    // ── Parsing ───────────────────────────────────────────────────────────────
    implementation 'org.jsoup:jsoup:1.17.2'
    implementation 'com.google.code.gson:gson:2.10.1'

    // ── Image Loading ─────────────────────────────────────────────────────────
    implementation 'com.github.bumptech.glide:glide:4.16.0'
    annotationProcessor 'com.github.bumptech.glide:compiler:4.16.0'

    // ── Preferences ───────────────────────────────────────────────────────────
    implementation 'androidx.preference:preference:1.2.1'

    // ── PhotoView (pinch-to-zoom in reader) ───────────────────────────────────
    // Requires jitpack.io in settings.gradle repositories
    implementation 'com.github.chrisbanes:PhotoView:2.3.0'

    // ── DocumentFile (SAF / Local Source) ────────────────────────────────────
    implementation 'androidx.documentfile:documentfile:1.0.1'

    // ── Testing ───────────────────────────────────────────────────────────────
    testImplementation 'junit:junit:4.13.2'
    androidTestImplementation 'androidx.test.ext:junit:1.1.5'
    androidTestImplementation 'androidx.test.espresso:espresso-core:3.5.1'
}
CF_EOF_0
mkdir -p "app"
base64 -d > "app/debug.keystore" << 'CF_B64_1'
MIIKdgIBAzCCCiAGCSqGSIb3DQEHAaCCChEEggoNMIIKCTCCBcAGCSqGSIb3DQEHAaCCBbEEggWt
MIIFqTCCBaUGCyqGSIb3DQEMCgECoIIFQDCCBTwwZgYJKoZIhvcNAQUNMFkwOAYJKoZIhvcNAQUM
MCsEFKcfMgJur4kVjsECpYIed6M4afu3AgInEAIBIDAMBggqhkiG9w0CCQUAMB0GCWCGSAFlAwQB
KgQQypvkkSE4Dw/Vl3hD/aiGRQSCBNAZ4ngci7hZlT1nRUnIkdAyBDBpD7LcDfs4G4WEdbOmuDQh
DnLEPoRGMA132TFSvkcVSfMY043atYuIhays3h90YLP3BAurXJgmi9r9P4uO0rdA7Ew3hS6H3U0/
lfAcZVUu2CbvNgbg1nO9wxIZb6L8k+4sEykzCAVSXdTBCDRUHSP4hopryzwbLOEpOgKBIuXLyRwn
bk72o8iihZ+BG0SQqB+0qDnoqdMu0+8qQ7rRxhDp6TTouI4nbPfuMmSyVLMVuxsoZNaOaFqv1SIa
ox+nUrDNYACdmaWTePwZmaaGe911LW3QZLdWfDjH3TsZc6Ck+CWRL9KM/Z1bRXJnG79iU8FjRkoE
inyhZ5Z49WcUMztlDdwdqsb3eSpOUych/BMuLm1xDcpirefqfzcdO0ewQbRPHBXCSZgcYfqCTQLD
b4Qw/tvaeDML4EBwMcusbpJKG4+Qs5E0s/hBb5DAAQZGJOF/PnIHzTul8MMeW2gRufxUG3/+LCi1
nsygVkG7mC6YFtTbfKauXCPQYz98/ljkxjGtZGRAdmf8cCxzoCtC5OBWo58tJg6uPhDXmrdBr87I
eP9G2aTyviKVegBjyfpeUT9o0nYUmwXYVkALXT4RLW6sxmNwp9c6Kzex/Q0h9gBk/2GKMWuwA8St
qif7Ko69HJ6ZiI3yqZgFQOMdkpuK5dy2sufTkeRJ0TVuLxkwuyBeq1L1EWIm3KyN/gw6e3uqY0cp
xByDz/8txioTq8bBbrXjJC4Wp1TlaP0JvZ13ZJFsZE8EorrVewE462cnb+HoXnXfSFAZEHmHAvcI
M4epjiblslQE9sYsZoWUlc8jouBBcvSd1yRxhopJaJrzQL9LFGorulR0LwfLPxpVU0AhKJslaQhX
xZIJMAeeFm/rDkZo0xUIoWVdJ/qTc0UJ23hwwwfajuqSyD7XGSHofvaWclJ7tfvDpineZrBm/Wje
A6YZbfGyZfpkz5bEtUaBT9LRr28mGWOOxDQbk/rqNv8l9bMj3jUmQ0ye0XcKHftmA/cOJb89GJHy
/iFn0dSCqFEzcgqOkDrM2vGyFEy0kZEQYHrFGJWVdXzm5fJxOeAtyGL+qsbgwv/U+kbl/4scmjkr
1WTuIkDdmbs4oc1eS4Dk/g/6sgZksyLNqyU7amS2Bn3sRrvdE2vXjUBH/JKMjahGe3fRcSdlt8Zm
s8laVEmzQLqYPkYZkYffz3XR0XveFQ0v71oWMxgt6ReEqJkEFM/a7iJzbbIsZ/fjC0jKwajrys0u
I5d9WqdOQ69gIVdcVmnbP1o5RojavHquGiFnrpS+RKws/xAHYOVcVmMiCYzfBseTt6rPHdX//8BD
YDwzjYgeSf3VA0Q1F6SauufZKuVNJr4+Jz6zjYDwMu87f11DOc0MYn7sE2D/M33x/wYbhQWhgnqA
RpaMEWXe5s6D4j7Kz3uk4NOFwIQUTtSsScZA8+EGvI7bz9Ua1UwI50nPQ4FtP6wRl5ZNUmIiUPhM
fG3c/rTohC1e1TMZmD9SJgGPldPFwPj70GwU2lodT5c/6mG4nsUCdpUpZBRMj/SotiUgaS/BfJLm
CI6I/OEml0J91fM7VCBRDPo8KYnluR6s3SQ668GKORRi/Axbi6lJyrz3XvCaaV6U2JjxZF3sqA4f
FDFSMC0GCSqGSIb3DQEJFDEgHh4AYQBuAGQAcgBvAGkAZABkAGUAYgB1AGcAawBlAHkwIQYJKoZI
hvcNAQkVMRQEElRpbWUgMTc5NjM0NTU2MDMzMjCCBEEGCSqGSIb3DQEHBqCCBDIwggQuAgEAMIIE
JwYJKoZIhvcNAQcBMGYGCSqGSIb3DQEFDTBZMDgGCSqGSIb3DQEFDDArBBThSXIpLeoLqoR5m8v4
7x6LUTNnLgICJxACASAwDAYIKoZIhvcNAgkFADAdBglghkgBZQMEASoEEJvp9r4Wftuu87CA0NnA
ACWAggOwORWmLVAzsGi54/FCqjiXXbPxuEJhj3mF1vbEJ4fT8+/ME1FpAWlcd/n9Gix3kLv6nsCB
gnlkdgVfwN5RW2SCRR7QjZDOka6+IZqgbK78jgSfhNtEjA8jjTRmiLfUhn2bSwwRTV5H8rEMtgFH
wK3N+lGSUlOkcg2Ei3MZz/ISsWH9nGNZNZk2Kp+djIHditH/p7f31pSnKGW2dtG1VLgqLEM6fI57
BTmvU7d+oz8cppSEyZ//r6PthaFvRM1M2/DmN4ik0RonMI3YMHUk90QMstWuCdTPaLoTjYANDyaS
mBJeGf+wHgktTkvwMkppOLCC2Q+f1S6B4Wb5CUfW3CRSqz3QDfrTKwZnQz1IN6osxxjovfyHAnr3
pz5j+r90m/kj5XrR915OHLrOTiDdmYMdY00FyR2yhmzuifQPKGULLje9vdh4/wJCyyNzZyuS1Kr0
oUIzlmZlzYJZFJwzbGHR/R8b/0Bc1de/i57YXm+xbMuehe8ffnHV0RpYdHhIvAdeXnrMIM5TGsh9
RY+yDpEeDBcay/3rfaXT140W6g20TYdpg3Gv6PTcbA4PDUtUlmFcTLCg+ZYhkqoXHAETBMmu+akI
PIuuGMEZP2+yVR3aGoRsQ3Knuy90deViH01Yl3cOEy+xBjz7IjQ7eMK74V51sAYUglL6OFwYwXED
2QQslHerxEazlNOBw2igbPTc4GyvN7S7S4Nr4AG5iY9Wjp8b5YS2A6gZUkvPjKAneI3YBlLZAG9p
knl43bRc9Spusab/+Q0DeWkJsO7Al1Dy+0JD3k2bHbZiraP38/qYnV3hNXyGH+VgOuGdeR6gM2fE
I7mwbwuvTE/G/XnMZEXN+o5utPjH7sfVWfvBsyDxUXNO4Pojf47uYq/Ow+Ghie7aPx1YAodf/kwN
2VhKJkkOEdXiXT4WPPki/WrvsJTZW0RCxCcMSorRld47H1Bs6sN/oJpvg+RSFX1y+5n6Ef/UdvnW
TqpSPIU9tP1TT4bRibL7pSJFnvdTAQgZmrK6uE1p6YlqCUsMvV0aEnVJIhO8CDQqQp8GlJ8yE7h+
No9brnPyGF4R7sUND/LiRieza/fEQTEL02DCpmgqYc3wdJQ6slrDXDPoNqqSgTR4bjT+h0+HFmfp
zbHqC2XqGQbRTv/ZaDNkU0Xa4bRJ2gIzM9nLIdKDwSpRppoB5G3w5Rx8ExCzZyrlY7KoJpq9WLCv
DtZSjxFX1ygUS1bhQKWNa8Y5Km1Hu6a6t964KO+wchgyXpJoLhwwTTAxMA0GCWCGSAFlAwQCAQUA
BCDkJHZotl7eQLwGCvJwr8Oi6tYMkPtScbSgtBdfeiA7pAQUfNOfxW/d4lO+2r2jrxpwT0m9aogC
AicQ
CF_B64_1
mkdir -p "app/src/main/java/com/fountainpdl/comifountain"
cat > "app/src/main/java/com/fountainpdl/comifountain/ComiFountainApp.java" << 'CF_EOF_2'
package com.fountainpdl.comifountain;

import android.app.Application;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.db.AppDatabase;

/**
 * ComiFountainApp — global Application class.
 * Declared in AndroidManifest as android:name=".ComiFountainApp"
 */
public class ComiFountainApp extends Application {

    private static ComiFountainApp instance;
    private MangaRepository repository;

    @Override
    public void onCreate() {
        super.onCreate();
        instance = this;
        com.fountainpdl.comifountain.util.CrashLog.install(this);
        com.fountainpdl.comifountain.ui.common.ThemeHelper.applyNightMode(this);
        // Warm up DB on background thread so first query isn't cold
        new Thread(() -> AppDatabase.getInstance(this)).start();
    }

    public static ComiFountainApp getInstance() { return instance; }

    /** App-scoped repository — shared across all ViewModels via their factory. */
    public MangaRepository getRepository() {
        if (repository == null) repository = new MangaRepository(this);
        return repository;
    }
}
CF_EOF_2
mkdir -p "app/src/main/java/com/fountainpdl/comifountain"
cat > "app/src/main/java/com/fountainpdl/comifountain/MainActivity.java" << 'CF_EOF_3'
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
            int id = "updates".equals(start) ? R.id.nav_updates : "search".equals(start) ? R.id.nav_search
                   : "sources".equals(start) ? R.id.nav_sources : R.id.nav_library;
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
            if (id == R.id.nav_search)   { showFragment(TAG_SEARCH);   return true; }
            if (id == R.id.nav_sources)  { showFragment(TAG_SOURCES);  return true; }
            if (id == R.id.nav_updates)  { showFragment(TAG_UPDATES);  return true; }
            if (id == R.id.nav_settings) { showFragment(TAG_SETTINGS); return true; }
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
            case TAG_UPDATES:  return new com.fountainpdl.comifountain.ui.updates.RecentsFragment();
            case TAG_SETTINGS: return new SettingsFragment();
            case TAG_HISTORY:  return new HistoryFragment();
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
CF_EOF_3
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/MangaRepository.java" << 'CF_EOF_4'
package com.fountainpdl.comifountain.data;

import android.content.Context;
import androidx.lifecycle.LiveData;
import com.fountainpdl.comifountain.data.db.*;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.util.ChapterKey;
import com.fountainpdl.comifountain.util.TitleMatcher;
import com.google.gson.Gson;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * The only write path to Room.
 *
 * Rules that keep user data safe:
 *  - never use REPLACE for manga/chapters (it deletes the row first and the foreign keys cascade, which wiped
 *    read state, bookmarks, downloads and history on every re-fetch); insert-if-missing, then update metadata only;
 *  - read state belongs to the merged (unified) chapter, so it is shared by every source that carries it.
 */
public class MangaRepository {

    private final AppDatabase     db;
    private final MangaDao        mangaDao;
    private final ChapterDao      chapterDao;
    private final CategoryDao     categoryDao;
    private final HistoryDao      historyDao;
    private final MangaSourceDao  mangaSourceDao;
    private final ChapterSourceDao chapterSourceDao;
    private final ExecutorService exec = Executors.newFixedThreadPool(4);
    private static final Gson GSON = new Gson();

    public MangaRepository(Context context) {
        db               = AppDatabase.getInstance(context);
        mangaDao         = db.mangaDao();
        chapterDao       = db.chapterDao();
        categoryDao      = db.categoryDao();
        historyDao       = db.historyDao();
        mangaSourceDao   = db.mangaSourceDao();
        chapterSourceDao = db.chapterSourceDao();
    }

    /** Runs work on the repository's background pool. */
    public void run(Runnable r) { exec.execute(r); }

    // ── Library ───────────────────────────────────────────────────────────────

    public LiveData<List<Manga>> getLibraryManga()                      { return mangaDao.getLibraryManga(); }
    public LiveData<List<Manga>> getLibraryMangaByCategory(String cat) { return mangaDao.getLibraryByCategory(cat); }
    public LiveData<List<Manga>> getLibraryByType(String type)         { return mangaDao.getLibraryByType(type); }
    public LiveData<List<Manga>> getMangaWithUpdates()                  { return mangaDao.getMangaWithUpdates(); }
    public LiveData<Integer>     getUpdatesBadgeCount()                 { return mangaDao.getUpdatesBadgeCount(); }
    public LiveData<Manga>       observeManga(String id)                { return mangaDao.observeMangaById(id); }

    /** Blocking — call off the main thread. */
    public Manga getMangaBlocking(String id)        { return mangaDao.getMangaById(id); }
    public List<Manga> getLibraryBlocking()         { return mangaDao.getLibraryMangaSync(); }

    /**
     * Save manga from the network. Inserts the row if it is new; otherwise only refreshes metadata, so the
     * library flag, categories, progress and (via the cascade) chapters/history are never touched.
     */
    public void saveManga(Manga m) { exec.execute(() -> upsertMangaBlocking(m)); }

    public void saveMangaList(List<Manga> list) {
        exec.execute(() -> { for (Manga m : list) upsertMangaBlocking(m); });
    }

    /** Blocking upsert used by the repository and by callers that must have the row before inserting chapters. */
    public void upsertMangaBlocking(Manga m) {
        if (m == null || m.id == null || m.id.isEmpty()) return;
        db.runInTransaction(() -> {
            Manga existing = mangaDao.getMangaById(m.id);
            if (existing == null) {
                if (m.titleKey == null && m.title != null) m.titleKey = TitleMatcher.key(m.title);
                mangaDao.insertIgnore(m);
            } else {
                mergeMeta(existing, m);
            }
            return null;
        });
    }

    /** Fill gaps from the new data; unified titles never let a later source overwrite what is already known. */
    private void mergeMeta(Manga existing, Manga in) {
        boolean unified = existing.isUnified();
        String title  = pick(existing.title,       in.title,       !unified);
        String cover  = pick(existing.cover,       in.cover,       !unified);
        String desc   = pick(existing.description, in.description, !unified);
        String author = pick(existing.author,      in.author,      !unified);
        String status = pick(existing.status,      in.status,      !unified);
        String url    = pick(existing.url,         in.url,         !unified);
        List<String> genres = (existing.genres == null || existing.genres.isEmpty()
                               || (!unified && in.genres != null && !in.genres.isEmpty())) && in.genres != null
            ? in.genres : existing.genres;
        String sid  = unified ? existing.sourceId   : (in.sourceId   != null ? in.sourceId   : existing.sourceId);
        String sname = unified ? existing.sourceName : (in.sourceName != null ? in.sourceName : existing.sourceName);
        mangaDao.updateMeta(existing.id, title, cover, desc, author, genres, status, url, sid, sname);
    }

    private static String pick(String old, String incoming, boolean preferIncoming) {
        boolean oldEmpty = old == null || old.isEmpty() || "unknown".equalsIgnoreCase(old);
        boolean inEmpty  = incoming == null || incoming.isEmpty();
        if (inEmpty) return old;
        if (oldEmpty || preferIncoming) return incoming;
        return old;
    }

    public void updateManga(Manga m) { exec.execute(() -> mangaDao.updateManga(m)); }

    // ── Unified titles (one entry, many sources) ──────────────────────────────

    /**
     * Finds or creates the unified title for these hits and attaches every hit as a source.
     * The same work reached through different sources or spellings resolves to the same id, which is
     * what keeps the library free of duplicates. Blocking — call off the main thread.
     */
    public String ensureUnified(String title, String contentType, String cover, List<SourceHit> hits) {
        if (hits == null || hits.isEmpty()) throw new IllegalArgumentException("no sources for " + title);
        final String type = contentType == null || contentType.isEmpty() ? "manga" : contentType;
        return db.runInTransaction(() -> {
            java.util.LinkedHashSet<String> names = new java.util.LinkedHashSet<>();
            names.add(title);
            for (SourceHit h : hits) { if (h.title != null) names.add(h.title); if (h.altTitles != null) names.addAll(h.altTitles); }
            String id = null;
            for (Manga c : mangaDao.getUnifiedTitles()) {
                String ct = c.contentType == null || c.contentType.isEmpty() ? "manga" : c.contentType;
                if (!ct.equals(type)) continue;
                java.util.List<String> theirs = c.altTitleListOrEmpty();
                theirs.add(c.title);
                if (TitleMatcher.anyMatch(names, theirs)) { id = c.id; break; }
            }
            if (id == null) id = TitleMatcher.unifiedId(title, type);

            if (mangaDao.getMangaById(id) == null) {
                SourceHit first = hits.get(0);
                Manga m = new Manga(id, title, cover, first.sourceId, first.sourceName);
                m.titleKey = TitleMatcher.key(title);
                m.contentType = type;
                m.url = first.url;
                mangaDao.insertIgnore(m);
            } else {
                Manga ex = mangaDao.getMangaById(id);
                if ((ex.cover == null || ex.cover.isEmpty()) && cover != null) {
                    mangaDao.updateMeta(ex.id, ex.title, cover, ex.description, ex.author,
                        ex.genres, ex.status, ex.url, ex.sourceId, ex.sourceName);
                }
            }
            int priority = mangaSourceDao.getForManga(id).size();
            for (SourceHit h : hits) attachSource(id, h, priority++);
            mergeAltTitles(id, names);
            return id;
        });
    }

    /** Adds names to a title's alternative-name list (never the title itself, never duplicates). Blocking. */
    public void mergeAltTitles(String mangaId, java.util.Collection<String> extra) {
        Manga m = mangaDao.getMangaById(mangaId);
        if (m == null || extra == null) return;
        java.util.LinkedHashSet<String> all = new java.util.LinkedHashSet<>(m.altTitleListOrEmpty());
        for (String n : extra) {
            if (n == null) continue;
            n = n.trim();
            if (n.isEmpty() || n.equalsIgnoreCase(m.title)) continue;
            if (all.size() < 30) all.add(n);
        }
        String joined = android.text.TextUtils.join("\n", all);
        if (!joined.equals(m.altTitles == null ? "" : m.altTitles)) mangaDao.setAltTitles(mangaId, joined);
    }

    /** Adds (or refreshes) one source of a title. Blocking. */
    public void attachSource(String mangaId, SourceHit h, int priority) {
        if (h == null || h.sourceId == null) return;
        MangaSource ms = new MangaSource();
        ms.mangaId = mangaId; ms.sourceId = h.sourceId;
        ms.rawId = h.rawId; ms.url = h.url; ms.sourceTitle = h.title; ms.cover = h.cover;
        ms.priority = priority;
        if (mangaSourceDao.insertIgnore(ms) == -1L)
            mangaSourceDao.updateInfo(mangaId, h.sourceId, h.rawId, h.url, h.title, h.cover);
    }

    public List<MangaSource> getSourcesBlocking(String mangaId) { return mangaSourceDao.getForManga(mangaId); }
    public LiveData<List<MangaSource>> observeSources(String mangaId) { return mangaSourceDao.observeForManga(mangaId); }
    public void markSourceFailed(String mangaId, String sourceId) {
        mangaSourceDao.markFailed(mangaId, sourceId, System.currentTimeMillis());
    }
    public void setPreferredSource(String mangaId, String sourceIdOrNull) {
        exec.execute(() -> mangaDao.setPreferredSource(mangaId, sourceIdOrNull));
    }

    public List<ChapterSource> getChapterSourcesBlocking(String chapterId) {
        return chapterSourceDao.getForChapter(chapterId);
    }
    public LiveData<List<ChapterSourceCount>> observeChapterSourceCounts(String mangaId) {
        return chapterSourceDao.observeCounts(mangaId);
    }
    public Chapter getChapterBlocking(String chapterId) { return chapterDao.getChapterById(chapterId); }
    public List<Chapter> getChaptersBlocking(String mangaId) { return chapterDao.getChaptersForMangaSync(mangaId); }

    // ── Library management ────────────────────────────────────────────────────

    public void addToLibrary(String id) {
        exec.execute(() -> mangaDao.addToLibrary(id, System.currentTimeMillis()));
    }
    public void removeFromLibrary(String id) {
        exec.execute(() -> mangaDao.removeFromLibrary(id));
    }
    public void checkIsInLibrary(String id, Callback<Boolean> cb) {
        exec.execute(() -> cb.onResult(mangaDao.isInLibrary(id)));
    }
    public void updateLastRead(String id) {
        exec.execute(() -> mangaDao.updateLastRead(id, System.currentTimeMillis()));
    }
    public void updateCategories(String id, List<String> cats) {
        exec.execute(() -> mangaDao.updateCategories(id, GSON.toJson(cats)));
    }

    // ── Chapters ──────────────────────────────────────────────────────────────

    public LiveData<List<Chapter>> getChaptersForManga(String id) {
        return chapterDao.getChaptersForManga(id);
    }

    /** Chapters of a title, optionally only those a given source carries. */
    public LiveData<List<Chapter>> getChapters(String mangaId, String sourceIdOrNull) {
        return sourceIdOrNull == null
            ? chapterDao.getChaptersForManga(mangaId)
            : chapterDao.getChaptersFromSource(mangaId, sourceIdOrNull);
    }

    /**
     * Merge one source's chapter list into the title. Chapters with the same number from different sources
     * become ONE chapter row (read state shared) with one chapter_sources row per source. Existing rows keep
     * is_read / bookmark / download / page progress. Blocking.
     */
    public void syncChapters(String mangaId, String sourceId, List<Chapter> fromSource) {
        db.runInTransaction(() -> {
            boolean unified = mangaId.startsWith(Manga.UNIFIED_PREFIX);
            Set<String> seen = new HashSet<>();
            for (Chapter c : fromSource) {
                String cid = unified ? mangaId + "#" + ChapterKey.of(c) : c.id;
                Chapter ex = chapterDao.getChapterById(cid);
                if (ex == null) {
                    Chapter nc = new Chapter(cid, mangaId, sourceId, c.title, c.number, c.date);
                    nc.index = c.index;
                    chapterDao.insertIgnore(nc);
                } else {
                    String title  = (ex.title == null || ex.title.isEmpty()) ? c.title : ex.title;
                    float  number = ex.number > 0f ? ex.number : c.number;
                    chapterDao.updateMeta(cid, title, number, Math.max(ex.date, c.date));
                }
                if (!seen.add(cid)) continue; // same number twice in one source: first one wins
                ChapterSource cs = new ChapterSource(cid, sourceId, c.getRawId(), c.title, c.date);
                if (chapterSourceDao.insertIgnore(cs) == -1L)
                    chapterSourceDao.update(cid, sourceId, c.getRawId(), c.title, c.date);
            }
            mangaSourceDao.updateSync(mangaId, sourceId, seen.size(), System.currentTimeMillis(), false);
            syncChapterStats(mangaId);
            return null;
        });
    }

    /** Kept for older call sites; same merge rules. */
    public void saveChapters(List<Chapter> chapters) {
        if (chapters == null || chapters.isEmpty()) return;
        exec.execute(() -> syncChapters(chapters.get(0).mangaId, chapters.get(0).sourceId, chapters));
    }

    public void getFirstUnreadChapter(String id, Callback<Chapter> cb) {
        exec.execute(() -> cb.onResult(chapterDao.getFirstUnreadChapter(id)));
    }
    public void getResumeChapter(String id, Callback<Chapter> cb) {
        exec.execute(() -> {
            Chapter c = chapterDao.getResumeChapter(id);
            if (c == null) c = chapterDao.getFirstUnreadChapter(id);
            cb.onResult(c);
        });
    }

    // ── Read state ────────────────────────────────────────────────────────────

    public void markChapterRead(String chapId, String mangaId) {
        exec.execute(() -> { chapterDao.markRead(chapId); syncChapterStats(mangaId); });
    }
    public void markChapterUnread(String chapId, String mangaId) {
        exec.execute(() -> { chapterDao.markUnread(chapId); syncChapterStats(mangaId); });
    }
    public void markAllRead(String mangaId) {
        exec.execute(() -> { chapterDao.markAllRead(mangaId); syncChapterStats(mangaId); });
    }
    public void markAllUnread(String mangaId) {
        exec.execute(() -> { chapterDao.markAllUnread(mangaId); syncChapterStats(mangaId); });
    }
    public void updateLastPageRead(String chapId, int page) {
        exec.execute(() -> chapterDao.updateLastPageRead(chapId, page));
    }

    // ── Bookmarks ─────────────────────────────────────────────────────────────

    public void setBookmark(String chapId, boolean b) {
        exec.execute(() -> chapterDao.setBookmark(chapId, b));
    }
    public LiveData<List<Chapter>> getBookmarkedChapters(String id) {
        return chapterDao.getBookmarkedChapters(id);
    }

    // ── Downloads ─────────────────────────────────────────────────────────────

    public androidx.lifecycle.LiveData<java.util.List<com.fountainpdl.comifountain.data.model.DownloadedChapter>> observeDownloaded() {
        return chapterDao.observeDownloaded();
    }
    public void markDownloaded(String chapId, String path) {
        exec.execute(() -> chapterDao.markDownloaded(chapId, System.currentTimeMillis(), path));
    }
    public void clearDownload(String chapId) {
        exec.execute(() -> chapterDao.clearDownload(chapId));
    }

    // ── Categories ────────────────────────────────────────────────────────────

    public LiveData<List<Category>> getCategories() { return categoryDao.getAll(); }
    public void addCategory(String name) {
        exec.execute(() -> {
            int pos = categoryDao.count();
            categoryDao.insert(new Category(name, pos));
        });
    }
    public void deleteCategory(Category c) { exec.execute(() -> categoryDao.delete(c)); }

    // ── History ───────────────────────────────────────────────────────────────

    public LiveData<List<HistoryEntry>> getRecentHistory() { return historyDao.getRecent(); }
    public void recordHistory(String mangaId, String chapterId) {
        exec.execute(() -> historyDao.insert(new HistoryEntry(mangaId, chapterId)));
    }
    public LiveData<List<com.fountainpdl.comifountain.data.model.HistoryItem>> getHistoryItems() { return historyDao.getRecentItems(); }
    public void deleteHistory(int id) { exec.execute(() -> historyDao.deleteById(id)); }
    public LiveData<List<com.fountainpdl.comifountain.data.model.UpdateItem>> observeRecentUpdates() { return chapterDao.observeRecentUpdates(); }
    public void clearHistory()                     { exec.execute(historyDao::clearAll); }
    public void clearHistoryForManga(String id)    { exec.execute(() -> historyDao.clearForManga(id)); }

    // ── Search ────────────────────────────────────────────────────────────────

    public LiveData<List<Manga>> searchLibrary(String q) { return mangaDao.searchLibrary(q); }

    // ── Internal ─────────────────────────────────────────────────────────────

    private void syncChapterStats(String mangaId) {
        int    total   = chapterDao.getTotalCount(mangaId);
        int    unread  = chapterDao.getUnreadCount(mangaId);
        List<Chapter> chapters = chapterDao.getChaptersForMangaSync(mangaId);
        long   latest  = 0;
        for (Chapter c : chapters) if (c.date > latest) latest = c.date;
        mangaDao.updateChapterStats(mangaId, total, unread, latest);
    }

    public interface Callback<T> { void onResult(T result); }
}
CF_EOF_4
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/db"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/db/ChapterDao.java" << 'CF_EOF_5'
package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.UpdateItem;
import java.util.List;

@Dao
public interface ChapterDao {

    /** REPLACE wipes read state/bookmarks/downloads and cascades into history; only the backup restore uses it. */
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insertChapter(Chapter c);
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insertChapters(List<Chapter> list);

    @Insert(onConflict = OnConflictStrategy.IGNORE) long insertIgnore(Chapter c);

    @Query("UPDATE chapters SET title = :title, number = :number, date = :date WHERE id = :id")
    void updateMeta(String id, String title, float number, long date);

    @Query("SELECT c.* FROM chapters c INNER JOIN chapter_sources s ON s.chapter_id = c.id " +
           "WHERE c.manga_id = :mangaId AND s.source_id = :sourceId ORDER BY c.number DESC")
    LiveData<List<Chapter>> getChaptersFromSource(String mangaId, String sourceId);
    @Update void updateChapter(Chapter c);
    @Delete void deleteChapter(Chapter c);

    @Query("DELETE FROM chapters WHERE manga_id = :mangaId")
    void deleteChaptersForManga(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId ORDER BY number DESC")
    LiveData<List<Chapter>> getChaptersForManga(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId ORDER BY number DESC")
    List<Chapter> getChaptersForMangaSync(String mangaId);

    @Query("SELECT * FROM chapters WHERE id = :id LIMIT 1")
    Chapter getChapterById(String id);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND is_read = 0 ORDER BY number ASC LIMIT 1")
    Chapter getFirstUnreadChapter(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND is_read = 0 AND last_page_read > 0 ORDER BY number DESC LIMIT 1")
    Chapter getResumeChapter(String mangaId);

    @Query("UPDATE chapters SET is_read = 1 WHERE id = :id")   void markRead(String id);
    @Query("UPDATE chapters SET is_read = 0 WHERE id = :id")   void markUnread(String id);
    @Query("UPDATE chapters SET is_read = 1 WHERE manga_id = :mangaId") void markAllRead(String mangaId);
    @Query("UPDATE chapters SET is_read = 0 WHERE manga_id = :mangaId") void markAllUnread(String mangaId);

    @Query("UPDATE chapters SET last_page_read = :page WHERE id = :id")
    void updateLastPageRead(String id, int page);

    @Query("UPDATE chapters SET bookmarked = :b WHERE id = :id")
    void setBookmark(String id, boolean b);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND bookmarked = 1 ORDER BY number DESC")
    LiveData<List<Chapter>> getBookmarkedChapters(String mangaId);

    @Query("UPDATE chapters SET downloaded_date = :ts, download_path = :path WHERE id = :id")
    void markDownloaded(String id, long ts, String path);

    @Query("UPDATE chapters SET downloaded_date = 0, download_path = NULL WHERE id = :id")
    void clearDownload(String id);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND downloaded_date > 0")
    List<Chapter> getDownloadedChapters(String mangaId);

    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId")             int getTotalCount(String mangaId);
    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId AND is_read = 0") int getUnreadCount(String mangaId);
    @Query("SELECT chapters.*, manga.title AS manga_title, manga.cover AS manga_cover FROM chapters JOIN manga ON manga.id = chapters.manga_id " +
           "WHERE manga.in_library = 1 AND chapters.date > 0 ORDER BY chapters.date DESC, chapters.number DESC LIMIT 300")
    LiveData<List<UpdateItem>> observeRecentUpdates();

    @Query("SELECT chapters.*, manga.title AS manga_title FROM chapters JOIN manga ON manga.id = chapters.manga_id "
         + "WHERE chapters.downloaded_date > 0 ORDER BY manga.title COLLATE NOCASE, chapters.number")
    androidx.lifecycle.LiveData<List<com.fountainpdl.comifountain.data.model.DownloadedChapter>> observeDownloaded();

    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId AND downloaded_date > 0") int getDownloadedCount(String mangaId);
}
CF_EOF_5
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/db"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/db/HistoryDao.java" << 'CF_EOF_6'
package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.HistoryEntry;
import java.util.List;

@Dao
public interface HistoryDao {
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insert(HistoryEntry h);
    @Query("DELETE FROM history WHERE manga_id = :mangaId") void clearForManga(String mangaId);
    @Query("DELETE FROM history") void clearAll();
    @Query("SELECT * FROM history ORDER BY read_at DESC LIMIT 200")
    LiveData<List<HistoryEntry>> getRecent();
    @Query("SELECT h.*, m.title AS manga_title, m.cover AS manga_cover, c.title AS chapter_title, c.number AS chapter_number " +
           "FROM history h JOIN manga m ON m.id = h.manga_id JOIN chapters c ON c.id = h.chapter_id " +
           "WHERE h.read_at = (SELECT MAX(read_at) FROM history WHERE manga_id = h.manga_id) " +
           "GROUP BY h.manga_id ORDER BY h.read_at DESC LIMIT 200")
    LiveData<List<com.fountainpdl.comifountain.data.model.HistoryItem>> getRecentItems();
    @Query("DELETE FROM history WHERE id = :id") void deleteById(int id);
    @Query("SELECT * FROM history WHERE manga_id = :mangaId ORDER BY read_at DESC")
    List<HistoryEntry> getForManga(String mangaId);
    @Query("SELECT * FROM history WHERE chapter_id = :chapterId ORDER BY read_at DESC LIMIT 1")
    HistoryEntry getForChapter(String chapterId);
}
CF_EOF_6
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/model"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/model/HistoryItem.java" << 'CF_EOF_7'
package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** Latest read chapter of a title (query result for the History list). */
public class HistoryItem {
    @Embedded public HistoryEntry entry;
    @ColumnInfo(name = "manga_title")     public String mangaTitle;
    @ColumnInfo(name = "manga_cover")     public String mangaCover;
    @ColumnInfo(name = "chapter_title")   public String chapterTitle;
    @ColumnInfo(name = "chapter_number")  public float  chapterNumber;

    public String chapterName() {
        if (chapterTitle != null && !chapterTitle.isEmpty() && !chapterTitle.equals(String.valueOf(chapterNumber))) return chapterTitle;
        return chapterNumber == (int) chapterNumber ? "Chapter " + (int) chapterNumber : "Chapter " + chapterNumber;
    }
}
CF_EOF_7
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/data/model"
cat > "app/src/main/java/com/fountainpdl/comifountain/data/model/UpdateItem.java" << 'CF_EOF_8'
package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** A chapter of a library title plus the title's name/cover (query result for the Updates list). */
public class UpdateItem {
    @Embedded public Chapter chapter;
    @ColumnInfo(name = "manga_title") public String mangaTitle;
    @ColumnInfo(name = "manga_cover") public String mangaCover;
}
CF_EOF_8
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/preference"
cat > "app/src/main/java/com/fountainpdl/comifountain/preference/AppPreferences.java" << 'CF_EOF_9'
package com.fountainpdl.comifountain.preference;

import android.content.Context;
import android.content.SharedPreferences;

public class AppPreferences {
    private static final String PREFS = "comifountain_prefs";
    private static AppPreferences instance;
    private final SharedPreferences p;

    // Theme
    public static final String KEY_THEME           = "theme";           // dark/light/amoled
    public static final String KEY_SUB_THEME       = "sub_theme";       // none/solid/dual-shift/dynamic/material-you
    public static final String KEY_COLOR_PRIMARY   = "color_primary";
    public static final String KEY_COLOR_SECONDARY = "color_secondary";
    public static final String KEY_SHIFT_COLOR1    = "shift_color1";
    public static final String KEY_SHIFT_COLOR2    = "shift_color2";
    public static final String KEY_SHIFT_SPEED     = "shift_speed";
    public static final String KEY_SHIFT_ANGLE     = "shift_angle";
    // Reader
    public static final String KEY_READING_MODE    = "reading_mode";    // ltr/rtl/vertical/webtoon/vertical-gaps
    public static final String KEY_GRAYSCALE       = "grayscale";
    public static final String KEY_INVERT          = "invert_colors";
    public static final String KEY_CROP_BORDERS    = "crop_borders";
    public static final String KEY_BG_COLOR        = "bg_color";
    public static final String KEY_PRELOAD         = "preload_chapter";
    public static final String KEY_KEEP_SCREEN     = "keep_screen_on";
    public static final String KEY_FULLSCREEN      = "fullscreen_reader";
    public static final String KEY_PAGE_ANIM       = "page_animation";
    public static final String KEY_WEBTOON_GAPS    = "webtoon_gaps";
    public static final String KEY_VOLUME_KEYS     = "volume_keys";
    // Library
    public static final String KEY_LIB_DISPLAY     = "lib_display";     // grid/list
    public static final String KEY_LIB_COLS        = "library_columns";
    public static final String KEY_LIB_COMPACT     = "lib_compact";
    public static final String KEY_SHOW_UNREAD     = "show_unread_badge";
    public static final String KEY_SHOW_DOWNLOADED = "show_downloaded_badge";
    // Download
    public static final String KEY_DOWNLOAD_LOCATION = "download_location";
    public static final String KEY_DOWNLOAD_QUALITY  = "download_quality"; // low/medium/high/original
    public static final String KEY_AUTO_DELETE_READ  = "auto_delete_read";
    public static final String KEY_WIFI_ONLY         = "download_wifi_only";
    // Filter / Content
    public static final String KEY_SHOW_18_PLUS    = "show_18_plus";
    public static final String KEY_DEFAULT_SOURCE  = "default_source";
    public static final String KEY_LOCAL_URI       = "local_source_uri";
    public static final String KEY_DISABLED_SOURCES = "disabled_sources";
    // Updates
    public static final String KEY_AUTO_UPDATE     = "auto_update_library";
    public static final String KEY_UPDATE_INTERVAL = "update_interval_hours";
    // Tracking
    public static final String KEY_TRACK_HISTORY   = "track_reading_history";

    private AppPreferences(Context c) {
        p = c.getApplicationContext().getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }

    public static AppPreferences getInstance(Context c) {
        if (instance == null) synchronized (AppPreferences.class) {
            if (instance == null) instance = new AppPreferences(c);
        }
        return instance;
    }

    // Theme
    public String  getTheme()           { return p.getString(KEY_THEME, "dark"); }
    public String  getSubTheme()        { return p.getString(KEY_SUB_THEME, "solid"); }
    public String  getPrimaryColor()    { return p.getString(KEY_COLOR_PRIMARY, "#9b30ff"); }
    public String  getSecondaryColor()  { return p.getString(KEY_COLOR_SECONDARY, "#e63946"); }
    public String  getShiftColor1()     { return p.getString(KEY_SHIFT_COLOR1, "#9b30ff"); }
    public String  getShiftColor2()     { return p.getString(KEY_SHIFT_COLOR2, "#e63946"); }
    public int     getShiftSpeed()      { return p.getInt(KEY_SHIFT_SPEED, 8); }
    public int     getShiftAngle()      { return p.getInt(KEY_SHIFT_ANGLE, 45); }
    // Appearance (v2 theme system)
    /** system | light | dark */
    public String  getThemeMode() {
        String v = p.getString("theme_mode", null);
        if (v != null) return v;
        String old = p.getString(KEY_THEME, "system");
        return "light".equals(old) ? "light" : ("dark".equals(old) || "amoled".equals(old)) ? "dark" : "system";
    }
    public boolean isAmoled()           { return p.contains("amoled") ? p.getBoolean("amoled", false) : "amoled".equals(p.getString(KEY_THEME, "")); }
    /** solid | dual | material-you */
    public String  getAccentStyle() {
        String v = p.getString("accent_style", "solid");
        return "dual-shift".equals(v) ? "dual" : v;
    }
    public String  getAccent()          { return p.getString("accent", "purple"); }
    public String  getAccent2()         { return p.getString("accent2", "red"); }
    public boolean isShiftAnim()        { return p.getBoolean("shift_anim", true); }
    public String  getStartTab()        { return p.getString("start_tab", "library"); }
    /** labeled | selected | unlabeled */
    public String  getNavLabels()       { return p.getString("nav_labels", "labeled"); }
    public int     getCoverRadius()     { return p.getInt("cover_radius", 12); }
    public boolean isTitleOverlay()     { return p.getBoolean("title_overlay", true); }
    public boolean isConfirmExit()      { return p.getBoolean("confirm_exit", false); }
    public boolean isShowPageNumber()   { return p.getBoolean("show_page_number", true); }
    public boolean isInvertTaps()       { return p.getBoolean("invert_taps", false); }
    public boolean isDoubleTapZoom()    { return p.getBoolean("double_tap_zoom", true); }
    public boolean isShowSourceBadge()  { return p.getBoolean("show_source_badge", true); }
    public boolean isShowTypeBadge()    { return p.getBoolean("show_type_badge", true); }
    public String  getLibSort()         { return p.getString("lib_sort", "recent"); }
    public boolean isUpdatesOnlyUnread(){ return p.getBoolean("updates_unread_only", false); }
    // Reader
    public String  getReadingMode()     { return p.getString(KEY_READING_MODE, "rtl"); }
    public boolean isGrayscale()        { return p.getBoolean(KEY_GRAYSCALE, false); }
    public boolean isInvert()           { return p.getBoolean(KEY_INVERT, false); }
    public boolean isCropBorders()      { return p.getBoolean(KEY_CROP_BORDERS, false); }
    /** "black" | "gray" | "white" (older versions stored a hex value). */
    public String  getBgColor() {
        String v = p.getString(KEY_BG_COLOR, "black");
        if ("#FFFFFF".equalsIgnoreCase(v)) return "white";
        if ("#1a1a1a".equalsIgnoreCase(v)) return "gray";
        if (v.startsWith("#")) return "black";
        return v;
    }
    public boolean isPreload()          { return p.getBoolean(KEY_PRELOAD, true); }
    public boolean isKeepScreen()       { return p.getBoolean(KEY_KEEP_SCREEN, true); }
    public boolean isFullscreen()       { return p.getBoolean(KEY_FULLSCREEN, true); }
    public boolean isPageAnim()         { return p.getBoolean(KEY_PAGE_ANIM, true); }
    public boolean isVolumeKeys()       { return p.getBoolean(KEY_VOLUME_KEYS, false); }
    public int     getWebtoonGaps()     { return p.getInt(KEY_WEBTOON_GAPS, 8); }
    // Library
    public String  getLibDisplay()      { return p.getString(KEY_LIB_DISPLAY, "grid"); }
    public int     getLibraryCols()     { return p.getInt(KEY_LIB_COLS, 2); }
    public boolean isLibCompact()       { return p.getBoolean(KEY_LIB_COMPACT, false); }
    public boolean isShowUnread()       { return p.getBoolean(KEY_SHOW_UNREAD, true); }
    public boolean isShowDownloaded()   { return p.getBoolean(KEY_SHOW_DOWNLOADED, true); }
    // Download
    public String  getDownloadLocation(){ return p.getString(KEY_DOWNLOAD_LOCATION, null); }
    public String  getDownloadQuality() { return p.getString(KEY_DOWNLOAD_QUALITY, "original"); }
    public boolean isAutoDeleteRead()   { return p.getBoolean(KEY_AUTO_DELETE_READ, false); }
    public boolean isWifiOnly()         { return p.getBoolean(KEY_WIFI_ONLY, false); }
    // Content
    public boolean isShow18Plus()       { return p.getBoolean(KEY_SHOW_18_PLUS, false); }
    public String  getDefaultSource()   { return p.getString(KEY_DEFAULT_SOURCE, "allanime"); }
    public String  getLocalUri()        { return p.getString(KEY_LOCAL_URI, null); }
    public java.util.Set<String> getDisabledSources() {
        return new java.util.HashSet<>(p.getStringSet(KEY_DISABLED_SOURCES, new java.util.HashSet<>()));
    }
    public void setSourceEnabled(String id, boolean enabled) {
        java.util.Set<String> off = getDisabledSources();
        if (enabled) off.remove(id); else off.add(id);
        p.edit().putStringSet(KEY_DISABLED_SOURCES, off).apply();
    }
    // Updates
    public boolean isAutoUpdate()       { return p.getBoolean(KEY_AUTO_UPDATE, false); }
    public int     getUpdateInterval()  { return p.getInt(KEY_UPDATE_INTERVAL, 12); }
    // Tracking
    public boolean isTrackHistory()     { return p.getBoolean(KEY_TRACK_HISTORY, true); }

    // Setters
    public void setTheme(String v)            { s(KEY_THEME, v); }
    public void setSubTheme(String v)         { s(KEY_SUB_THEME, v); }
    public void setPrimaryColor(String v)     { s(KEY_COLOR_PRIMARY, v); }
    public void setSecondaryColor(String v)   { s(KEY_COLOR_SECONDARY, v); }
    public void setShiftColor1(String v)      { s(KEY_SHIFT_COLOR1, v); }
    public void setShiftColor2(String v)      { s(KEY_SHIFT_COLOR2, v); }
    public void setShiftSpeed(int v)          { p.edit().putInt(KEY_SHIFT_SPEED, v).apply(); }
    public void setShiftAngle(int v)          { p.edit().putInt(KEY_SHIFT_ANGLE, v).apply(); }
    public void setReadingMode(String v)      { s(KEY_READING_MODE, v); }
    public void setKeepScreen(boolean v)      { b(KEY_KEEP_SCREEN, v); }
    public void setPageAnim(boolean v)        { b(KEY_PAGE_ANIM, v); }
    public void setVolumeKeys(boolean v)      { b(KEY_VOLUME_KEYS, v); }
    public void setShowUnread(boolean v)      { b(KEY_SHOW_UNREAD, v); }
    public void setShowDownloaded(boolean v)  { b(KEY_SHOW_DOWNLOADED, v); }
    public void setGrayscale(boolean v)       { b(KEY_GRAYSCALE, v); }
    public void setInvert(boolean v)          { b(KEY_INVERT, v); }
    public void setCropBorders(boolean v)     { b(KEY_CROP_BORDERS, v); }
    public void setBgColor(String v)          { s(KEY_BG_COLOR, v); }
    public void setFullscreen(boolean v)      { b(KEY_FULLSCREEN, v); }
    public void setLibDisplay(String v)       { s(KEY_LIB_DISPLAY, v); }
    public void setLibraryCols(int v)         { p.edit().putInt(KEY_LIB_COLS, v).apply(); }
    public void setLibCompact(boolean v)      { b(KEY_LIB_COMPACT, v); }
    public void setDownloadLocation(String v) { s(KEY_DOWNLOAD_LOCATION, v); }
    public void setDownloadQuality(String v)  { s(KEY_DOWNLOAD_QUALITY, v); }
    public void setAutoDeleteRead(boolean v)  { b(KEY_AUTO_DELETE_READ, v); }
    public void setWifiOnly(boolean v)        { b(KEY_WIFI_ONLY, v); }
    public void setShow18Plus(boolean v)      { b(KEY_SHOW_18_PLUS, v); }
    public void setDefaultSource(String v)    { s(KEY_DEFAULT_SOURCE, v); }
    public void setLocalUri(String v)         { s(KEY_LOCAL_URI, v); }
    public void setAutoUpdate(boolean v)      { b(KEY_AUTO_UPDATE, v); }
    public void setUpdateInterval(int v)      { p.edit().putInt(KEY_UPDATE_INTERVAL, v).apply(); }

    private void s(String k, String v) { p.edit().putString(k, v).apply(); }
    private void b(String k, boolean v){ p.edit().putBoolean(k, v).apply(); }

    // v2 setters
    public void setThemeMode(String v)      { s("theme_mode", v); }
    public void setAmoled(boolean v)        { b("amoled", v); }
    public void setAccentStyle(String v)    { s("accent_style", v); }
    public void setAccent(String v)         { s("accent", v); }
    public void setAccent2(String v)        { s("accent2", v); }
    public void setShiftAnim(boolean v)     { b("shift_anim", v); }
    public void setStartTab(String v)       { s("start_tab", v); }
    public void setNavLabels(String v)      { s("nav_labels", v); }
    public void setCoverRadius(int v)       { p.edit().putInt("cover_radius", v).apply(); }
    public void setTitleOverlay(boolean v)  { b("title_overlay", v); }
    public void setConfirmExit(boolean v)   { b("confirm_exit", v); }
    public void setShowPageNumber(boolean v){ b("show_page_number", v); }
    public void setInvertTaps(boolean v)    { b("invert_taps", v); }
    public void setDoubleTapZoom(boolean v) { b("double_tap_zoom", v); }
    public void setShowSourceBadge(boolean v){ b("show_source_badge", v); }
    public void setShowTypeBadge(boolean v) { b("show_type_badge", v); }
    public void setLibSort(String v)        { s("lib_sort", v); }
    public void setUpdatesOnlyUnread(boolean v){ b("updates_unread_only", v); }
}
CF_EOF_9
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/search"
cat > "app/src/main/java/com/fountainpdl/comifountain/search/LibraryUpdater.java" << 'CF_EOF_10'
package com.fountainpdl.comifountain.search;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Manga;
import java.util.List;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;

/** Refreshes the chapter lists of every library title from all of its sources (3 titles at a time). */
public class LibraryUpdater {

    /** finished=false while running (done/total are progress); finished=true once, with the number of new chapters. */
    public interface Progress { void onProgress(int done, int total, boolean finished, int chaptersAdded); }
    public interface Done { void onDone(int titles, int chaptersAdded); }

    private static final AtomicInteger RUNNING = new AtomicInteger();
    private final Context ctx;
    private final MangaRepository repo;
    private final TitleSourceSync sync;

    public LibraryUpdater(Context ctx, MangaRepository repo) {
        this.ctx = ctx.getApplicationContext();
        this.repo = repo;
        this.sync = new TitleSourceSync(this.ctx, repo);
    }

    public void run(Done done) {
        runWithProgress((d, t, fin, added) -> { if (fin && done != null) done.onDone(t, added); });
    }

    public void runWithProgress(Progress cb) {
        final Handler main = new Handler(Looper.getMainLooper());
        if (RUNNING.getAndIncrement() > 0) {          // an update is already running: don't start a second one
            RUNNING.decrementAndGet();
            if (cb != null) main.post(() -> cb.onProgress(0, 0, true, 0));
            return;
        }
        new Thread(() -> {
            try {
                List<Manga> lib = repo.getLibraryBlocking();
                final int total = lib.size();
                AtomicInteger done = new AtomicInteger(), added = new AtomicInteger();
                ExecutorService pool = Executors.newFixedThreadPool(3);
                for (Manga m : lib) pool.execute(() -> {
                    try {
                        int before = repo.getChaptersBlocking(m.id).size();
                        sync.refreshChapters(m.id);
                        added.addAndGet(Math.max(0, repo.getChaptersBlocking(m.id).size() - before));
                    } catch (Exception ignored) { }
                    int d = done.incrementAndGet();
                    if (cb != null) main.post(() -> cb.onProgress(d, total, false, 0));
                });
                pool.shutdown();
                try { pool.awaitTermination(30, TimeUnit.MINUTES); } catch (InterruptedException ignored) { }
                ctx.getSharedPreferences("cf_meta", Context.MODE_PRIVATE).edit()
                    .putLong("library_updated_at", System.currentTimeMillis()).apply();
                final int a = added.get();
                if (cb != null) main.post(() -> cb.onProgress(total, total, true, a));
            } finally {
                RUNNING.decrementAndGet();
            }
        }, "library-update").start();
    }
}
CF_EOF_10
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/common"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/common/EmptyStateView.java" << 'CF_EOF_11'
package com.fountainpdl.comifountain.ui.common;

import android.content.Context;
import android.util.AttributeSet;
import android.view.Gravity;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import com.fountainpdl.comifountain.R;
import com.google.android.material.color.MaterialColors;

/**
 * Centered brand illustration + message. The two brand images alternate between screens:
 * android:tag="logo" uses the full logo, anything else the square icon. android:text is the message.
 */
public class EmptyStateView extends LinearLayout {
    private final TextView text;

    public EmptyStateView(Context c, AttributeSet a) {
        super(c, a);
        setOrientation(VERTICAL);
        setGravity(Gravity.CENTER);
        int pad = Math.round(32 * c.getResources().getDisplayMetrics().density);
        setPadding(pad, pad, pad, pad);
        ImageView img = new ImageView(c);
        boolean logo = "logo".equals(getTag());
        img.setImageResource(logo ? R.drawable.cf_logo : R.drawable.cf_icon);
        img.setAlpha(0.85f);
        if (!logo) { img.setClipToOutline(true); img.setOutlineProvider(new android.view.ViewOutlineProvider() {
            @Override public void getOutline(android.view.View v, android.graphics.Outline o) {
                o.setRoundRect(0, 0, v.getWidth(), v.getHeight(), v.getWidth() * 0.22f); } }); }
        int sz = Math.round(96 * c.getResources().getDisplayMetrics().density);
        addView(img, new LayoutParams(sz, sz));
        text = new TextView(c);
        text.setGravity(Gravity.CENTER);
        text.setTextSize(15);
        text.setTextColor(MaterialColors.getColor(c, com.google.android.material.R.attr.colorOnSurfaceVariant, 0));
        text.setPadding(0, Math.round(16 * c.getResources().getDisplayMetrics().density), 0, 0);
        addView(text, new LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT));
        if (a != null) {
            android.content.res.TypedArray t = c.obtainStyledAttributes(a, new int[]{android.R.attr.text});
            CharSequence s = t.getText(0);
            if (s != null) text.setText(s);
            t.recycle();
        }
    }

    public void setText(CharSequence s) { text.setText(s); }
}
CF_EOF_11
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/common"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/common/ThemeHelper.java" << 'CF_EOF_12'
package com.fountainpdl.comifountain.ui.common;

import android.animation.ArgbEvaluator;
import android.animation.ValueAnimator;
import android.app.Activity;
import android.content.Context;
import android.graphics.drawable.GradientDrawable;
import android.view.View;
import androidx.appcompat.app.AppCompatDelegate;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.google.android.material.color.DynamicColors;
import com.google.android.material.color.MaterialColors;

/**
 * Theme engine. Nothing here knows a colour value: palettes live in res/values (and values-night),
 * and everything the UI draws uses theme attributes, so light / dark / AMOLED / Material You / accents all flow through.
 */
public final class ThemeHelper {
    private ThemeHelper() {}

    public static final String[] ACCENTS = {"purple", "red", "blue", "teal", "green", "orange", "pink", "amber"};

    /** Light / dark / follow system. Call once at app start and again whenever the choice changes. */
    public static void applyNightMode(Context c) {
        String m = AppPreferences.getInstance(c).getThemeMode();
        AppCompatDelegate.setDefaultNightMode("light".equals(m) ? AppCompatDelegate.MODE_NIGHT_NO
            : "dark".equals(m) ? AppCompatDelegate.MODE_NIGHT_YES : AppCompatDelegate.MODE_NIGHT_FOLLOW_SYSTEM);
    }

    /** Call in Activity.onCreate BEFORE super.onCreate / setContentView. */
    public static void apply(Activity a) {
        AppPreferences p = AppPreferences.getInstance(a);
        String style = p.getAccentStyle();
        if ("material-you".equals(style) && DynamicColors.isDynamicColorAvailable()) {
            DynamicColors.applyToActivityIfAvailable(a);
        } else {
            a.getTheme().applyStyle(styleId(a, "ThemeOverlay_CF_Primary_", p.getAccent()), true);
            String second = "dual".equals(style) ? p.getAccent2() : p.getAccent();
            a.getTheme().applyStyle(styleId(a, "ThemeOverlay_CF_Secondary_", second), true);
        }
        if (p.isAmoled()) a.getTheme().applyStyle(R.style.ThemeOverlay_CF_Amoled, true); // only has an effect in dark mode
    }

    private static int styleId(Context c, String prefix, String name) {
        String n = name == null || name.isEmpty() ? "purple" : name;
        n = Character.toUpperCase(n.charAt(0)) + n.substring(1);
        int id = c.getResources().getIdentifier(prefix + n, "style", c.getPackageName());
        return id != 0 ? id : R.style.ThemeOverlay_CF_Primary_Purple;
    }

    public static boolean isMaterialYouAvailable() { return DynamicColors.isDynamicColorAvailable(); }

    public static int attr(Context c, int attr) { return MaterialColors.getColor(c, attr, 0); }

    /**
     * Two-colour accent background (primary -> secondary). With "shift animation" on, the colours slowly trade places.
     * Returns the animator so the caller can cancel it when the view goes away (null when not animated).
     */
    public static ValueAnimator dualShift(View target) {
        Context c = target.getContext();
        int a = attr(c, com.google.android.material.R.attr.colorPrimary);
        int b = attr(c, com.google.android.material.R.attr.colorSecondary);
        GradientDrawable g = new GradientDrawable(GradientDrawable.Orientation.TL_BR, new int[]{a, b});
        g.setCornerRadius(SettingsDp.dp(c, 20));
        target.setBackground(g);
        if (!AppPreferences.getInstance(c).isShiftAnim()) return null;
        ValueAnimator va = ValueAnimator.ofFloat(0f, 1f);
        va.setDuration(6000);
        va.setRepeatMode(ValueAnimator.REVERSE);
        va.setRepeatCount(ValueAnimator.INFINITE);
        ArgbEvaluator ev = new ArgbEvaluator();
        va.addUpdateListener(an -> {
            float f = (float) an.getAnimatedValue();
            g.setColors(new int[]{(Integer) ev.evaluate(f, a, b), (Integer) ev.evaluate(f, b, a)});
        });
        va.start();
        return va;
    }

    static final class SettingsDp {
        static int dp(Context c, int v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }
    }
}
CF_EOF_12
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/detail"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/detail/ChapterListAdapter.java" << 'CF_EOF_13'
package com.fountainpdl.comifountain.ui.detail;

import android.view.*;
import androidx.annotation.NonNull;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.TextView;
import androidx.recyclerview.widget.DiffUtil;
import androidx.recyclerview.widget.ListAdapter;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Chapter;
import java.text.SimpleDateFormat;
import java.util.*;

public class ChapterListAdapter extends ListAdapter<Chapter, ChapterListAdapter.VH> {
    public interface Listener { void onRead(Chapter c); void onDownload(Chapter c); default void onPickSource(Chapter c) {} }

    private java.util.Map<String, Integer> sourceCounts = new java.util.HashMap<>();
    public void setSourceCounts(java.util.Map<String, Integer> m) {
        if (m == null) m = new java.util.HashMap<>();
        if (m.equals(sourceCounts)) return;
        sourceCounts = m;
        if (getItemCount() > 0) notifyItemRangeChanged(0, getItemCount(), "src");
    }

    private java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> dl = new java.util.HashMap<>();
    public void setDownloads(java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> next) {
        java.util.Set<String> changed = new java.util.HashSet<>();
        for (String k : next.keySet()) {
            com.fountainpdl.comifountain.download.DownloadManager.Item a = dl.get(k), b = next.get(k);
            if (a == null || a.status != b.status || a.done != b.done || a.total != b.total) changed.add(k);
        }
        for (String k : dl.keySet()) if (!next.containsKey(k)) changed.add(k);
        dl = next;
        for (int i = 0; i < getItemCount(); i++) if (changed.contains(getItem(i).id)) notifyItemChanged(i, "dl");
    }

    private final Listener listener;
    private static final SimpleDateFormat FMT = new SimpleDateFormat("MMM dd, yyyy", Locale.US);

    public ChapterListAdapter(Listener l) { super(DIFF); this.listener = l; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_chapter, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos, @NonNull java.util.List<Object> payloads) {
        if (!payloads.isEmpty()) {
            bindDownload(h, getItem(pos));
            if (payloads.contains("src")) bindSources(h, getItem(pos));
            return;
        }
        super.onBindViewHolder(h, pos, payloads);
    }

    private void bindDownload(VH h, Chapter c) {
        com.fountainpdl.comifountain.download.DownloadManager.Item it = dl.get(c.id);
        h.dlRing.setVisibility(View.GONE);
        h.dlIcon.setAlpha(0.75f);
        h.dlIcon.setScaleX(1f); h.dlIcon.setScaleY(1f);
        h.dlIcon.setImageTintList(android.content.res.ColorStateList.valueOf(h.title.getCurrentTextColor()));
        if (it != null && (it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.QUEUED || it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.DOWNLOADING)) {
            h.dlRing.setVisibility(View.VISIBLE);
            if (it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.QUEUED || it.total <= 0) h.dlRing.setIndeterminate(true);
            else { h.dlRing.setIndeterminate(false); h.dlRing.setProgressCompat(it.done * 100 / it.total, true); }
            h.dlIcon.setImageResource(R.drawable.ic_close); h.dlIcon.setScaleX(0.6f); h.dlIcon.setScaleY(0.6f);
        } else if (it != null && it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.ERROR) {
            h.dlIcon.setImageResource(R.drawable.ic_download_error); h.dlIcon.setImageTintList(null); h.dlIcon.setAlpha(1f);
        } else if (c.isDownloaded()) {
            h.dlIcon.setImageResource(R.drawable.ic_download_done); h.dlIcon.setImageTintList(null); h.dlIcon.setAlpha(1f);
        } else {
            h.dlIcon.setImageResource(R.drawable.ic_download);
        }
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Chapter c = getItem(pos);
        bindDownload(h, c);
        h.title.setText(c.displayName());
        h.title.setAlpha(c.isRead ? 0.4f : 1.0f);
        h.date.setText(c.date > 0 ? FMT.format(new Date(c.date)) : "");
        h.bookmark.setVisibility(c.bookmarked ? View.VISIBLE : View.GONE);
        h.downloaded.setVisibility(View.GONE);
        bindSources(h, c);
        h.sources.setOnClickListener(v -> listener.onPickSource(c));
        h.itemView.setOnClickListener(v -> listener.onRead(c));
        h.itemView.setOnLongClickListener(v -> { listener.onPickSource(c); return true; });
        h.downloadBtn.setOnClickListener(v -> listener.onDownload(c));
    }

    private void bindSources(VH h, Chapter c) {
        Integer n = sourceCounts.get(c.id);
        h.sources.setVisibility(View.VISIBLE);
        h.sources.setText((n == null ? 1 : n) + ((n == null || n == 1) ? " source ▾" : " sources ▾"));
    }

    static class VH extends RecyclerView.ViewHolder {
        TextView title, date, sources; View downloadBtn; ImageView dlIcon; com.google.android.material.progressindicator.CircularProgressIndicator dlRing; View bookmark, downloaded;
        VH(View v) { super(v);
            title       = v.findViewById(R.id.chapter_title);
            date        = v.findViewById(R.id.chapter_date);
            sources     = v.findViewById(R.id.chapter_sources);
            downloadBtn = v.findViewById(R.id.chapter_download_btn);
            dlIcon      = v.findViewById(R.id.chapter_dl_icon);
            dlRing      = v.findViewById(R.id.chapter_dl_ring);
            bookmark    = v.findViewById(R.id.chapter_bookmark_icon);
            downloaded  = v.findViewById(R.id.chapter_download_icon); }
    }

    private static final DiffUtil.ItemCallback<Chapter> DIFF = new DiffUtil.ItemCallback<Chapter>() {
        @Override public boolean areItemsTheSame(@NonNull Chapter a, @NonNull Chapter b) { return a.id.equals(b.id); }
        @Override public boolean areContentsTheSame(@NonNull Chapter a, @NonNull Chapter b) {
            return a.isRead == b.isRead && a.bookmarked == b.bookmarked && a.isDownloaded() == b.isDownloaded()
                && a.number == b.number && a.date == b.date && a.lastPageRead == b.lastPageRead
                && java.util.Objects.equals(a.title, b.title); }
    };
}
CF_EOF_13
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/detail"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/detail/MangaDetailFragment.java" << 'CF_EOF_14'
package com.fountainpdl.comifountain.ui.detail;

import android.os.Bundle;
import android.text.Html;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.databinding.FragmentMangaDetailBinding;
import com.fountainpdl.comifountain.network.GlideManager;
import com.fountainpdl.comifountain.sources.*;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import com.fountainpdl.comifountain.ui.reader.NovelReaderFragment;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import java.util.*;

public class MangaDetailFragment extends Fragment {

    private static final String ARG = "manga_id";
    private FragmentMangaDetailBinding binding;
    private MangaDetailViewModel vm;
    private ChapterListAdapter adapter;
    private String mangaId;
    private List<MangaSource> currentSources = new ArrayList<>();
    private List<Chapter> currentChapters = new ArrayList<>();
    private String contentType = ContentType.MANGA;

    public static MangaDetailFragment newInstance(String id) {
        MangaDetailFragment f = new MangaDetailFragment();
        Bundle b = new Bundle(); b.putString(ARG, id); f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        mangaId = getArguments() != null ? getArguments().getString(ARG) : "";
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentMangaDetailBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(this).get(MangaDetailViewModel.class);
        vm.init(mangaId);

        binding.detailBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.libraryBtn.setOnClickListener(v -> vm.toggleLibrary());
        binding.sourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.moreSourcesBtn.setOnClickListener(v -> {
            ToastManager.show(requireContext(), "Searching other sources…");
            vm.findMoreSources();
        });
        binding.continueBtn.setOnClickListener(v -> continueReading());
        binding.detailDescription.setOnClickListener(v ->
            binding.detailDescription.setMaxLines(binding.detailDescription.getMaxLines() == 4 ? Integer.MAX_VALUE : 4));

        adapter = new ChapterListAdapter(new ChapterListAdapter.Listener() {
            @Override public void onRead(Chapter c)       { openReader(c, vm.sourceFilter.getValue()); }
            @Override public void onDownload(Chapter c)   { download(c); }
            @Override public void onPickSource(Chapter c) { pickSourceForChapter(c); }
        });
        binding.chapterRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.chapterRecycler.setAdapter(adapter);
        binding.downloadMenuBtn.setOnClickListener(v -> showDownloadMenu());
        com.fountainpdl.comifountain.download.DownloadManager.getInstance(requireContext()).items()
            .observe(getViewLifecycleOwner(), list -> {
                java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> m = new java.util.HashMap<>();
                for (com.fountainpdl.comifountain.download.DownloadManager.Item i : list) if (i.status != com.fountainpdl.comifountain.download.DownloadManager.Status.DONE) m.put(i.chapterId, i);
                adapter.setDownloads(m);
            });

        vm.manga.observe(getViewLifecycleOwner(), m -> {
            if (m == null) return;
            contentType = ContentType.normalize(m.contentType);
            binding.detailTitle.setText(m.title);
            binding.detailAuthor.setText(m.author != null && !m.author.isEmpty() ? m.author : "Unknown");
            binding.detailStatus.setText(m.status != null ? capitalize(m.status) : "");
            if (m.description != null && !m.description.isEmpty())
                binding.detailDescription.setText(Html.fromHtml(m.description, Html.FROM_HTML_MODE_COMPACT));
            GlideManager.loadCover(requireContext(), m.cover, binding.detailCover);
            binding.libraryBtn.setText(m.inLibrary ? "✓ In Library" : "Add to Library");
        });

        vm.chapters.observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            currentChapters = list;
            adapter.submitList(new ArrayList<>(list));
            binding.chapterCount.setText(list.size() + " chapters");
            boolean busy = Boolean.TRUE.equals(vm.refreshing.getValue());
            binding.emptyChapters.setVisibility(list.isEmpty() && !busy ? View.VISIBLE : View.GONE);
            updateContinueLabel();
        });

        vm.sources.observe(getViewLifecycleOwner(), list -> {
            currentSources = list == null ? new ArrayList<>() : list;
            updateSourceButton();
        });
        vm.sourceFilter.observe(getViewLifecycleOwner(), f -> updateSourceButton());
        vm.chapterSourceCounts.observe(getViewLifecycleOwner(), m -> { if (m != null) adapter.setSourceCounts(m); });

        vm.refreshing.observe(getViewLifecycleOwner(), b ->
            binding.detailProgress.setVisibility(Boolean.TRUE.equals(b) ? View.VISIBLE : View.GONE));
        vm.message.observe(getViewLifecycleOwner(), msg -> {
            if (msg != null && !msg.isEmpty()) ToastManager.showLong(requireContext(), msg);
        });
    }

    private void updateSourceButton() {
        String f = vm.sourceFilter.getValue();
        String label = "Auto (" + currentSources.size() + " sources)";
        if (f != null) for (MangaSource s : currentSources)
            if (s.sourceId.equals(f)) { label = s.sourceTitle != null ? sourceName(s) : f; break; }
        binding.sourceBtn.setText("Source: " + label);
    }

    private String sourceName(MangaSource s) {
        Source src = SourceManager.getInstance(requireContext()).getById(s.sourceId);
        return src != null ? src.getName() : s.sourceId;
    }

    /** Every enabled source of this content type, found ones first. */
    private List<Source> allSourcesOfType() {
        SourceManager mgr = SourceManager.getInstance(requireContext());
        List<Source> out = new ArrayList<>();
        java.util.Set<String> seen = new java.util.HashSet<>();
        for (MangaSource ms : currentSources) { Source s = mgr.getById(ms.sourceId); if (s != null && seen.add(s.getId())) out.add(s); }
        for (Source s : mgr.getSearchable())
            if (contentType.equals(ContentType.normalize(s.getContentType())) && seen.add(s.getId())) out.add(s);
        return out;
    }

    private MangaSource foundFor(String sourceId) {
        for (MangaSource ms : currentSources) if (ms.sourceId.equals(sourceId)) return ms;
        return null;
    }

    private void searchSourceNow(Source s, Runnable afterFound) {
        ToastManager.show(requireContext(), "Searching " + s.getName() + "…");
        vm.findInSource(s.getId(), ok -> {
            if (!isAdded()) return;
            ToastManager.show(requireContext(), ok ? "Found on " + s.getName() : "Not found on " + s.getName());
            if (ok && afterFound != null) afterFound.run();
        });
    }

    private void showSourcePicker() {
        final List<Source> all = allSourcesOfType();
        List<String> labels = new ArrayList<>();
        labels.add("Auto — best available, falls back automatically");
        for (Source s : all) {
            MangaSource ms = foundFor(s.getId());
            String lang = s.getLang() != null && !s.getLang().isEmpty() ? "  [" + s.getLang().toUpperCase() + "]" : "";
            labels.add(s.getName() + lang + (ms != null ? " · " + ms.chapterCount + " ch" + (ms.failed ? " · unavailable" : "")
                                                         : " · not found yet — tap to search"));
        }
        new AlertDialog.Builder(requireContext())
            .setTitle("Choose source (" + all.size() + ")")
            .setItems(labels.toArray(new String[0]), (d, which) -> {
                if (which == 0) { vm.chooseSource(null); return; }
                Source s = all.get(which - 1);
                if (foundFor(s.getId()) != null) vm.chooseSource(s.getId());
                else searchSourceNow(s, () -> vm.chooseSource(s.getId()));
            })
            .show();
    }

    /** Every source is listed; ones lacking this chapter are greyed out and ones not found yet can be searched. */
    private void pickSourceForChapter(Chapter c) {
        vm.sourcesOfChapter(c.id, have -> {
            if (!isAdded()) return;
            java.util.Set<String> ids = new java.util.HashSet<>();
            if (have != null) for (ChapterSource cs : have) ids.add(cs.sourceId);
            final List<Source> all = allSourcesOfType();
            if (all.isEmpty()) { ToastManager.show(requireContext(), "No sources available"); return; }
            // chapter-carrying sources first, then the rest
            java.util.Collections.sort(all, (x, y) -> Integer.compare(ids.contains(x.getId()) ? 0 : foundFor(x.getId()) != null ? 1 : 2,
                                                                      ids.contains(y.getId()) ? 0 : foundFor(y.getId()) != null ? 1 : 2));
            android.widget.ArrayAdapter<Source> ad = new android.widget.ArrayAdapter<Source>(
                    requireContext(), android.R.layout.simple_list_item_1, all) {
                @NonNull @Override public View getView(int pos, View cv, @NonNull ViewGroup parent) {
                    android.widget.TextView tv = (android.widget.TextView) super.getView(pos, cv, parent);
                    Source s = getItem(pos);
                    boolean ok = ids.contains(s.getId());
                    String lang = s.getLang() != null && !s.getLang().isEmpty() ? "  [" + s.getLang().toUpperCase() + "]" : "";
                    tv.setText(s.getName() + lang + (ok ? "" : foundFor(s.getId()) != null ? "  — not available for this chapter"
                                                                                           : "  — not found yet (tap to search)"));
                    tv.setAlpha(ok ? 1f : 0.5f);
                    return tv;
                }
            };
            new AlertDialog.Builder(requireContext())
                .setTitle(c.displayName() + " — read from (" + all.size() + ")")
                .setAdapter(ad, (d, which) -> {
                    Source s = all.get(which);
                    if (ids.contains(s.getId())) openReader(c, s.getId());
                    else if (foundFor(s.getId()) == null) searchSourceNow(s, null);
                    else ToastManager.show(requireContext(), s.getName() + " doesn't have this chapter");
                })
                .show();
        });
    }

    private void download(Chapter c) {
        if (ContentType.NOVEL.equals(contentType)) { ToastManager.show(requireContext(), "Novel downloads aren't supported yet"); return; }
        com.fountainpdl.comifountain.download.DownloadManager dm = com.fountainpdl.comifountain.download.DownloadManager.getInstance(requireContext());
        if (c.isDownloaded()) {
            new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
                .setTitle("Delete download?").setMessage(c.displayName())
                .setPositiveButton("Delete", (d, w) -> dm.deleteDownload(c))
                .setNegativeButton("Cancel", null).show();
            return;
        }
        if (dm.isDownloading(c.id)) { dm.cancel(c.id); return; }
        final String forced = vm.sourceFilter.getValue();
        final android.content.Context app = requireContext().getApplicationContext();
        new Thread(() -> dm.enqueue(mangaId, java.util.Collections.singletonList(c), forced)).start();
    }

    private static final int DL_UNSEEN = -2, DL_ALL = -1, DL_BOOKMARKED = -3;

    /** limit > 0: next N unread chapters (oldest first); DL_UNSEEN / DL_ALL / DL_BOOKMARKED select by state. */
    private void downloadBatch(int limit) {
        if (ContentType.NOVEL.equals(contentType)) { ToastManager.show(requireContext(), "Novel downloads aren't supported yet"); return; }
        java.util.List<Chapter> list = new java.util.ArrayList<>(adapter.getCurrentList());
        java.util.Collections.reverse(list); // oldest first
        java.util.List<Chapter> pick = new java.util.ArrayList<>();
        for (Chapter c : list) {
            if (c.isDownloaded()) continue;
            if (limit == DL_BOOKMARKED && !c.bookmarked) continue;
            if (limit != DL_ALL && limit != DL_BOOKMARKED && c.isRead) continue;
            pick.add(c);
        }
        if (limit > 0 && pick.size() > limit) pick = new java.util.ArrayList<>(pick.subList(0, limit));
        final java.util.List<Chapter> fin = pick;
        final String forced = vm.sourceFilter.getValue();
        final android.content.Context app = requireContext().getApplicationContext();
        new Thread(() -> {
            int n = com.fountainpdl.comifountain.download.DownloadManager.getInstance(app).enqueue(mangaId, fin, forced);
            new android.os.Handler(android.os.Looper.getMainLooper()).post(() ->
                ToastManager.show(app, n == 0 ? "Nothing to download" : "Queued " + n + " chapter" + (n == 1 ? "" : "s")));
        }).start();
    }

    private void showDownloadMenu() {
        String[] o = {"Next chapter", "Next 5 chapters", "Next 10 chapters", "Next 25 chapters", "Unread", "Bookmarked", "All chapters", "Open Downloads"};
        int[] v = {1, 5, 10, 25, DL_UNSEEN, DL_BOOKMARKED, DL_ALL, 0};
        new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
            .setTitle("Download").setItems(o, (d, w) -> {
                if (v[w] != 0) downloadBatch(v[w]);
                else ((com.fountainpdl.comifountain.MainActivity) requireActivity()).pushFragment(
                    new com.fountainpdl.comifountain.ui.downloads.DownloadsFragment(), "downloads");
            }).show();
    }

    private void continueReading() {
        Chapter target = null;
        // list is newest-first; the first unread from the oldest end is the "continue" chapter
        for (int i = currentChapters.size() - 1; i >= 0; i--) {
            if (!currentChapters.get(i).isRead) { target = currentChapters.get(i); break; }
        }
        if (target == null && !currentChapters.isEmpty()) target = currentChapters.get(0);
        if (target != null) openReader(target, vm.sourceFilter.getValue());
    }

    private void updateContinueLabel() {
        boolean any = false, all = !currentChapters.isEmpty();
        for (Chapter c : currentChapters) { if (c.isRead) any = true; else all = false; }
        binding.continueBtn.setVisibility(currentChapters.isEmpty() ? View.GONE : View.VISIBLE);
        binding.continueBtn.setText(all ? "Read again" : any ? "Continue reading" : "Start reading");
    }

    private void openReader(Chapter chapter, @Nullable String forcedSource) {
        if (!(getActivity() instanceof MainActivity)) return;
        Fragment f = ContentType.NOVEL.equals(contentType)
            ? NovelReaderFragment.newInstance(mangaId, chapter.id, forcedSource)
            : ReaderFragment.newInstance(mangaId, chapter.id, forcedSource);
        ((MainActivity) getActivity()).pushFragment(f, "reader_" + chapter.id);
    }

    private String capitalize(String s) {
        return s == null || s.isEmpty() ? s : Character.toUpperCase(s.charAt(0)) + s.substring(1);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_14
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/history"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/history/HistoryFragment.java" << 'CF_EOF_15'
package com.fountainpdl.comifountain.ui.history;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.HistoryItem;
import com.fountainpdl.comifountain.databinding.FragmentHistoryBinding;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import com.fountainpdl.comifountain.ui.updates.RecentsAdapter;
import java.text.SimpleDateFormat;
import java.util.*;

/** One row per title: the chapter you read last, grouped by day. Tap resumes; the X removes it from history. */
public class HistoryFragment extends Fragment {

    private FragmentHistoryBinding binding;
    private static final SimpleDateFormat DAY = new SimpleDateFormat("dd MMM yyyy", Locale.getDefault());
    private static final SimpleDateFormat TIME = new SimpleDateFormat("HH:mm", Locale.getDefault());

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentHistoryBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();

        binding.clearHistoryBtn.setOnClickListener(v ->
            new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
                .setTitle("Clear history?").setMessage("This removes your reading history (read marks are kept).")
                .setPositiveButton("Clear", (d, w) -> repo.clearHistory())
                .setNegativeButton("Cancel", null).show());

        RecentsAdapter adapter = new RecentsAdapter(new RecentsAdapter.Listener() {
            @Override public void onOpen(RecentsAdapter.Row r) {
                if (getActivity() instanceof MainActivity)
                    ((MainActivity) getActivity()).pushFragment(ReaderFragment.newInstance(r.mangaId, r.chapterId), "reader");
            }
            @Override public void onAction(RecentsAdapter.Row r) { if (r.tag instanceof Integer) repo.deleteHistory((Integer) r.tag); }
        });
        binding.historyRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.historyRecycler.setAdapter(adapter);

        repo.getHistoryItems().observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            List<RecentsAdapter.Row> rows = new ArrayList<>();
            String last = null;
            for (HistoryItem h : list) {
                String day = DAY.format(new Date(h.entry.readAt));
                if (!day.equals(last)) { RecentsAdapter.Row hd = new RecentsAdapter.Row(); hd.header = day; rows.add(hd); last = day; }
                RecentsAdapter.Row r = new RecentsAdapter.Row();
                r.mangaId = h.entry.mangaId; r.chapterId = h.entry.chapterId; r.cover = h.mangaCover;
                r.title = h.mangaTitle; r.chapter = h.chapterName(); r.sub = TIME.format(new Date(h.entry.readAt));
                r.unread = false; r.tag = h.entry.id; r.actionIcon = R.drawable.ic_close;
                rows.add(r);
            }
            adapter.submit(rows);
            binding.historyEmpty.setVisibility(rows.isEmpty() ? View.VISIBLE : View.GONE);
            binding.clearHistoryBtn.setVisibility(rows.isEmpty() ? View.GONE : View.VISIBLE);
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_15
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/library"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/library/MangaGridAdapter.java" << 'CF_EOF_16'
package com.fountainpdl.comifountain.ui.library;

import android.view.*;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.*;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.*;

public class MangaGridAdapter extends RecyclerView.Adapter<MangaGridAdapter.VH> {

    public interface Listener {
        void onClick(Manga m);
        void onLongClick(Manga m);
    }

    private static final int VIEW_GRID    = 0;
    private static final int VIEW_LIST    = 1;
    private static final int VIEW_COMPACT = 2;

    private final Listener listener;
    private List<Manga> fullList    = new ArrayList<>();
    private List<Manga> displayList = new ArrayList<>();
    private int viewType = VIEW_GRID;

    public MangaGridAdapter(Listener listener) { this.listener = listener; }

    public void setFullList(List<Manga> list) {
        fullList    = list != null ? new ArrayList<>(list) : new ArrayList<>();
        sortList(fullList);
        displayList = new ArrayList<>(fullList);
        notifyDataSetChanged();
    }

    private static void sortList(List<Manga> l) {
        String mode = com.fountainpdl.comifountain.preference.AppPreferences
            .getInstance(com.fountainpdl.comifountain.ComiFountainApp.getInstance()).getLibSort();
        if ("title".equals(mode)) java.util.Collections.sort(l, (a, b) -> String.valueOf(a.title).compareToIgnoreCase(String.valueOf(b.title)));
        else if ("unread".equals(mode)) java.util.Collections.sort(l, (a, b) -> Integer.compare(b.unreadCount, a.unreadCount));
        else if ("added".equals(mode)) java.util.Collections.sort(l, (a, b) -> Long.compare(b.addedDate, a.addedDate));
        // "recent": the query already orders by last read
    }

    public void submitList(List<Manga> list) { setFullList(list); }

    public void filter(String query) {
        if (query == null || query.isEmpty()) {
            displayList = new ArrayList<>(fullList);
        } else {
            String q = query.toLowerCase();
            displayList = new ArrayList<>();
            for (Manga m : fullList)
                if (m.title != null && m.title.toLowerCase().contains(q)) displayList.add(m);
        }
        notifyDataSetChanged();
    }

    public void setDisplayMode(boolean grid, boolean compact) {
        viewType = compact ? VIEW_COMPACT : grid ? VIEW_GRID : VIEW_LIST;
        notifyDataSetChanged();
    }

    @Override public int getItemViewType(int pos) { return viewType; }
    @Override public int getItemCount()           { return displayList.size(); }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int type) {
        int layout = type == VIEW_LIST    ? R.layout.item_manga_list
                   : type == VIEW_COMPACT ? R.layout.item_manga_compact
                   :                        R.layout.item_manga_card;
        return new VH(LayoutInflater.from(p.getContext()).inflate(layout, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Manga m = displayList.get(pos);
        if (h.title      != null) h.title.setText(m.title);
        if (h.sourceName != null) h.sourceName.setText(m.sourceName);
        if (h.status     != null) h.status.setText(m.status != null ? m.status : "");
        if (h.badge      != null) {
            boolean showBadge = m.unreadCount > 0 && com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.itemView.getContext()).isShowUnread();
            h.badge.setVisibility(showBadge ? View.VISIBLE : View.GONE);
            if (showBadge) h.badge.setText(String.valueOf(m.unreadCount));
        }
        if (h.itemView instanceof com.google.android.material.card.MaterialCardView) {
            com.fountainpdl.comifountain.preference.AppPreferences ap = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.itemView.getContext());
            ((com.google.android.material.card.MaterialCardView) h.itemView).setRadius(ap.getCoverRadius() * h.itemView.getResources().getDisplayMetrics().density);
            View bar = h.itemView.findViewById(R.id.manga_title_bar);
            if (bar != null) bar.setVisibility(ap.isTitleOverlay() ? View.VISIBLE : View.GONE);
        }
        if (h.cover != null)
            GlideManager.loadCover(h.cover.getContext(), m.cover, h.cover);

        h.itemView.setOnClickListener(v -> listener.onClick(m));
        h.itemView.setOnLongClickListener(v -> { listener.onLongClick(m); return true; });
    }

    static class VH extends RecyclerView.ViewHolder {
        ImageView cover; TextView title, badge, sourceName, status;
        VH(View v) {
            super(v);
            cover      = v.findViewById(R.id.manga_cover);
            title      = v.findViewById(R.id.manga_title);
            badge      = v.findViewById(R.id.manga_unread_badge);
            sourceName = v.findViewById(R.id.manga_source);
            status     = v.findViewById(R.id.manga_status);
        }
    }
}
CF_EOF_16
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ChapterListSheet.java" << 'CF_EOF_17'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.recyclerview.widget.*;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import java.util.List;

public class ChapterListSheet extends BottomSheetDialogFragment {
    public interface Sel { void onSelect(Chapter c, int i); }
    private List<Chapter> chapters; private int cur; private Sel sel;
    public static ChapterListSheet newInstance() { return new ChapterListSheet(); }
    public void setData(List<Chapter> ch, int cur, Sel s) { chapters=ch; this.cur=cur; sel=s; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        LinearLayout root = new LinearLayout(requireContext());
        root.setOrientation(LinearLayout.VERTICAL); root.setPadding(0,8,0,0);
        TextView title = new TextView(requireContext());
        title.setText("Chapters (" + (chapters!=null?chapters.size():0) + ")");
        title.setTextSize(18); title.setTypeface(title.getTypeface(), android.graphics.Typeface.BOLD);
        title.setPadding(20,12,20,12); root.addView(title);
        RecyclerView rv = new RecyclerView(requireContext());
        rv.setLayoutManager(new LinearLayoutManager(requireContext()));
        rv.setAdapter(new RecyclerView.Adapter<RecyclerView.ViewHolder>() {
            @NonNull @Override
            public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup p, int t) {
                TextView tv = new TextView(p.getContext());
                tv.setPadding(20,14,20,14); tv.setTextSize(15);
                tv.setLayoutParams(new RecyclerView.LayoutParams(
                    RecyclerView.LayoutParams.MATCH_PARENT, RecyclerView.LayoutParams.WRAP_CONTENT));
                return new RecyclerView.ViewHolder(tv){};
            }
            @Override public int getItemCount() { return chapters!=null?chapters.size():0; }
            @Override public void onBindViewHolder(@NonNull RecyclerView.ViewHolder h, int pos) {
                TextView tv = (TextView)h.itemView;
                Chapter c = chapters.get(pos);
                tv.setText(c.displayName());
                if (pos == cur) { tv.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(tv.getContext(), com.google.android.material.R.attr.colorPrimary));
                    tv.setTypeface(tv.getTypeface(), android.graphics.Typeface.BOLD); }
                else { tv.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(tv.getContext(), com.google.android.material.R.attr.colorOnSurface));
                    tv.setTypeface(android.graphics.Typeface.DEFAULT); }
                tv.setOnClickListener(v -> { if(sel!=null) sel.onSelect(c,pos); dismiss(); });
            }
        });
        root.addView(rv);
        rv.post(() -> { if(chapters!=null&&cur>=0) rv.scrollToPosition(cur); });
        return root;
    }
}
CF_EOF_17
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/NovelReaderFragment.java" << 'CF_EOF_18'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.text.Html;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.search.ChapterResolver;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import java.util.concurrent.*;

/** Plain scrolling text reader for novels (UI built in code, no layout file). */
public class NovelReaderFragment extends Fragment {

    private static final String A_MANGA = "manga_id", A_CHAPTER = "chapter_id", A_SOURCE = "source_id";
    private final ExecutorService exec = Executors.newSingleThreadExecutor();
    private TextView body, status;
    private ProgressBar progress;
    private float textSize = 17f;

    public static NovelReaderFragment newInstance(String mangaId, String chapterId, @Nullable String forcedSource) {
        NovelReaderFragment f = new NovelReaderFragment();
        Bundle b = new Bundle();
        b.putString(A_MANGA, mangaId); b.putString(A_CHAPTER, chapterId);
        if (forcedSource != null) b.putString(A_SOURCE, forcedSource);
        f.setArguments(b);
        return f;
    }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup c, @Nullable Bundle s) {
        LinearLayout root = new LinearLayout(requireContext());
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorSurface));

        LinearLayout bar = new LinearLayout(requireContext());
        bar.setGravity(Gravity.CENTER_VERTICAL);
        bar.setPadding(8, 8, 8, 8);
        ImageButton back = new ImageButton(requireContext());
        back.setImageResource(com.fountainpdl.comifountain.R.drawable.ic_back);
        back.setBackground(null);
        back.setOnClickListener(v -> requireActivity().onBackPressed());
        status = new TextView(requireContext());
        status.setTextColor(0xCCFFFFFF);
        status.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        Button smaller = new Button(requireContext()); smaller.setText("A−");
        Button bigger = new Button(requireContext());  bigger.setText("A+");
        smaller.setOnClickListener(v -> { textSize = Math.max(12f, textSize - 1); body.setTextSize(textSize); });
        bigger.setOnClickListener(v -> { textSize = Math.min(32f, textSize + 1); body.setTextSize(textSize); });
        bar.addView(back); bar.addView(status); bar.addView(smaller); bar.addView(bigger);
        root.addView(bar);

        progress = new ProgressBar(requireContext(), null, android.R.attr.progressBarStyleHorizontal);
        progress.setIndeterminate(true);
        root.addView(progress, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 8));

        ScrollView sv = new ScrollView(requireContext());
        body = new TextView(requireContext());
        body.setTextColor(0xEEFFFFFF);
        body.setTextSize(textSize);
        body.setLineSpacing(0, 1.35f);
        body.setPadding(40, 24, 40, 80);
        sv.addView(body);
        root.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        return root;
    }

    @Override public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        Bundle a = requireArguments();
        String mangaId = a.getString(A_MANGA), chapterId = a.getString(A_CHAPTER), forced = a.getString(A_SOURCE);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        ChapterResolver resolver = new ChapterResolver(requireContext(), repo);
        exec.execute(() -> {
            try {
                ChapterResolver.Text t = resolver.loadText(mangaId, chapterId, forced);
                repo.markChapterRead(chapterId, mangaId);
                repo.recordHistory(mangaId, chapterId);
                post(() -> {
                    progress.setVisibility(View.GONE);
                    status.setText("via " + t.sourceName);
                    body.setText(Html.fromHtml(t.html == null ? "" : t.html, Html.FROM_HTML_MODE_COMPACT));
                });
            } catch (Exception e) {
                post(() -> {
                    progress.setVisibility(View.GONE);
                    ToastManager.showLong(requireContext(), "Failed to load chapter: " + e.getMessage());
                });
            }
        });
    }

    private void post(Runnable r) { if (isAdded() && getActivity() != null) requireActivity().runOnUiThread(r); }

    @Override public void onDestroyView() { super.onDestroyView(); body = null; status = null; progress = null; }
    @Override public void onDestroy() { super.onDestroy(); exec.shutdownNow(); }
}
CF_EOF_18
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/PageAdapter.java" << 'CF_EOF_19'
package com.fountainpdl.comifountain.ui.reader;

import android.view.*;
import android.widget.ProgressBar;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.recyclerview.widget.RecyclerView;
import com.bumptech.glide.Glide;
import com.bumptech.glide.load.DataSource;
import com.bumptech.glide.load.engine.DiskCacheStrategy;
import com.bumptech.glide.load.engine.GlideException;
import com.bumptech.glide.request.RequestListener;
import com.bumptech.glide.request.target.Target;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.*;

/** One zoomable page per ViewPager2 item (left-to-right, right-to-left and vertical paged modes). */
public class PageAdapter extends RecyclerView.Adapter<PageAdapter.VH> {

    public interface TapListener { void onTap(float xFraction, float yFraction); }

    private List<Page> pages = new ArrayList<>();
    private boolean grayscale, invert, crop;
    private TapListener tapListener;

    public void setCrop(boolean c) { crop = c; }
    public void setPages(List<Page> p)   { pages = p != null ? p : new ArrayList<>(); notifyDataSetChanged(); }
    public void setFilters(boolean gray, boolean inv) { grayscale = gray; invert = inv; notifyDataSetChanged(); }
    public void setTapListener(TapListener l) { tapListener = l; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_reader_page, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Page page = pages.get(pos);
        h.progress.setVisibility(View.VISIBLE);
        h.error.setVisibility(View.GONE);
        h.image.setScale(1f, false);
        ReaderFilters.apply(h.image, grayscale, invert);

        if (!com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.image.getContext()).isDoubleTapZoom())
            h.image.setOnDoubleTapListener(new android.view.GestureDetector.SimpleOnGestureListener() {
                @Override public boolean onDoubleTap(android.view.MotionEvent e) { return true; }
            });
        // PhotoView swallows touches, so taps have to come from it (a parent touch listener never sees them)
        h.image.setOnViewTapListener((v, x, y) -> {
            if (tapListener != null && v.getWidth() > 0 && v.getHeight() > 0)
                tapListener.onTap(x / v.getWidth(), y / v.getHeight());
        });
        h.error.setOnClickListener(v -> onBindViewHolder(h, h.getBindingAdapterPosition() >= 0 ? h.getBindingAdapterPosition() : pos));

        com.bumptech.glide.RequestBuilder<android.graphics.drawable.Drawable> rb = Glide.with(h.image.getContext())
            .load(GlideManager.target(page.getLoadPath(), page.referer))
            .diskCacheStrategy(DiskCacheStrategy.ALL);
        if (crop) rb = rb.transform(new CropBordersTransformation());
        rb.listener(new RequestListener<android.graphics.drawable.Drawable>() {
                @Override public boolean onLoadFailed(@Nullable GlideException e, Object m,
                        Target<android.graphics.drawable.Drawable> t, boolean f) {
                    h.progress.setVisibility(View.GONE); h.error.setVisibility(View.VISIBLE); return false; }
                @Override public boolean onResourceReady(android.graphics.drawable.Drawable r, Object m,
                        Target<android.graphics.drawable.Drawable> t, DataSource d, boolean f) {
                    h.progress.setVisibility(View.GONE); return false; }
            }).into(h.image);
    }

    @Override public void onViewRecycled(@NonNull VH h) {
        Glide.with(h.image.getContext()).clear(h.image);
    }

    @Override public int getItemCount() { return pages.size(); }

    static class VH extends RecyclerView.ViewHolder {
        final com.github.chrisbanes.photoview.PhotoView image;
        final ProgressBar progress; final View error;
        VH(View v) { super(v);
            image    = v.findViewById(R.id.page_image);
            progress = v.findViewById(R.id.page_progress);
            error    = v.findViewById(R.id.page_error); }
    }
}
CF_EOF_19
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/reader"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/reader/ReaderFragment.java" << 'CF_EOF_20'
package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.viewpager2.widget.ViewPager2;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.databinding.FragmentReaderBinding;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import java.util.*;

/**
 * Reader for every mode:
 *  ltr / rtl / vertical  -> ViewPager2 of zoomable pages (rtl lists pages in reverse, so layout direction never matters)
 *  webtoon / vertical-gaps -> continuous RecyclerView strip
 */
public class ReaderFragment extends Fragment {

    private static final String ARG_MANGA   = "manga_id";
    private static final String ARG_CHAPTER = "chapter_id";
    private static final String ARG_SOURCE  = "source_id";
    private static final long   AUTO_HIDE_MS = 4000;

    private FragmentReaderBinding binding;
    private ReaderViewModel vm;
    private PageAdapter    pagerAdapter;
    private WebtoonAdapter webtoonAdapter;
    private LinearLayoutManager webtoonLayout;

    private boolean barsVisible = false;
    private boolean webtoon = false, rtl = false, vertical = false;
    private String  mangaId, chapterId, forcedSource;
    private List<Page> pages = new ArrayList<>();
    private int pendingPage = 0;        // page to show once the (re)loaded pages arrive
    private int currentLogical = 0;     // 0-based page number in reading order
    private boolean animate = true;
    private AppPreferences prefs;
    private boolean updatingUi = false; // true while we move the slider/pager ourselves

    private final android.os.Handler handler = new android.os.Handler(android.os.Looper.getMainLooper());
    private final Runnable autoHide = () -> { if (binding != null && barsVisible) hideBars(); };

    public static ReaderFragment newInstance(String mangaId, String chapterId) {
        return newInstance(mangaId, chapterId, null);
    }

    public static ReaderFragment newInstance(String mangaId, String chapterId, @Nullable String forcedSource) {
        ReaderFragment f = new ReaderFragment();
        Bundle b = new Bundle();
        if (forcedSource != null) b.putString(ARG_SOURCE, forcedSource);
        b.putString(ARG_MANGA, mangaId);
        b.putString(ARG_CHAPTER, chapterId);
        f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        Bundle a = getArguments();
        if (a != null) {
            mangaId = a.getString(ARG_MANGA);
            chapterId = a.getString(ARG_CHAPTER);
            forcedSource = a.getString(ARG_SOURCE);
        }
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentReaderBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(this).get(ReaderViewModel.class);
        prefs = AppPreferences.getInstance(requireContext());
        animate = prefs.isPageAnim();
        binding.getRoot().setBackgroundColor(requireContext().getColor(
            "white".equals(prefs.getBgColor()) ? R.color.cf_reader_white : "gray".equals(prefs.getBgColor()) ? R.color.cf_reader_gray : R.color.cf_reader_black));

        if (prefs.isKeepScreen())
            requireActivity().getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (prefs.isFullscreen() && getActivity() instanceof MainActivity) ((MainActivity) getActivity()).hideSystemBars();

        String mode = prefs.getReadingMode();
        webtoon  = "webtoon".equals(mode) || "vertical-gaps".equals(mode);
        rtl      = "rtl".equals(mode);
        vertical = "vertical".equals(mode);

        if (webtoon) setupWebtoon(prefs, "vertical-gaps".equals(mode) ? 8 : 0);
        else         setupPager(prefs);

        setupControls();
        observeViewModel();

        // a freshly opened chapter always starts at the top; resume point is applied once pages arrive
        vm.load(mangaId, chapterId, forcedSource);
        showBars(); // show controls briefly so the user can always find Back / Source / Settings
    }

    // ── Paged modes ───────────────────────────────────────────────────────────

    private void setupPager(AppPreferences prefs) {
        binding.readerPager.setVisibility(View.VISIBLE);
        binding.webtoonRecycler.setVisibility(View.GONE);

        pagerAdapter = new PageAdapter();
        pagerAdapter.setFilters(prefs.isGrayscale(), prefs.isInvert());
        pagerAdapter.setCrop(prefs.isCropBorders());
        pagerAdapter.setTapListener(this::onPageTap);

        binding.readerPager.setOrientation(vertical ? ViewPager2.ORIENTATION_VERTICAL : ViewPager2.ORIENTATION_HORIZONTAL);
        binding.readerPager.setOffscreenPageLimit(2);
        binding.readerPager.setAdapter(pagerAdapter);
        binding.readerPager.registerOnPageChangeCallback(new ViewPager2.OnPageChangeCallback() {
            @Override public void onPageSelected(int position) {
                if (pages.isEmpty()) return;
                onLogicalPageChanged(toLogical(position));
            }
            @Override public void onPageScrollStateChanged(int state) {
                if (state == ViewPager2.SCROLL_STATE_DRAGGING && barsVisible) hideBars();
            }
        });
    }

    /** rtl lists pages reversed: adapter position 0 is the LAST page. */
    private int toLogical(int adapterPos) { return rtl ? pages.size() - 1 - adapterPos : adapterPos; }
    private int toAdapter(int logical)    { return rtl ? pages.size() - 1 - logical    : logical; }

    private void onPageTap(float x, float y) {
        float lo = 0.3f, hi = 0.7f;
        if (vertical) {
            if (y < lo) goPrevPage(); else if (y > hi) goNextPage(); else toggleBars();
        } else {
            boolean left = x < lo, right = x > hi;
            if (!left && !right) { toggleBars(); return; }
            // in right-to-left the left edge moves forward
            boolean forward = rtl ? left : right;
            if (prefs.isInvertTaps()) forward = !forward;
            if (forward) goNextPage(); else goPrevPage();
        }
    }

    private void goNextPage() {
        if (pages.isEmpty()) return;
        if (currentLogical >= pages.size() - 1) { openAdjacentChapter(+1); return; }
        goToLogical(currentLogical + 1, true);
    }

    private void goPrevPage() {
        if (pages.isEmpty()) return;
        if (currentLogical <= 0) { openAdjacentChapter(-1); return; }
        goToLogical(currentLogical - 1, true);
    }

    private void goToLogical(int logical, boolean smooth) {
        if (pages.isEmpty()) return;
        logical = Math.max(0, Math.min(pages.size() - 1, logical));
        if (webtoon) webtoonLayout.scrollToPositionWithOffset(logical, 0);
        else binding.readerPager.setCurrentItem(toAdapter(logical), smooth && animate);
    }

    // ── Webtoon ───────────────────────────────────────────────────────────────

    private void setupWebtoon(AppPreferences prefs, int gapDp) {
        binding.readerPager.setVisibility(View.GONE);
        binding.webtoonRecycler.setVisibility(View.VISIBLE);

        webtoonAdapter = new WebtoonAdapter();
        webtoonAdapter.setFilters(prefs.isGrayscale(), prefs.isInvert());
        webtoonAdapter.setCrop(prefs.isCropBorders());
        webtoonAdapter.setGapDp(gapDp);

        webtoonLayout = new LinearLayoutManager(requireContext());
        binding.webtoonRecycler.setLayoutManager(webtoonLayout);
        binding.webtoonRecycler.setAdapter(webtoonAdapter);
        binding.webtoonRecycler.setItemViewCacheSize(4);

        binding.webtoonRecycler.addOnScrollListener(new RecyclerView.OnScrollListener() {
            @Override public void onScrolled(@NonNull RecyclerView rv, int dx, int dy) {
                if (pages.isEmpty()) return;
                int pos = webtoonLayout.findFirstVisibleItemPosition();
                int last = webtoonLayout.findLastVisibleItemPosition();
                if (last == pages.size() - 1) pos = last; // bottom of the strip counts as the last page
                if (pos >= 0) onLogicalPageChanged(pos);
                if (Math.abs(dy) > 8 && barsVisible) hideBars();
            }
        });

        GestureDetector gd = new GestureDetector(requireContext(), new GestureDetector.SimpleOnGestureListener() {
            @Override public boolean onSingleTapConfirmed(MotionEvent e) { toggleBars(); return true; }
        });
        binding.webtoonRecycler.setOnTouchListener((v, e) -> { gd.onTouchEvent(e); return false; });
    }

    // ── Shared ────────────────────────────────────────────────────────────────

    private void onLogicalPageChanged(int logical) {
        currentLogical = logical;
        vm.updatePage(logical);
        updatePageIndicator(logical + 1, pages.size());
        if (!updatingUi) {
            updatingUi = true;
            binding.pageSlider.setValue(Math.min(logical, Math.max(1, pages.size() - 1)));
            updatingUi = false;
        }
    }

    private void setupControls() {
        binding.readerBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.readerChapterPill.setOnClickListener(v -> openChapterSheet());
        binding.readerSourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.readerSettingsBtn.setOnClickListener(v -> {
            ReaderSettingsSheet sheet = ReaderSettingsSheet.newInstance();
            // mode and filters are applied at setup time, so rebuild this screen when something changes
            sheet.setCb(() -> {
                if (!isAdded()) return;
                getParentFragmentManager().beginTransaction().detach(this).attach(this).commit();
            });
            sheet.show(getChildFragmentManager(), "reader_settings");
        });
        binding.readerPrevChapter.setOnClickListener(v -> openAdjacentChapter(-1));
        binding.readerNextChapter.setOnClickListener(v -> openAdjacentChapter(+1));
        binding.pageSlider.addOnChangeListener((s, val, fromUser) -> {
            if (!fromUser || updatingUi) return;
            updatingUi = true;
            goToLogical((int) val, false);
            updatingUi = false;
            restartAutoHide();
        });
    }

    private void observeViewModel() {
        vm.pages.observe(getViewLifecycleOwner(), list -> {
            if (list == null || list.isEmpty()) return;
            pages = new ArrayList<>(list);
            int total = pages.size();
            binding.pageSlider.setValue(0);      // must be inside the new range before it changes
            binding.pageSlider.setValueFrom(0);
            binding.pageSlider.setValueTo(Math.max(1, total - 1));

            if (webtoon) {
                webtoonAdapter.setPages(pages);
            } else {
                List<Page> shown = new ArrayList<>(pages);
                if (rtl) Collections.reverse(shown);
                pagerAdapter.setPages(shown);
            }
            int start = Math.max(0, Math.min(total - 1, pendingPage));
            pendingPage = 0;
            binding.getRoot().post(() -> {
                if (binding == null) return;
                updatingUi = true;
                goToLogical(start, false);
                binding.pageSlider.setValue(Math.min(start, Math.max(1, total - 1)));
                updatingUi = false;
                currentLogical = start;
                updatePageIndicator(start + 1, total);
            });
        });

        vm.chapter.observe(getViewLifecycleOwner(), c -> {
            if (c != null) binding.readerChapterTitle.setText(c.displayName());
        });
        vm.usedSource.observe(getViewLifecycleOwner(), name -> {
            if (name != null) binding.readerChapterSubtitle.setText(name + " · " + modeLabel());
        });
        vm.loading.observe(getViewLifecycleOwner(), loading ->
            binding.readerProgress.setVisibility(Boolean.TRUE.equals(loading) ? View.VISIBLE : View.GONE));
        vm.error.observe(getViewLifecycleOwner(), err -> {
            if (err == null || err.isEmpty()) return;
            ToastManager.showLong(requireContext(), err);
            showBars();                 // keep the controls reachable so the user can pick another source
        });
    }

    private String modeLabel() {
        switch (prefs.getReadingMode()) {
            case "ltr": return "Left to right";
            case "vertical": return "Vertical";
            case "webtoon": return "Webtoon";
            case "vertical-gaps": return "Webtoon + gaps";
            default: return "Right to left";
        }
    }

    /** Called by MainActivity for the volume keys; true = handled. */
    public boolean onVolumeKey(boolean up) {
        if (prefs == null || !prefs.isVolumeKeys() || pages.isEmpty()) return false;
        if (webtoon) {
            int dy = (int) (binding.webtoonRecycler.getHeight() * 0.85f) * (up ? -1 : 1);
            binding.webtoonRecycler.smoothScrollBy(0, dy);
        } else if (up) goPrevPage(); else goNextPage();
        return true;
    }

    // ── Chapters ──────────────────────────────────────────────────────────────

    private void openChapterSheet() {
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null || list.isEmpty()) return;
        int cur = indexOfCurrent(list);
        ChapterListSheet sheet = ChapterListSheet.newInstance();
        sheet.setData(list, Math.max(0, cur), (c, i) -> switchChapter(c, 0));
        sheet.show(getChildFragmentManager(), "chapters");
    }

    private int indexOfCurrent(List<Chapter> list) {
        for (int i = 0; i < list.size(); i++) if (list.get(i).id.equals(vm.getChapterId())) return i;
        return -1;
    }

    /** direction +1 = next (newer) chapter. The list is newest-first. */
    private void openAdjacentChapter(int direction) {
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null) return;
        int i = indexOfCurrent(list);
        if (i < 0) return;
        int target = i - direction;
        if (target < 0 || target >= list.size()) {
            ToastManager.show(requireContext(), direction > 0 ? "This is the latest chapter" : "This is the first chapter");
            return;
        }
        switchChapter(list.get(target), 0);
    }

    private void switchChapter(Chapter c, int startPage) {
        chapterId = c.id;
        pendingPage = startPage;
        pages = new ArrayList<>();
        if (webtoon) webtoonAdapter.setPages(new ArrayList<>()); else pagerAdapter.setPages(new ArrayList<>());
        binding.readerChapterTitle.setText(c.displayName());
        // keep the user's source choice only when they picked one explicitly
        vm.load(mangaId, c.id, forcedSource);
        showBars();
    }

    // ── Source switching ("servers") ──────────────────────────────────────────

    private void showSourcePicker() {
        vm.loadSourceOptions(mangaId, options -> {
            if (!isAdded()) return;
            if (options.isEmpty()) {
                ToastManager.show(requireContext(), "Only one source for this title");
                return;
            }
            String usedId = vm.usedSourceId.getValue();
            // "Auto" first, then every source carrying the title; sources without this chapter are greyed out
            List<ReaderViewModel.SourceOption> rows = new ArrayList<>(options);
            android.widget.ArrayAdapter<ReaderViewModel.SourceOption> ad =
                new android.widget.ArrayAdapter<ReaderViewModel.SourceOption>(requireContext(),
                    android.R.layout.simple_list_item_1, rows) {
                    @NonNull @Override public View getView(int pos, View cv, @NonNull ViewGroup parent) {
                        android.widget.TextView tv = (android.widget.TextView) super.getView(pos, cv, parent);
                        ReaderViewModel.SourceOption o = getItem(pos);
                        StringBuilder sb = new StringBuilder();
                        if (o.sourceId.equals(usedId)) sb.append("▶ ");
                        sb.append(o.name);
                        if (!o.lang.isEmpty()) sb.append("  [").append(o.lang).append("]");
                        if (!o.found) sb.append("  — title not found here");
                        else if (!o.availableForChapter) sb.append("  — not available for this chapter");
                        else if (o.failed) sb.append("  — was unavailable recently");
                        tv.setText(sb);
                        tv.setAlpha(o.availableForChapter ? 1f : 0.45f);
                        return tv;
                    }
                    @Override public boolean isEnabled(int pos) { return getItem(pos).availableForChapter; }
                    @Override public boolean areAllItemsEnabled() { return false; }
                };
            new AlertDialog.Builder(requireContext())
                .setTitle("Read this chapter from…")
                .setAdapter(ad, (d, which) -> {
                    ReaderViewModel.SourceOption o = rows.get(which);
                    forcedSource = o.sourceId;
                    pendingPage = currentLogical;        // stay on the same page after switching
                    pages = new ArrayList<>();
                    vm.load(mangaId, chapterId, forcedSource);
                })
                .setNeutralButton("Auto", (d, w) -> {
                    forcedSource = null;
                    pendingPage = currentLogical;
                    vm.load(mangaId, chapterId, null);
                })
                .setNegativeButton("Cancel", null)
                .show();
        });
    }

    // ── Bars ──────────────────────────────────────────────────────────────────

    private void updatePageIndicator(int current, int total) {
        if (binding == null) return;
        binding.pageIndicator.setVisibility(prefs == null || prefs.isShowPageNumber() ? View.VISIBLE : View.GONE);
        binding.pageIndicator.setText(current + " / " + total);
    }

    private void toggleBars() { if (barsVisible) hideBars(); else showBars(); }

    private void restartAutoHide() {
        handler.removeCallbacks(autoHide);
        handler.postDelayed(autoHide, AUTO_HIDE_MS);
    }

    private void showBars() {
        if (binding == null) return;
        barsVisible = true;
        restartAutoHide();
        binding.readerTopBar.animate().cancel();
        binding.readerBottomBar.animate().cancel();
        binding.readerTopBar.setVisibility(View.VISIBLE);
        binding.readerTopBar.animate().alpha(1).setDuration(180).start();
        binding.readerBottomBar.setVisibility(View.VISIBLE);
        binding.readerBottomBar.animate().alpha(1).setDuration(180).start();
    }

    private void hideBars() {
        if (binding == null) return;
        barsVisible = false;
        handler.removeCallbacks(autoHide);
        binding.readerTopBar.animate().cancel();
        binding.readerBottomBar.animate().cancel();
        binding.readerTopBar.animate().alpha(0).setDuration(180)
            .withEndAction(() -> { if (binding != null && !barsVisible) binding.readerTopBar.setVisibility(View.GONE); }).start();
        binding.readerBottomBar.animate().alpha(0).setDuration(180)
            .withEndAction(() -> { if (binding != null && !barsVisible) binding.readerBottomBar.setVisibility(View.GONE); }).start();
    }

    @Override
    public void onPause() {
        super.onPause();
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).showSystemBars();
        requireActivity().getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }

    @Override public void onResume() {
        super.onResume();
        if (prefs != null && prefs.isFullscreen() && getActivity() instanceof MainActivity)
            ((MainActivity) getActivity()).hideSystemBars();
    }

    @Override public void onDestroyView() { handler.removeCallbacks(autoHide); super.onDestroyView(); binding = null; }
}
CF_EOF_20
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/search"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/search/SearchResultAdapter.java" << 'CF_EOF_21'
package com.fountainpdl.comifountain.ui.search;

import android.view.*;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.DiffUtil;
import androidx.recyclerview.widget.ListAdapter;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.network.GlideManager;
import com.fountainpdl.comifountain.search.GlobalSearch;
import com.fountainpdl.comifountain.sources.ContentType;

public class SearchResultAdapter extends ListAdapter<GlobalSearch.Result, SearchResultAdapter.VH> {

    public interface Listener { void onClick(GlobalSearch.Result r); }
    private final Listener listener;

    public SearchResultAdapter(Listener l) {
        super(new DiffUtil.ItemCallback<GlobalSearch.Result>() {
            @Override public boolean areItemsTheSame(@NonNull GlobalSearch.Result a, @NonNull GlobalSearch.Result b) {
                return a.contentType.equals(b.contentType) && a.title.equals(b.title);
            }
            @Override public boolean areContentsTheSame(@NonNull GlobalSearch.Result a, @NonNull GlobalSearch.Result b) {
                return a.hits.size() == b.hits.size() && java.util.Objects.equals(a.cover, b.cover);
            }
        });
        this.listener = l;
    }

    @NonNull @Override public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_manga_card, p, false));
    }

    @Override public void onBindViewHolder(@NonNull VH h, int pos) {
        GlobalSearch.Result r = getItem(pos);
        h.title.setText(r.title);
        GlideManager.loadCover(h.itemView.getContext(), r.cover, h.cover, r.hits.isEmpty() ? null : r.hits.get(0).url);
        int n = r.hits.size();
        com.fountainpdl.comifountain.preference.AppPreferences ap = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.itemView.getContext());
        h.sources.setVisibility(ap.isShowSourceBadge() ? View.VISIBLE : View.GONE);
        h.sources.setText(n + (n == 1 ? " source" : " sources"));
        ((com.google.android.material.card.MaterialCardView) h.itemView).setRadius(ap.getCoverRadius() * h.itemView.getResources().getDisplayMetrics().density);
        boolean typed = ap.isShowTypeBadge() && !ContentType.MANGA.equals(r.contentType);
        h.type.setVisibility(typed ? View.VISIBLE : View.GONE);
        if (typed) h.type.setText(ContentType.label(r.contentType));
        h.itemView.setOnClickListener(v -> listener.onClick(r));
    }

    static class VH extends RecyclerView.ViewHolder {
        final ImageView cover; final TextView title, sources, type;
        VH(View v) {
            super(v);
            cover = v.findViewById(R.id.manga_cover);
            title = v.findViewById(R.id.manga_title);
            sources = v.findViewById(R.id.manga_source_badge);
            type = v.findViewById(R.id.manga_type_badge);
        }
    }
}
CF_EOF_21
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsAboutFragment.java" << 'CF_EOF_22'
package com.fountainpdl.comifountain.ui.settings;

import android.view.Gravity;
import android.widget.*;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.util.CrashLog;

public class SettingsAboutFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "About"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        // both brand images: the full logo on top, the square icon beside the name
        ImageView logo = new ImageView(ctx);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setAdjustViewBounds(true);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, SettingsKit.dp(ctx, 170));
        lp.gravity = Gravity.CENTER;
        c.addView(logo, lp);

        String ver = "";
        try { ver = ctx.getPackageManager().getPackageInfo(ctx.getPackageName(), 0).versionName; } catch (Exception ignored) { }
        LinearLayout card = SettingsKit.section(ctx, c, "ComiFountain");
        SettingsKit.action(ctx, card, "Version", ver, R.drawable.ic_info, null);
        SettingsKit.action(ctx, card, "Developer", "FountainPDL Ministry", null);
        SettingsKit.action(ctx, card, "Sources", "Full list in docs/SOURCES.md on GitHub", null);

        LinearLayout dbg = SettingsKit.section(ctx, c, "Troubleshooting");
        SettingsKit.action(ctx, dbg, "Crash log", "Show the last crash so it can be fixed", R.drawable.ic_bug, x -> showCrash());
    }

    private void showCrash() {
        String log = CrashLog.read(requireContext());
        if (log == null) { com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext(), "No crash recorded"); return; }
        TextView tv = new TextView(requireContext());
        tv.setText(log); tv.setTextSize(11); tv.setTextIsSelectable(true);
        tv.setTypeface(android.graphics.Typeface.MONOSPACE);
        tv.setPadding(SettingsKit.dp(requireContext(), 16), SettingsKit.dp(requireContext(), 8), SettingsKit.dp(requireContext(), 16), 0);
        ScrollView sv = new ScrollView(requireContext());
        sv.addView(tv);
        new androidx.appcompat.app.AlertDialog.Builder(requireContext())
            .setTitle("Last crash").setView(sv)
            .setPositiveButton("Share", (d, w) -> {
                android.content.Intent i = new android.content.Intent(android.content.Intent.ACTION_SEND);
                i.setType("text/plain"); i.putExtra(android.content.Intent.EXTRA_TEXT, log);
                startActivity(android.content.Intent.createChooser(i, "Share crash log"));
            })
            .setNeutralButton("Clear", (d, w) -> CrashLog.clear(requireContext()))
            .setNegativeButton("Close", null).show();
    }
}
CF_EOF_22
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsAppearanceFragment.java" << 'CF_EOF_23'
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
CF_EOF_23
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsDownloadsFragment.java" << 'CF_EOF_24'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsDownloadsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Download settings"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);
        LinearLayout q = SettingsKit.section(ctx, c, "Quality");
        SettingsKit.choice(ctx, q, "Image quality",
            new String[]{"Original", "High (90%)", "Medium (75%)", "Low (50%)"},
            new String[]{"original", "high", "medium", "low"},
            p::getDownloadQuality, p::setDownloadQuality, null);
        LinearLayout b = SettingsKit.section(ctx, c, "Behaviour");
        SettingsKit.toggle(ctx, b, "Delete after reading", "Remove a downloaded chapter once it is marked read", p.isAutoDeleteRead(), p::setAutoDeleteRead);
        SettingsKit.toggle(ctx, b, "Wi-Fi only", "Only download on unmetered connections", p.isWifiOnly(), p::setWifiOnly);
    }
}
CF_EOF_24
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsFragment.java" << 'CF_EOF_25'
package com.fountainpdl.comifountain.ui.settings;

import android.animation.ValueAnimator;
import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.databinding.FragmentSettingsBinding;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.fountainpdl.comifountain.ui.downloads.DownloadsFragment;

public class SettingsFragment extends Fragment {
    private FragmentSettingsBinding binding;
    private ValueAnimator shift;

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSettingsBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        LinearLayout root = binding.settingsRoot;
        android.content.Context c = requireContext();
        int pad = SettingsKit.dp(c, 16);

        // hero card: brand icon + name on the two-colour accent (it slowly shifts when "dual" style is on)
        LinearLayout hero = new LinearLayout(c);
        hero.setOrientation(LinearLayout.HORIZONTAL);
        hero.setGravity(Gravity.CENTER_VERTICAL);
        hero.setPadding(pad, pad, pad, pad);
        ImageView logo = new ImageView(c);
        logo.setImageResource(R.drawable.cf_icon);
        logo.setClipToOutline(true);
        logo.setOutlineProvider(android.view.ViewOutlineProvider.BACKGROUND);
        int sz = SettingsKit.dp(c, 56);
        hero.addView(logo, new LinearLayout.LayoutParams(sz, sz));
        LinearLayout col = new LinearLayout(c);
        col.setOrientation(LinearLayout.VERTICAL);
        col.setPadding(pad, 0, 0, 0);
        TextView t = new TextView(c);
        t.setText("ComiFountain"); t.setTextSize(22); t.setTypeface(t.getTypeface(), android.graphics.Typeface.BOLD);
        t.setTextColor(c.getColor(R.color.cf_on_scrim));
        TextView sub = new TextView(c);
        sub.setText("Settings"); sub.setTextSize(14);
        sub.setTextColor(c.getColor(R.color.cf_on_scrim_dim));
        col.addView(t); col.addView(sub);
        hero.addView(col);
        LinearLayout.LayoutParams hp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        hp.setMargins(pad, pad, pad, 0);
        root.addView(hero, hp);
        shift = ThemeHelper.dualShift(hero);

        LinearLayout look = SettingsKit.section(c, root, "Customize");
        SettingsKit.action(c, look, "Appearance", "Theme, accent colours, Material You", R.drawable.ic_palette, x -> open(new SettingsAppearanceFragment(), "s_appearance"));
        SettingsKit.action(c, look, "Library", "Layout, cards, badges, updates, 18+", R.drawable.ic_library, x -> open(new SettingsLibraryFragment(), "s_library"));
        SettingsKit.action(c, look, "Reader", "Reading mode, display, gestures", R.drawable.ic_reader, x -> open(new SettingsReaderFragment(), "s_reader"));
        SettingsKit.action(c, look, "General", "Start screen, navigation bar", R.drawable.ic_tune, x -> open(new SettingsGeneralFragment(), "s_general"));

        LinearLayout data = SettingsKit.section(c, root, "Data");
        SettingsKit.action(c, data, "Downloads", "Queue and downloaded chapters", R.drawable.ic_cloud_download, x -> open(new DownloadsFragment(), "downloads"));
        SettingsKit.action(c, data, "Download settings", "Quality, Wi-Fi only, auto-delete", R.drawable.ic_download, x -> open(new SettingsDownloadsFragment(), "s_downloads"));
        SettingsKit.action(c, data, "History", "Everything you've read", R.drawable.ic_history, x -> open(new com.fountainpdl.comifountain.ui.history.HistoryFragment(), "history"));
        SettingsKit.action(c, data, "Data and storage", "Backup, restore, clear cache", R.drawable.ic_storage, x -> open(new SettingsDataFragment(), "s_data"));

        LinearLayout about = SettingsKit.section(c, root, "About");
        SettingsKit.action(c, about, "About ComiFountain", "Version, credits, crash log", R.drawable.ic_info, x -> open(new SettingsAboutFragment(), "s_about"));
    }

    private void open(Fragment target, String tag) {
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).pushFragment(target, tag);
    }

    @Override public void onDestroyView() {
        if (shift != null) { shift.cancel(); shift = null; }
        super.onDestroyView(); binding = null;
    }
}
CF_EOF_25
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsGeneralFragment.java" << 'CF_EOF_26'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsGeneralFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "General"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);
        LinearLayout nav = SettingsKit.section(ctx, c, "Navigation");
        SettingsKit.choice(ctx, nav, "Start screen", new String[]{"Library", "Recents", "Search", "Sources"},
            new String[]{"library", "updates", "search", "sources"}, p::getStartTab, p::setStartTab, null);
        SettingsKit.choice(ctx, nav, "Bottom bar labels", new String[]{"Always", "Selected only", "Never"},
            new String[]{"labeled", "selected", "unlabeled"}, p::getNavLabels, p::setNavLabels,
            () -> { if (getActivity() != null) getActivity().recreate(); });
        SettingsKit.toggle(ctx, nav, "Confirm before exiting", "Ask when pressing back on the first screen", p.isConfirmExit(), p::setConfirmExit);
        LinearLayout upd = SettingsKit.section(ctx, c, "Recents");
        SettingsKit.toggle(ctx, upd, "Only unread in Updates", "Hide chapters you have already read", p.isUpdatesOnlyUnread(), p::setUpdatesOnlyUnread);
    }
}
CF_EOF_26
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsKit.java" << 'CF_EOF_27'
package com.fountainpdl.comifountain.ui.settings;

import android.content.Context;
import android.content.res.ColorStateList;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.*;
import androidx.appcompat.app.AlertDialog;
import com.google.android.material.color.MaterialColors;
import com.google.android.material.materialswitch.MaterialSwitch;
import com.google.android.material.slider.Slider;

/**
 * Builder for settings screens (flat, Kotatsu-style): an accent section title followed by rows
 * (icon, title, summary + a switch / value / slider). Every colour comes from the active theme, so
 * light, dark, AMOLED, Material You and accent choices all apply. Controls save immediately.
 */
public final class SettingsKit {
    private SettingsKit() {}

    public interface BoolSetter   { void set(boolean v); }
    public interface ChoiceSetter { void set(String value); }
    public interface IntSetter    { void set(int value); }
    public interface Getter       { String get(); }
    public interface IntGetter    { int get(); }

    public static int dp(Context c, int v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }

    public static int color(Context c, int attr) { return MaterialColors.getColor(c, attr, 0); }
    private static int primary(Context c) { return color(c, com.google.android.material.R.attr.colorPrimary); }

    /** Accent section title; returns the column the section's rows go into. */
    public static LinearLayout section(Context c, LinearLayout parent, String title) {
        TextView t = new TextView(c);
        t.setText(title);
        t.setTextSize(13);
        t.setTypeface(t.getTypeface(), Typeface.BOLD);
        t.setTextColor(primary(c));
        t.setPadding(dp(c, 16), dp(c, 20), 0, dp(c, 4));
        parent.addView(t);
        LinearLayout col = new LinearLayout(c);
        col.setOrientation(LinearLayout.VERTICAL);
        parent.addView(col, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return col;
    }

    private static LinearLayout row(Context c, LinearLayout card, String title, String sub, int iconRes) {
        LinearLayout row = new LinearLayout(c);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(dp(c, 16), dp(c, 12), dp(c, 16), dp(c, 12));
        android.util.TypedValue tv = new android.util.TypedValue();
        c.getTheme().resolveAttribute(android.R.attr.selectableItemBackground, tv, true);
        row.setBackgroundResource(tv.resourceId);

        if (iconRes != 0) {
            ImageView ic = new ImageView(c);
            ic.setImageResource(iconRes);
            ic.setImageTintList(ColorStateList.valueOf(color(c, com.google.android.material.R.attr.colorOnSurfaceVariant)));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(c, 24), dp(c, 24));
            lp.setMarginEnd(dp(c, 16));
            row.addView(ic, lp);
        }
        LinearLayout text = new LinearLayout(c);
        text.setOrientation(LinearLayout.VERTICAL);
        text.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        TextView t = new TextView(c); t.setText(title); t.setTextSize(16);
        t.setTextColor(color(c, com.google.android.material.R.attr.colorOnSurface));
        text.addView(t);
        TextView s = new TextView(c); s.setTextSize(13); s.setTag("sub");
        s.setTextColor(color(c, com.google.android.material.R.attr.colorOnSurfaceVariant));
        if (sub == null || sub.isEmpty()) s.setVisibility(View.GONE); else s.setText(sub);
        text.addView(s);
        row.addView(text);
        card.addView(row, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return row;
    }

    public static void toggle(Context c, LinearLayout card, String title, String sub, boolean checked, BoolSetter setter) {
        toggle(c, card, title, sub, 0, checked, setter);
    }

    public static void toggle(Context c, LinearLayout card, String title, String sub, int icon, boolean checked, BoolSetter setter) {
        LinearLayout r = row(c, card, title, sub, icon);
        MaterialSwitch sw = new MaterialSwitch(c);
        sw.setChecked(checked);
        sw.setOnCheckedChangeListener((b, v) -> setter.set(v));
        r.addView(sw);
        r.setOnClickListener(v -> sw.toggle());
    }

    public static void choice(Context c, LinearLayout card, String title, String[] labels, String[] values,
                              Getter current, ChoiceSetter setter, Runnable after) {
        choice(c, card, title, 0, labels, values, current, setter, after);
    }

    /** Single-choice row: shows the current label as its summary, opens a radio dialog, saves and refreshes. */
    public static void choice(Context c, LinearLayout card, String title, int icon, String[] labels, String[] values,
                              Getter current, ChoiceSetter setter, Runnable after) {
        LinearLayout r = row(c, card, title, labelOf(labels, values, current.get()), icon);
        TextView sub = r.findViewWithTag("sub");
        sub.setVisibility(View.VISIBLE);
        r.setOnClickListener(v -> {
            int sel = 0;
            for (int i = 0; i < values.length; i++) if (values[i].equals(current.get())) sel = i;
            new AlertDialog.Builder(c).setTitle(title)
                .setSingleChoiceItems(labels, sel, (d, which) -> {
                    setter.set(values[which]);
                    sub.setText(labels[which]);
                    d.dismiss();
                    if (after != null) after.run();
                })
                .setNegativeButton("Cancel", null).show();
        });
    }

    public static void action(Context c, LinearLayout card, String title, String sub, View.OnClickListener l) {
        action(c, card, title, sub, 0, l);
    }

    public static void action(Context c, LinearLayout card, String title, String sub, int icon, View.OnClickListener l) {
        LinearLayout r = row(c, card, title, sub, icon);
        if (l != null) r.setOnClickListener(l);
    }

    /** Slider row: "title — value" with a slider underneath. */
    public static void slider(Context c, LinearLayout card, String title, int min, int max, int step,
                              IntGetter current, IntSetter setter, String unit) {
        LinearLayout r = row(c, card, title, current.get() + unit, 0);
        r.setOrientation(LinearLayout.VERTICAL);
        r.setGravity(Gravity.START);
        TextView sub = r.findViewWithTag("sub");
        sub.setVisibility(View.VISIBLE);
        Slider s = new Slider(c);
        s.setValueFrom(min); s.setValueTo(max); s.setStepSize(step);
        s.setValue(Math.max(min, Math.min(max, current.get())));
        s.addOnChangeListener((sl, v, fromUser) -> { sub.setText(((int) v) + unit); if (fromUser) setter.set((int) v); });
        r.addView(s, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
    }

    /** Row of colour dots; the colours come from palette resources "cf_<name>". */
    public static void swatches(Context c, LinearLayout card, String title, String[] names, Getter current, ChoiceSetter setter, Runnable after) {
        LinearLayout r = row(c, card, title, null, 0);
        r.setOrientation(LinearLayout.VERTICAL);
        r.setGravity(Gravity.START);
        r.setClickable(false);
        LinearLayout dots = new LinearLayout(c);
        dots.setOrientation(LinearLayout.HORIZONTAL);
        dots.setPadding(0, dp(c, 8), 0, 0);
        final View[] views = new View[names.length];
        for (int i = 0; i < names.length; i++) {
            final String n = names[i];
            int id = c.getResources().getIdentifier("cf_" + n, "color", c.getPackageName());
            View v = new View(c);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(c, 34), dp(c, 34));
            lp.setMarginEnd(dp(c, 10));
            dots.addView(v, lp);
            views[i] = v;
            final int col = id != 0 ? c.getColor(id) : 0;
            v.setTag(col);
            v.setOnClickListener(x -> { setter.set(n); if (after != null) after.run(); else refreshDots(c, views, names, current.get()); });
        }
        refreshDots(c, views, names, current.get());
        HorizontalScrollView hs = new HorizontalScrollView(c);
        hs.setHorizontalScrollBarEnabled(false);
        hs.addView(dots);
        r.addView(hs);
    }

    private static void refreshDots(Context c, View[] views, String[] names, String cur) {
        for (int i = 0; i < views.length; i++) {
            GradientDrawable g = new GradientDrawable();
            g.setShape(GradientDrawable.OVAL);
            g.setColor((Integer) views[i].getTag());
            if (names[i].equals(cur)) g.setStroke(dp(c, 3), color(c, com.google.android.material.R.attr.colorOnSurface));
            views[i].setBackground(g);
        }
    }

    private static String labelOf(String[] labels, String[] values, String v) {
        for (int i = 0; i < values.length; i++) if (values[i].equals(v)) return labels[i];
        return labels.length > 0 ? labels[0] : "";
    }
}
CF_EOF_27
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsLibraryFragment.java" << 'CF_EOF_28'
package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.preference.AppPreferences;

public class SettingsLibraryFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Library"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        AppPreferences p = AppPreferences.getInstance(ctx);

        LinearLayout display = SettingsKit.section(ctx, c, "Display");
        SettingsKit.choice(ctx, display, "Layout", new String[]{"Grid", "List"}, new String[]{"grid", "list"},
            p::getLibDisplay, p::setLibDisplay, null);
        SettingsKit.choice(ctx, display, "Sort by", new String[]{"Recently read", "Title (A–Z)", "Unread count", "Recently added"},
            new String[]{"recent", "title", "unread", "added"}, p::getLibSort, p::setLibSort, null);
        SettingsKit.choice(ctx, display, "Grid columns", new String[]{"2", "3", "4", "5", "6"}, new String[]{"2", "3", "4", "5", "6"},
            () -> String.valueOf(p.getLibraryCols()), v -> p.setLibraryCols(Integer.parseInt(v)), null);
        SettingsKit.toggle(ctx, display, "Compact cards", null, p.isLibCompact(), p::setLibCompact);
        SettingsKit.toggle(ctx, display, "Unread badge", null, p.isShowUnread(), p::setShowUnread);
        SettingsKit.toggle(ctx, display, "Downloaded badge", null, p.isShowDownloaded(), p::setShowDownloaded);

        LinearLayout upd = SettingsKit.section(ctx, c, "Updates");
        SettingsKit.toggle(ctx, upd, "Auto-update library", "Check for new chapters when the app opens", p.isAutoUpdate(), p::setAutoUpdate);
        SettingsKit.choice(ctx, upd, "Update interval", new String[]{"6 hours", "12 hours", "24 hours", "48 hours"},
            new String[]{"6", "12", "24", "48"},
            () -> String.valueOf(p.getUpdateInterval()), v -> p.setUpdateInterval(Integer.parseInt(v)), null);

        LinearLayout content = SettingsKit.section(ctx, c, "Content");
        SettingsKit.toggle(ctx, content, "Show 18+ content", "Adult manga, galleries and sources", p.isShow18Plus(), p::setShow18Plus);
    }
}
CF_EOF_28
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/settings"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/settings/SettingsReaderFragment.java" << 'CF_EOF_29'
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
CF_EOF_29
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/updates"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/updates/RecentsAdapter.java" << 'CF_EOF_30'
package com.fountainpdl.comifountain.ui.updates;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageButton;
import android.widget.ImageView;
import android.widget.TextView;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.ArrayList;
import java.util.List;

/** Shared list adapter for Updates and History: date headers + rows with a cover, two text lines and an action. */
public class RecentsAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {

    public static class Row {
        public String header;                    // non-null = a date header row
        public String mangaId, chapterId, cover, title, chapter, sub;
        public boolean unread, downloaded;
        public int actionIcon;                   // drawable res (0 = hidden)
        public Object tag;
    }

    public interface Listener {
        void onOpen(Row r);
        void onAction(Row r);
    }

    private final List<Row> rows = new ArrayList<>();
    private final Listener listener;
    public RecentsAdapter(Listener l) { listener = l; }

    public void submit(List<Row> list) {
        rows.clear(); if (list != null) rows.addAll(list);
        notifyDataSetChanged();
    }

    @Override public int getItemViewType(int pos) { return rows.get(pos).header != null ? 0 : 1; }
    @Override public int getItemCount() { return rows.size(); }

    @NonNull @Override
    public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup p, int type) {
        LayoutInflater inf = LayoutInflater.from(p.getContext());
        if (type == 0) return new RecyclerView.ViewHolder(inf.inflate(R.layout.item_date_header, p, false)) {};
        return new VH(inf.inflate(R.layout.item_recent, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull RecyclerView.ViewHolder h, int pos) {
        Row r = rows.get(pos);
        if (r.header != null) { ((TextView) h.itemView).setText(r.header); return; }
        VH v = (VH) h;
        v.title.setText(r.title);
        v.chapter.setText(r.chapter);
        v.sub.setText(r.sub == null ? "" : r.sub);
        v.sub.setVisibility(r.sub == null || r.sub.isEmpty() ? View.GONE : View.VISIBLE);
        v.title.setAlpha(1f);
        v.chapter.setAlpha(r.unread ? 1f : 0.6f);
        // unread dot, like Mihon/Kotatsu
        if (r.unread) {
            android.graphics.drawable.Drawable d = androidx.core.content.ContextCompat.getDrawable(v.itemView.getContext(), R.drawable.bg_badge);
            int sz = Math.round(8 * v.itemView.getResources().getDisplayMetrics().density);
            d.setBounds(0, 0, sz, sz);
            v.chapter.setCompoundDrawablesRelative(d, null, null, null);
        } else v.chapter.setCompoundDrawablesRelative(null, null, null, null);
        GlideManager.loadCover(v.itemView.getContext(), r.cover, v.cover);
        if (r.actionIcon != 0) { v.action.setVisibility(View.VISIBLE); v.action.setImageResource(r.actionIcon); }
        else v.action.setVisibility(View.GONE);
        v.itemView.setOnClickListener(x -> listener.onOpen(r));
        v.action.setOnClickListener(x -> listener.onAction(r));
    }

    static class VH extends RecyclerView.ViewHolder {
        ImageView cover; TextView title, chapter, sub; ImageButton action;
        VH(View v) { super(v);
            cover = v.findViewById(R.id.recent_cover); title = v.findViewById(R.id.recent_title);
            chapter = v.findViewById(R.id.recent_chapter); sub = v.findViewById(R.id.recent_sub);
            action = v.findViewById(R.id.recent_action); }
    }
}
CF_EOF_30
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/updates"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/updates/RecentsFragment.java" << 'CF_EOF_31'
package com.fountainpdl.comifountain.ui.updates;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.databinding.FragmentRecentsBinding;
import com.fountainpdl.comifountain.search.LibraryUpdater;
import com.fountainpdl.comifountain.ui.history.HistoryFragment;

/** Bottom-bar "Recents" tab: Updates | History switch above one shared list area. */
public class RecentsFragment extends Fragment {

    private FragmentRecentsBinding b;
    private static boolean showHistory = false;   // remembered while the app runs

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        b = FragmentRecentsBinding.inflate(i, c, false);
        return b.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        b.recentsToggle.check(showHistory ? R.id.recents_btn_history : R.id.recents_btn_updates);
        b.recentsToggle.addOnButtonCheckedListener((g, id, checked) -> {
            if (!checked) return;
            showHistory = id == R.id.recents_btn_history;
            show();
        });
        b.recentsRefresh.setOnClickListener(x -> refresh());
        if (getChildFragmentManager().findFragmentById(R.id.recents_container) == null) show();
        updateStatus();
    }

    private void show() {
        if (b == null) return;
        b.recentsRefresh.setVisibility(showHistory ? View.INVISIBLE : View.VISIBLE);
        getChildFragmentManager().beginTransaction()
            .replace(R.id.recents_container, showHistory ? new HistoryFragment() : new UpdatesFragment())
            .commitAllowingStateLoss();
        updateStatus();
    }

    private void updateStatus() {
        if (b == null) return;
        if (showHistory) { b.recentsStatus.setText(""); return; }
        long last = requireContext().getSharedPreferences("cf_meta", android.content.Context.MODE_PRIVATE).getLong("library_updated_at", 0);
        b.recentsStatus.setText(last == 0 ? "Library not updated yet"
            : "Library last updated: " + android.text.format.DateUtils.getRelativeTimeSpanString(last, System.currentTimeMillis(), android.text.format.DateUtils.MINUTE_IN_MILLIS));
    }

    private void refresh() {
        b.recentsProgress.setVisibility(View.VISIBLE);
        b.recentsProgress.setIndeterminate(true);
        b.recentsRefresh.setEnabled(false);
        new LibraryUpdater(requireContext(), ComiFountainApp.getInstance().getRepository()).runWithProgress((done, total, finished, added) -> {
            if (b == null) return;
            if (!finished) {
                b.recentsProgress.setIndeterminate(false);
                b.recentsProgress.setProgressCompat(total == 0 ? 0 : done * 100 / total, true);
                b.recentsStatus.setText("Updating " + done + " / " + total + "…");
                return;
            }
            b.recentsProgress.setVisibility(View.GONE);
            b.recentsRefresh.setEnabled(true);
            updateStatus();
            com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext().getApplicationContext(),
                added > 0 ? added + " new chapter" + (added == 1 ? "" : "s") : "Library is up to date");
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); b = null; }
}
CF_EOF_31
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/ui/updates"
cat > "app/src/main/java/com/fountainpdl/comifountain/ui/updates/UpdatesFragment.java" << 'CF_EOF_32'
package com.fountainpdl.comifountain.ui.updates;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.UpdateItem;
import com.fountainpdl.comifountain.databinding.FragmentUpdatesBinding;
import com.fountainpdl.comifountain.download.DownloadManager;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import java.text.SimpleDateFormat;
import java.util.*;

/** New chapters across the library, newest first, grouped by day (Mihon-style). */
public class UpdatesFragment extends Fragment {

    private FragmentUpdatesBinding binding;
    private static final SimpleDateFormat DAY = new SimpleDateFormat("dd MMM yyyy", Locale.getDefault());

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentUpdatesBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        AppPreferences prefs = AppPreferences.getInstance(requireContext());
        final Map<String, UpdateItem> byChapter = new HashMap<>();

        RecentsAdapter adapter = new RecentsAdapter(new RecentsAdapter.Listener() {
            @Override public void onOpen(RecentsAdapter.Row r) {
                if (getActivity() instanceof MainActivity)
                    ((MainActivity) getActivity()).pushFragment(ReaderFragment.newInstance(r.mangaId, r.chapterId), "reader");
            }
            @Override public void onAction(RecentsAdapter.Row r) {
                UpdateItem u = byChapter.get(r.chapterId);
                if (u == null) return;
                Chapter ch = u.chapter;
                DownloadManager dm = DownloadManager.getInstance(requireContext());
                if (ch.isDownloaded()) dm.deleteDownload(ch);
                else if (!dm.isDownloading(ch.id)) {
                    final android.content.Context app = requireContext().getApplicationContext();
                    new Thread(() -> dm.enqueue(ch.mangaId, Collections.singletonList(ch), null)).start();
                    com.fountainpdl.comifountain.ui.common.ToastManager.show(app, "Queued " + ch.displayName());
                }
            }
        });
        binding.updatesRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.updatesRecycler.setAdapter(adapter);

        repo.observeRecentUpdates().observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            boolean onlyUnread = prefs.isUpdatesOnlyUnread();
            List<RecentsAdapter.Row> rows = new ArrayList<>();
            byChapter.clear();
            String lastDay = null;
            for (UpdateItem u : list) {
                if (onlyUnread && u.chapter.isRead) continue;
                String day = DAY.format(new Date(u.chapter.date));
                if (!day.equals(lastDay)) {
                    RecentsAdapter.Row h = new RecentsAdapter.Row(); h.header = day; rows.add(h); lastDay = day;
                }
                RecentsAdapter.Row r = new RecentsAdapter.Row();
                r.mangaId = u.chapter.mangaId; r.chapterId = u.chapter.id; r.cover = u.mangaCover;
                r.title = u.mangaTitle; r.chapter = u.chapter.displayName();
                r.unread = !u.chapter.isRead; r.downloaded = u.chapter.isDownloaded();
                r.actionIcon = u.chapter.isDownloaded() ? R.drawable.ic_download_done : R.drawable.ic_download;
                byChapter.put(r.chapterId, u);
                rows.add(r);
            }
            adapter.submit(rows);
            binding.emptyUpdates.setVisibility(rows.isEmpty() ? View.VISIBLE : View.GONE);
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
CF_EOF_32
mkdir -p "app/src/main/java/com/fountainpdl/comifountain/util"
cat > "app/src/main/java/com/fountainpdl/comifountain/util/CrashLog.java" << 'CF_EOF_33'
package com.fountainpdl.comifountain.util;

import android.content.Context;
import java.io.*;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/**
 * Writes the stack trace of an uncaught exception to a file before the process dies, so a crash can be read
 * (Settings > About > Crash log) and shared even though there is no Android Studio / logcat.
 */
public final class CrashLog {
    private CrashLog() {}
    private static final String FILE = "last_crash.txt";

    public static void install(Context ctx) {
        final Context app = ctx.getApplicationContext();
        final Thread.UncaughtExceptionHandler prev = Thread.getDefaultUncaughtExceptionHandler();
        Thread.setDefaultUncaughtExceptionHandler((t, e) -> {
            try {
                StringWriter sw = new StringWriter();
                PrintWriter pw = new PrintWriter(sw);
                pw.println(new SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.US).format(new Date()) + "  thread=" + t.getName());
                pw.println("Android " + android.os.Build.VERSION.RELEASE + " / " + android.os.Build.MODEL);
                e.printStackTrace(pw);
                pw.flush();
                try (FileWriter fw = new FileWriter(new File(app.getFilesDir(), FILE), false)) { fw.write(sw.toString()); }
            } catch (Throwable ignored) { }
            if (prev != null) prev.uncaughtException(t, e);
        });
    }

    public static String read(Context ctx) {
        File f = new File(ctx.getFilesDir(), FILE);
        if (!f.exists()) return null;
        try (BufferedReader r = new BufferedReader(new FileReader(f))) {
            StringBuilder sb = new StringBuilder(); String l;
            while ((l = r.readLine()) != null) sb.append(l).append('\n');
            return sb.toString();
        } catch (IOException e) { return null; }
    }

    public static void clear(Context ctx) { new File(ctx.getFilesDir(), FILE).delete(); }
}
CF_EOF_33
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/bg_badge.xml" << 'CF_EOF_34'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="oval">
    <solid android:color="?attr/colorPrimary"/>
</shape>
CF_EOF_34
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/bg_badge_pill.xml" << 'CF_EOF_35'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <solid android:color="@color/cf_badge_pill"/>
    <corners android:radius="12dp"/>
</shape>
CF_EOF_35
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/bg_badge_pill_accent.xml" << 'CF_EOF_36'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <solid android:color="?attr/colorPrimary"/>
    <corners android:radius="11dp"/>
</shape>
CF_EOF_36
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/bg_reader_pill.xml" << 'CF_EOF_37'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android"
    android:shape="rectangle">
    <solid android:color="@color/cf_scrim_strong"/>
    <corners android:radius="24dp"/>
</shape>
CF_EOF_37
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/bg_search_field.xml" << 'CF_EOF_38'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <solid android:color="?attr/colorSurfaceContainerHigh"/>
    <corners android:radius="28dp"/>
</shape>
CF_EOF_38
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/gradient_bottom.xml" << 'CF_EOF_39'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android">
    <gradient android:type="linear" android:angle="270"
        android:startColor="@color/cf_scrim_clear" android:endColor="@color/cf_scrim_strong"/>
</shape>
CF_EOF_39
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_bug.xml" << 'CF_EOF_40'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M20,8h-2.81c-0.45,-0.78 -1.07,-1.45 -1.82,-1.96L17,4.41 15.59,3l-2.17,2.17C12.96,5.06 12.49,5 12,5c-0.49,0 -0.96,0.06 -1.41,0.17L8.41,3 7,4.41l1.62,1.63C7.88,6.55 7.26,7.22 6.81,8L4,8v2h2.09c-0.05,0.33 -0.09,0.66 -0.09,1v1L4,12v2h2v1c0,0.34 0.04,0.67 0.09,1L4,16v2h2.81c1.04,1.79 2.97,3 5.19,3s4.15,-1.21 5.19,-3L20,18v-2h-2.09c0.05,-0.33 0.09,-0.66 0.09,-1v-1h2v-2h-2v-1c0,-0.34 -0.04,-0.67 -0.09,-1L20,10L20,8zM14,16h-4v-2h4v2zM14,12h-4v-2h4v2z"/>
</vector>
CF_EOF_40
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_close.xml" << 'CF_EOF_41'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M19,6.41L17.59,5 12,10.59 6.41,5 5,6.41 10.59,12 5,17.59 6.41,19 12,13.41 17.59,19 19,17.59 13.41,12z"/>
</vector>
CF_EOF_41
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_cloud_download.xml" << 'CF_EOF_42'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M19.35,10.04C18.67,6.59 15.64,4 12,4 9.11,4 6.6,5.64 5.35,8.04 2.34,8.36 0,10.91 0,14c0,3.31 2.69,6 6,6h13c2.76,0 5,-2.24 5,-5 0,-2.64 -2.05,-4.78 -4.65,-4.96zM17,13l-5,5 -5,-5h3V9h4v4h3z"/>
</vector>
CF_EOF_42
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_download.xml" << 'CF_EOF_43'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M5,20h14v-2H5V20zM19,9h-4V3H9v6H5l7,7L19,9z"/>
</vector>
CF_EOF_43
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_download_done.xml" << 'CF_EOF_44'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="@color/cf_success" android:pathData="M12,12m-10,0a10,10 0,1 1,20 0a10,10 0,1 1,-20 0"/>
    <path android:fillColor="@color/cf_on_scrim" android:pathData="M10,16.4l-3.7,-3.7l1.4,-1.4l2.3,2.3l5.3,-5.3l1.4,1.4z"/>
</vector>
CF_EOF_44
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_download_error.xml" << 'CF_EOF_45'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="@color/cf_error" android:pathData="M12,12m-10,0a10,10 0,1 1,20 0a10,10 0,1 1,-20 0"/>
    <path android:fillColor="@color/cf_on_scrim" android:pathData="M11,7h2v7h-2zM11,15.5h2v2h-2z"/>
</vector>
CF_EOF_45
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_history.xml" << 'CF_EOF_46'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M13,3c-4.97,0 -9,4.03 -9,9L1,12l3.89,3.89 0.07,0.14L9,12L6,12c0,-3.87 3.13,-7 7,-7s7,3.13 7,7 -3.13,7 -7,7c-1.93,0 -3.68,-0.79 -4.94,-2.06l-1.42,1.42C8.27,19.99 10.51,21 13,21c4.97,0 9,-4.03 9,-9s-4.03,-9 -9,-9zM12,8v5l4.28,2.54 0.72,-1.21 -3.5,-2.08L13.5,8L12,8z"/>
</vector>
CF_EOF_46
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_info.xml" << 'CF_EOF_47'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M12,2C6.48,2 2,6.48 2,12s4.48,10 10,10 10,-4.48 10,-10S17.52,2 12,2zM13,17h-2v-6h2v6zM13,9h-2L11,7h2v2z"/>
</vector>
CF_EOF_47
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_launcher_background.xml" << 'CF_EOF_48'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <solid android:color="@color/cf_splash_bg"/>
</shape>
CF_EOF_48
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_manga_placeholder.xml" << 'CF_EOF_49'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="120dp" android:height="180dp" android:viewportWidth="120" android:viewportHeight="180">
    <path android:fillColor="?attr/colorSurfaceVariant" android:pathData="M0,0L120,0L120,180L0,180Z"/>
    <path android:fillColor="?attr/colorOutline" android:pathData="M45,70L75,70L75,110L45,110Z"/>
</vector>
CF_EOF_49
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_notification.xml" << 'CF_EOF_50'
<?xml version="1.0" encoding="utf-8"?>
<!-- Monochrome status-bar icon: crown over open book -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="@color/cf_on_scrim" android:pathData="M3,8l3.5,3L12,4l5.5,7L21,8l-1.5,7h-15z"/>
    <path android:fillColor="@color/cf_on_scrim" android:pathData="M4,17h16v2H4z"/>
</vector>
CF_EOF_50
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_palette.xml" << 'CF_EOF_51'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M12,3c-4.97,0 -9,4.03 -9,9s4.03,9 9,9c0.83,0 1.5,-0.67 1.5,-1.5 0,-0.39 -0.15,-0.74 -0.39,-1.01 -0.23,-0.26 -0.38,-0.61 -0.38,-0.99 0,-0.83 0.67,-1.5 1.5,-1.5L16,16c2.76,0 5,-2.24 5,-5 0,-4.42 -4.03,-8 -9,-8zM6.5,12c-0.83,0 -1.5,-0.67 -1.5,-1.5S5.67,9 6.5,9 8,9.67 8,10.5 7.33,12 6.5,12zM9.5,8C8.67,8 8,7.33 8,6.5S8.67,5 9.5,5s1.5,0.67 1.5,1.5S10.33,8 9.5,8zM14.5,8c-0.83,0 -1.5,-0.67 -1.5,-1.5S13.67,5 14.5,5s1.5,0.67 1.5,1.5S15.33,8 14.5,8zM17.5,12c-0.83,0 -1.5,-0.67 -1.5,-1.5S16.67,9 17.5,9s1.5,0.67 1.5,1.5 -0.67,1.5 -1.5,1.5z"/>
</vector>
CF_EOF_51
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_reader.xml" << 'CF_EOF_52'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M21,5c-1.11,-0.35 -2.33,-0.5 -3.5,-0.5 -1.95,0 -4.05,0.4 -5.5,1.5 -1.45,-1.1 -3.55,-1.5 -5.5,-1.5S2.45,4.9 1,6v14.65c0,0.25 0.25,0.5 0.5,0.5 0.1,0 0.15,-0.05 0.25,-0.05C3.1,20.45 5.05,20 6.5,20c1.95,0 4.05,0.4 5.5,1.5 1.35,-0.85 3.8,-1.5 5.5,-1.5 1.65,0 3.35,0.3 4.75,1.05 0.1,0.05 0.15,0.05 0.25,0.05 0.25,0 0.5,-0.25 0.5,-0.5V6c-0.6,-0.45 -1.25,-0.75 -2,-1zM21,18.5c-1.1,-0.35 -2.3,-0.5 -3.5,-0.5 -1.7,0 -4.15,0.65 -5.5,1.5V8c1.35,-0.85 3.8,-1.5 5.5,-1.5 1.2,0 2.4,0.15 3.5,0.5v11.5z"/>
</vector>
CF_EOF_52
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_storage.xml" << 'CF_EOF_53'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M2,20h20v-4L2,16v4zM4,17h2v2L4,19v-2zM2,4v4h20L22,4L2,4zM6,7L4,7L4,5h2v2zM2,14h20v-4L2,10v4zM4,11h2v2L4,13v-2z"/>
</vector>
CF_EOF_53
mkdir -p "app/src/main/res/drawable"
cat > "app/src/main/res/drawable/ic_tune.xml" << 'CF_EOF_54'
<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="?attr/colorOnSurface" android:pathData="M3,17v2h6v-2L3,17zM3,5v2h10L13,5L3,5zM13,21v-2h8v-2h-8v-2h-2v6h2zM7,9v2L3,11v2h4v2h2L9,9L7,9zM21,13v-2L11,11v2h10zM15,9h2L17,7h4L21,5h-4L17,3h-2v6z"/>
</vector>
CF_EOF_54
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_downloads.xml" << 'CF_EOF_55'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">
    <LinearLayout android:layout_width="match_parent" android:layout_height="56dp"
        android:orientation="horizontal" android:gravity="center_vertical" android:paddingHorizontal="8dp">
        <ImageButton android:id="@+id/dl_back" android:layout_width="40dp" android:layout_height="40dp"
            android:src="@drawable/ic_back" android:tint="?android:attr/textColorPrimary"
            android:background="?attr/selectableItemBackgroundBorderless" android:contentDescription="Back"/>
        <TextView android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="Downloads" android:textSize="20sp" android:textStyle="bold" android:paddingStart="8dp"/>
        <Button android:id="@+id/dl_clear" android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="Clear finished" style="@style/Widget.Material3.Button.TextButton"/>
    </LinearLayout>
    <com.google.android.material.tabs.TabLayout android:id="@+id/dl_tabs"
        android:layout_width="match_parent" android:layout_height="wrap_content" app:tabMode="fixed"
        app:tabIndicatorColor="?attr/colorPrimary" app:tabSelectedTextColor="?attr/colorPrimary"/>
    <FrameLayout android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1">
        <androidx.recyclerview.widget.RecyclerView android:id="@+id/dl_recycler"
            android:layout_width="match_parent" android:layout_height="match_parent"/>
        <com.fountainpdl.comifountain.ui.common.EmptyStateView android:id="@+id/dl_empty" android:tag="icon"
            android:layout_width="match_parent" android:layout_height="wrap_content" android:layout_gravity="center"/>
    </FrameLayout>
</LinearLayout>
CF_EOF_55
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_history.xml" << 'CF_EOF_56'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent">
    <androidx.recyclerview.widget.RecyclerView android:id="@+id/history_recycler"
        android:layout_width="match_parent" android:layout_height="match_parent"/>
    <com.fountainpdl.comifountain.ui.common.EmptyStateView android:id="@+id/history_empty"
        android:tag="logo" android:text="Nothing read yet.\nChapters you open show up here."
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="center" android:visibility="gone"/>
    <Button android:id="@+id/clear_history_btn" style="@style/Widget.Material3.Button.TonalButton"
        android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:layout_gravity="bottom|end" android:layout_margin="16dp" android:text="Clear history"/>
</FrameLayout>
CF_EOF_56
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_library.xml" << 'CF_EOF_57'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <!-- Header -->
    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
        android:orientation="horizontal" android:gravity="center_vertical"
        android:padding="12dp">
        <ImageView android:layout_width="44dp" android:layout_height="32dp"
            android:src="@drawable/cf_logo" android:contentDescription="ComiFountain"/>
        <TextView android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:text="Library" android:paddingStart="8dp"
            android:textSize="24sp" android:textStyle="bold" android:textColor="?attr/colorOnSurface"/>
        <ImageButton android:id="@+id/downloads_btn"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_download"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Downloads"/>
        <ImageButton android:id="@+id/toggle_list"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_updates"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="List view"/>
        <ImageButton android:id="@+id/toggle_grid"
            android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/ic_library"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Grid view"
            android:layout_marginStart="4dp"/>
    </LinearLayout>

    <com.google.android.material.tabs.TabLayout
        android:id="@+id/library_tabs"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        app:tabMode="fixed" app:tabIndicatorColor="?attr/colorPrimary" app:tabSelectedTextColor="?attr/colorPrimary"/>

    <!-- Search -->
    <EditText android:id="@+id/search_library"
        android:layout_width="match_parent" android:layout_height="48dp"
        android:layout_marginHorizontal="12dp" android:layout_marginBottom="8dp"
        android:hint="Search library…" android:paddingHorizontal="12dp"
        android:background="@drawable/bg_search_field"
        android:imeOptions="actionSearch" android:singleLine="true"/>

    <!-- Count + category label -->
    <TextView android:id="@+id/library_count"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:paddingHorizontal="16dp" android:paddingBottom="4dp"
        android:textSize="12sp" android:alpha="0.6"/>

    <!-- List -->
    <androidx.swiperefreshlayout.widget.SwipeRefreshLayout
        android:id="@+id/swipe_refresh"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1">
        <androidx.recyclerview.widget.RecyclerView
            android:id="@+id/library_recycler"
            android:layout_width="match_parent" android:layout_height="match_parent"
            android:padding="8dp" android:clipToPadding="false"/>
    </androidx.swiperefreshlayout.widget.SwipeRefreshLayout>

    <com.fountainpdl.comifountain.ui.common.EmptyStateView android:id="@+id/empty_state"
        android:tag="logo" android:text="Your library is empty.
Search a title and tap Add to Library."
        android:layout_width="match_parent" android:layout_height="wrap_content" android:visibility="gone"/>

</LinearLayout>
CF_EOF_57
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_manga_detail.xml" << 'CF_EOF_58'
<?xml version="1.0" encoding="utf-8"?>
<androidx.constraintlayout.widget.ConstraintLayout
    xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="?android:attr/colorBackground">

    <LinearLayout android:id="@+id/detail_top_bar"
        android:layout_width="0dp" android:layout_height="56dp"
        android:orientation="horizontal" android:gravity="center_vertical"
        android:background="?attr/colorSurface"
        app:layout_constraintTop_toTopOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent">

        <ImageButton android:id="@+id/detail_back_btn"
            android:layout_width="48dp" android:layout_height="48dp"
            android:src="@drawable/ic_back"
            android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Back"/>

        <TextView android:id="@+id/detail_title"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:textSize="18sp" android:textStyle="bold"
            android:singleLine="true" android:ellipsize="end" android:paddingEnd="8dp"/>

    </LinearLayout>

    <ProgressBar android:id="@+id/detail_progress"
        android:layout_width="match_parent" android:layout_height="4dp"
        android:indeterminate="true" android:visibility="gone"
        style="@style/Widget.Material3.LinearProgressIndicator"
        app:layout_constraintTop_toBottomOf="@id/detail_top_bar"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent"/>

    <androidx.core.widget.NestedScrollView
        android:layout_width="0dp" android:layout_height="0dp"
        app:layout_constraintTop_toBottomOf="@id/detail_progress"
        app:layout_constraintBottom_toBottomOf="parent"
        app:layout_constraintStart_toStartOf="parent"
        app:layout_constraintEnd_toEndOf="parent">

        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="vertical">

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:padding="16dp">

                <ImageView android:id="@+id/detail_cover"
                    android:layout_width="120dp" android:layout_height="180dp"
                    android:scaleType="centerCrop" android:background="?attr/colorSurfaceVariant"/>

                <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
                    android:layout_weight="1" android:orientation="vertical" android:paddingStart="16dp">

                    <TextView android:id="@+id/detail_author"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:textSize="14sp" android:alpha="0.7"/>

                    <TextView android:id="@+id/detail_status"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:textSize="13sp" android:paddingTop="4dp"/>

                    <Button android:id="@+id/library_btn"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:layout_marginTop="12dp" android:text="Add to Library"
                        style="@style/Widget.Material3.Button.OutlinedButton"/>

                    <Button android:id="@+id/download_menu_btn"
                        android:layout_width="match_parent" android:layout_height="wrap_content"
                        android:layout_marginTop="6dp" android:text="Download…"
                        style="@style/Widget.Material3.Button.TonalButton"/>

                </LinearLayout>
            </LinearLayout>

            <TextView android:id="@+id/detail_description"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:paddingHorizontal="16dp" android:paddingBottom="8dp"
                android:textSize="14sp" android:alpha="0.85" android:maxLines="4" android:ellipsize="end"/>

            <Button android:id="@+id/continue_btn"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:layout_marginHorizontal="16dp" android:text="Start reading"/>

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:gravity="center_vertical"
                android:paddingHorizontal="12dp" android:paddingTop="8dp">
                <Button android:id="@+id/source_btn"
                    android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
                    android:text="Source: Auto" android:singleLine="true"
                    style="@style/Widget.Material3.Button.TonalButton"/>
                <Button android:id="@+id/more_sources_btn"
                    android:layout_width="wrap_content" android:layout_height="wrap_content"
                    android:text="Find more" style="@style/Widget.Material3.Button.TextButton"/>
            </LinearLayout>

            <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
                android:orientation="horizontal" android:gravity="center_vertical"
                android:paddingHorizontal="16dp" android:paddingVertical="8dp">
                <TextView android:id="@+id/chapter_count"
                    android:layout_width="0dp" android:layout_height="wrap_content"
                    android:layout_weight="1" android:textStyle="bold"/>
            </LinearLayout>

            <androidx.recyclerview.widget.RecyclerView android:id="@+id/chapter_recycler"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:nestedScrollingEnabled="false"/>

        <TextView
            android:id="@+id/empty_chapters"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="No chapters found"
            android:gravity="center"
            android:padding="24dp"
            android:visibility="gone"
            android:alpha="0.6"/>

        </LinearLayout>
    </androidx.core.widget.NestedScrollView>

</androidx.constraintlayout.widget.ConstraintLayout>
CF_EOF_58
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_reader.xml" << 'CF_EOF_59'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:background="#000">

    <androidx.viewpager2.widget.ViewPager2
        android:id="@+id/reader_pager"
        android:layout_width="match_parent" android:layout_height="match_parent"/>

    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/webtoon_recycler"
        android:layout_width="match_parent" android:layout_height="match_parent"
        android:visibility="gone"/>

    <ProgressBar android:id="@+id/reader_progress"
        android:layout_width="wrap_content" android:layout_height="wrap_content"
        android:layout_gravity="center" android:visibility="gone"/>

    <!-- TOP BAR -->
    <LinearLayout android:id="@+id/reader_top_bar"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="top" android:orientation="horizontal"
        android:gravity="center_vertical"
        android:paddingHorizontal="12dp" android:paddingTop="12dp"
        android:paddingBottom="8dp" android:visibility="gone">

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_back_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:src="@drawable/ic_back"
            app:fabSize="mini" app:backgroundTint="@color/cf_scrim_strong" app:tint="@color/cf_on_scrim"
            android:contentDescription="Back"/>

        <!-- Tappable chapter pill -->
        <LinearLayout android:id="@+id/reader_chapter_pill"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:layout_marginHorizontal="8dp"
            android:orientation="vertical" android:gravity="center"
            android:background="@drawable/bg_reader_pill"
            android:paddingHorizontal="14dp" android:paddingVertical="8dp"
            android:clickable="true" android:focusable="true">
            <TextView android:id="@+id/reader_chapter_title"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:text="Chapter" android:textColor="@color/cf_on_scrim"
                android:textSize="14sp" android:textStyle="bold"
                android:gravity="center" android:singleLine="true" android:ellipsize="end"/>
            <TextView android:id="@+id/reader_chapter_subtitle"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:text="Page 1 of 1" android:textColor="@color/cf_on_scrim_dim"
                android:textSize="11sp" android:gravity="center"/>
        </LinearLayout>

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_source_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:layout_marginEnd="8dp"
            android:src="@drawable/ic_sources"
            app:fabSize="mini" app:backgroundTint="@color/cf_scrim_strong" app:tint="@color/cf_on_scrim"
            android:contentDescription="Choose source"/>

        <com.google.android.material.floatingactionbutton.FloatingActionButton
            android:id="@+id/reader_settings_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:src="@drawable/ic_settings"
            app:fabSize="mini" app:backgroundTint="@color/cf_scrim_strong" app:tint="@color/cf_on_scrim"
            android:contentDescription="Settings"/>

    </LinearLayout>

    <!-- BOTTOM BAR -->
    <LinearLayout android:id="@+id/reader_bottom_bar"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="bottom" android:orientation="horizontal"
        android:gravity="center_vertical" android:background="@color/cf_scrim_strong"
        android:paddingHorizontal="12dp" android:paddingVertical="10dp"
        android:visibility="gone">

        <TextView android:id="@+id/reader_prev_chapter"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="‹‹" android:textColor="@color/cf_on_scrim" android:textSize="20sp"
            android:padding="8dp" android:clickable="true" android:focusable="true"
            android:contentDescription="Previous chapter"/>

        <TextView android:id="@+id/page_indicator"
            android:layout_width="52dp" android:layout_height="wrap_content"
            android:textColor="@color/cf_on_scrim" android:textSize="12sp" android:gravity="center"/>

        <com.google.android.material.slider.Slider
            android:id="@+id/page_slider"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:layout_weight="1" android:valueFrom="0" android:valueTo="1"
            android:stepSize="1" app:thumbColor="?attr/colorPrimary"
            app:trackColorActive="?attr/colorPrimary"/>

        <TextView android:id="@+id/reader_next_chapter"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="››" android:textColor="@color/cf_on_scrim" android:textSize="20sp"
            android:padding="8dp" android:clickable="true" android:focusable="true"
            android:contentDescription="Next chapter"/>

    </LinearLayout>
</FrameLayout>
CF_EOF_59
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_recents.xml" << 'CF_EOF_60'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <LinearLayout android:layout_width="match_parent" android:layout_height="64dp"
        android:orientation="horizontal" android:gravity="center_vertical" android:paddingHorizontal="16dp">
        <ImageView android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/cf_icon" android:contentDescription="ComiFountain"/>
        <TextView android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="Recents" android:textSize="22sp" android:textStyle="bold"
            android:paddingStart="12dp" android:textColor="?attr/colorOnSurface"/>
        <ImageButton android:id="@+id/recents_refresh" android:layout_width="44dp" android:layout_height="44dp"
            android:src="@drawable/ic_updates" android:background="?attr/selectableItemBackgroundBorderless"
            android:contentDescription="Update library"/>
    </LinearLayout>

    <com.google.android.material.button.MaterialButtonToggleGroup
        android:id="@+id/recents_toggle"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_marginHorizontal="16dp"
        app:singleSelection="true" app:selectionRequired="true">
        <Button android:id="@+id/recents_btn_updates" style="?attr/materialButtonOutlinedStyle"
            android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="Updates"/>
        <Button android:id="@+id/recents_btn_history" style="?attr/materialButtonOutlinedStyle"
            android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            android:text="History"/>
    </com.google.android.material.button.MaterialButtonToggleGroup>

    <com.google.android.material.progressindicator.LinearProgressIndicator
        android:id="@+id/recents_progress" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_marginTop="8dp" android:visibility="gone" android:max="100"/>

    <TextView android:id="@+id/recents_status" android:layout_width="match_parent" android:layout_height="wrap_content"
        android:paddingHorizontal="16dp" android:paddingTop="10dp" android:paddingBottom="2dp"
        android:textSize="12sp" android:textColor="?attr/colorOnSurfaceVariant"/>

    <FrameLayout android:id="@+id/recents_container"
        android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1"/>
</LinearLayout>
CF_EOF_60
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_search.xml" << 'CF_EOF_61'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android" xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
        android:orientation="horizontal" android:gravity="center_vertical" android:padding="8dp">
        <ImageView android:layout_width="36dp" android:layout_height="36dp"
            android:src="@drawable/cf_icon" android:contentDescription="ComiFountain"/>
        <androidx.appcompat.widget.SearchView
            android:id="@+id/search_view"
            android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
            app:queryHint="Search every source at once" xmlns:app="http://schemas.android.com/apk/res-auto"
            app:iconifiedByDefault="false"/>
    </LinearLayout>

    <HorizontalScrollView android:layout_width="match_parent" android:layout_height="wrap_content"
        android:scrollbars="none">
        <com.google.android.material.chip.ChipGroup
            android:id="@+id/type_chips"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:paddingHorizontal="8dp" app:singleSelection="true" app:selectionRequired="true"
            xmlns:app="http://schemas.android.com/apk/res-auto">
            <com.google.android.material.chip.Chip android:id="@+id/chip_all" style="@style/Widget.Material3.Chip.Filter"
                android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="All" android:checked="true"/>
            <com.google.android.material.chip.Chip android:id="@+id/chip_manga" style="@style/Widget.Material3.Chip.Filter"
                android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Manga"/>
            <com.google.android.material.chip.Chip android:id="@+id/chip_gallery" style="@style/Widget.Material3.Chip.Filter"
                android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Galleries" android:visibility="gone"/>
            <com.google.android.material.chip.Chip android:id="@+id/chip_novel" style="@style/Widget.Material3.Chip.Filter"
                android:layout_width="wrap_content" android:layout_height="wrap_content" android:text="Novels"/>
        </com.google.android.material.chip.ChipGroup>
    </HorizontalScrollView>

    <ProgressBar android:id="@+id/progress_bar"
        android:layout_width="match_parent" android:layout_height="4dp"
        android:indeterminate="true" android:visibility="gone"
        style="@style/Widget.Material3.LinearProgressIndicator"/>

    <TextView android:id="@+id/status_line"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:paddingHorizontal="12dp" android:paddingVertical="4dp"
        android:textSize="12sp" android:alpha="0.6"/>

    <androidx.recyclerview.widget.RecyclerView
        android:id="@+id/search_recycler"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1" android:padding="8dp" android:clipToPadding="false"/>

    <com.fountainpdl.comifountain.ui.common.EmptyStateView android:id="@+id/empty_search"
        android:tag="icon" android:text="No results found"
        android:layout_width="match_parent" android:layout_height="wrap_content" android:visibility="gone"/>
</LinearLayout>
CF_EOF_61
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_sources.xml" << 'CF_EOF_62'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent"
    android:orientation="vertical" android:background="?android:attr/colorBackground">

    <!-- Tab bar -->
    <LinearLayout android:layout_width="match_parent" android:layout_height="52dp"
        android:orientation="horizontal" android:background="?attr/colorSurface">
        <TextView android:id="@+id/tab_browse"
            android:layout_width="0dp" android:layout_height="match_parent"
            android:layout_weight="1" android:text="Browse" android:gravity="center"
            android:textStyle="bold" android:background="?attr/selectableItemBackground"/>
        <TextView android:id="@+id/tab_extensions"
            android:layout_width="0dp" android:layout_height="match_parent"
            android:layout_weight="1" android:text="Extensions" android:gravity="center"
            android:textStyle="bold" android:background="?attr/selectableItemBackground"/>
        <TextView android:id="@+id/tab_migration"
            android:layout_width="0dp" android:layout_height="match_parent"
            android:layout_weight="1" android:text="Migrate" android:gravity="center"
            android:textStyle="bold" android:background="?attr/selectableItemBackground"/>
    </LinearLayout>

    <!-- Browse panel -->
    <LinearLayout android:id="@+id/browse_panel_container"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1" android:orientation="vertical">
        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="horizontal" android:gravity="center_vertical" android:padding="8dp">
            <ImageView android:layout_width="56dp" android:layout_height="40dp"
                android:src="@drawable/cf_logo" android:contentDescription="ComiFountain"/>
            <Button android:id="@+id/manage_sources_btn"
                android:layout_width="wrap_content" android:layout_height="wrap_content"
                android:layout_marginStart="8dp" android:text="Manage sources"
                style="@style/Widget.Material3.Button.TonalButton"/>
            <Button android:id="@+id/pick_folder_btn"
                android:layout_width="wrap_content" android:layout_height="wrap_content"
                android:layout_marginStart="8dp" android:text="📁 Local"
                style="@style/Widget.Material3.Button.OutlinedButton"/>
        </LinearLayout>
        <androidx.recyclerview.widget.RecyclerView android:id="@+id/browse_recycler"
            android:layout_width="match_parent" android:layout_height="0dp"
            android:layout_weight="1" android:padding="8dp" android:clipToPadding="false"/>
    </LinearLayout>

    <!-- Extensions panel -->
    <LinearLayout android:id="@+id/extensions_panel_container"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1" android:orientation="vertical" android:visibility="gone">

        <!-- 3 action buttons -->
        <LinearLayout android:layout_width="match_parent" android:layout_height="wrap_content"
            android:orientation="horizontal" android:padding="12dp">
            <Button android:id="@+id/add_url_source_btn"
                android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:layout_marginEnd="6dp"
                android:text="＋ URL" style="@style/Widget.Material3.Button.OutlinedButton"/>
            <Button android:id="@+id/add_repo_btn"
                android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1" android:layout_marginEnd="6dp"
                android:text="＋ Repo" style="@style/Widget.Material3.Button.OutlinedButton"/>
            <Button android:id="@+id/view_repos_btn"
                android:layout_width="0dp" android:layout_height="wrap_content"
                android:layout_weight="1"
                android:text="Repos" style="@style/Widget.Material3.Button.TextButton"/>
        </LinearLayout>

        <TextView android:layout_width="match_parent" android:layout_height="wrap_content"
            android:text="Installed" android:textStyle="bold"
            android:paddingHorizontal="16dp" android:paddingBottom="4dp"
            android:textColor="?attr/colorPrimary" android:textSize="12sp"/>

        <androidx.recyclerview.widget.RecyclerView android:id="@+id/extensions_recycler"
            android:layout_width="match_parent" android:layout_height="0dp"
            android:layout_weight="1" android:padding="8dp" android:clipToPadding="false"/>
    </LinearLayout>

    <!-- Migration panel -->
    <LinearLayout android:id="@+id/migration_panel_container"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1" android:orientation="vertical"
        android:gravity="center" android:padding="24dp" android:visibility="gone">
        <TextView android:id="@+id/migration_info"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textAlignment="center" android:alpha="0.7" android:paddingBottom="16dp"/>
        <Button android:id="@+id/start_migration_btn"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:text="Start Migration" style="@style/Widget.Material3.Button"/>
    </LinearLayout>

</LinearLayout>
CF_EOF_62
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/fragment_updates.xml" << 'CF_EOF_63'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="match_parent">
    <androidx.recyclerview.widget.RecyclerView android:id="@+id/updates_recycler"
        android:layout_width="match_parent" android:layout_height="match_parent"/>
    <com.fountainpdl.comifountain.ui.common.EmptyStateView android:id="@+id/empty_updates"
        android:tag="icon" android:text="No new chapters yet.\nPull the refresh button to check your library."
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="center" android:visibility="gone"/>
</FrameLayout>
CF_EOF_63
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/item_date_header.xml" << 'CF_EOF_64'
<?xml version="1.0" encoding="utf-8"?>
<TextView xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:paddingHorizontal="16dp" android:paddingTop="16dp" android:paddingBottom="4dp"
    android:textSize="13sp" android:textStyle="bold" android:textColor="?attr/colorPrimary"/>
CF_EOF_64
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/item_manga_card.xml" << 'CF_EOF_65'
<?xml version="1.0" encoding="utf-8"?>
<com.google.android.material.card.MaterialCardView
    xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:layout_margin="4dp" app:cardCornerRadius="12dp" app:cardElevation="0dp"
    app:strokeWidth="0dp" app:cardBackgroundColor="?attr/colorSurfaceContainerHigh">

    <androidx.constraintlayout.widget.ConstraintLayout
        android:layout_width="match_parent" android:layout_height="wrap_content">

        <ImageView android:id="@+id/manga_cover"
            android:layout_width="0dp" android:layout_height="0dp"
            android:scaleType="centerCrop" android:background="?attr/colorSurfaceVariant"
            app:layout_constraintDimensionRatio="2:3"
            app:layout_constraintTop_toTopOf="parent" app:layout_constraintStart_toStartOf="parent"
            app:layout_constraintEnd_toEndOf="parent"/>

        <LinearLayout android:id="@+id/manga_title_bar"
            android:layout_width="0dp" android:layout_height="wrap_content"
            android:minHeight="56dp" android:gravity="bottom"
            android:background="@drawable/gradient_bottom" android:padding="8dp"
            app:layout_constraintBottom_toBottomOf="@id/manga_cover"
            app:layout_constraintStart_toStartOf="parent" app:layout_constraintEnd_toEndOf="parent">
            <TextView android:id="@+id/manga_title"
                android:layout_width="match_parent" android:layout_height="wrap_content"
                android:textColor="@color/cf_on_scrim" android:textSize="13sp" android:textStyle="bold"
                android:maxLines="2" android:ellipsize="end"/>
        </LinearLayout>

        <TextView android:id="@+id/manga_unread_badge"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:minWidth="22dp" android:minHeight="22dp" android:gravity="center"
            android:layout_margin="6dp" android:paddingHorizontal="6dp"
            android:background="@drawable/bg_badge_pill_accent"
            android:textColor="?attr/colorOnPrimary" android:textSize="11sp" android:textStyle="bold"
            android:visibility="gone"
            app:layout_constraintTop_toTopOf="parent" app:layout_constraintStart_toStartOf="parent"/>

        <TextView android:id="@+id/manga_source_badge"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:layout_margin="6dp" android:paddingHorizontal="7dp" android:paddingVertical="2dp"
            android:background="@drawable/bg_badge_pill"
            android:textColor="@color/cf_on_scrim" android:textSize="10sp" android:textStyle="bold"
            android:visibility="gone"
            app:layout_constraintTop_toTopOf="parent" app:layout_constraintEnd_toEndOf="parent"/>

        <TextView android:id="@+id/manga_type_badge"
            android:layout_width="wrap_content" android:layout_height="wrap_content"
            android:layout_margin="6dp" android:paddingHorizontal="7dp" android:paddingVertical="2dp"
            android:background="@drawable/bg_badge_pill"
            android:textColor="@color/cf_on_scrim" android:textSize="10sp"
            android:visibility="gone"
            app:layout_constraintTop_toTopOf="parent" app:layout_constraintEnd_toEndOf="parent"
            android:layout_marginTop="30dp"/>
    </androidx.constraintlayout.widget.ConstraintLayout>
</com.google.android.material.card.MaterialCardView>
CF_EOF_65
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/item_manga_compact.xml" << 'CF_EOF_66'
<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:layout_margin="4dp">

    <ImageView android:id="@+id/manga_cover"
        android:layout_width="match_parent" android:layout_height="140dp"
        android:scaleType="centerCrop" android:background="?attr/colorSurfaceVariant"/>

    <TextView android:id="@+id/manga_unread_badge"
        android:layout_width="24dp" android:layout_height="24dp"
        android:layout_gravity="top|end" android:layout_margin="3dp"
        android:background="@drawable/bg_badge" android:gravity="center"
        android:textColor="@color/cf_on_scrim" android:textSize="10sp"
        android:visibility="gone"/>

    <TextView android:id="@+id/manga_title"
        android:layout_width="match_parent" android:layout_height="wrap_content"
        android:layout_gravity="bottom" android:background="@drawable/gradient_bottom"
        android:padding="6dp" android:textColor="@color/cf_on_scrim"
        android:textSize="11sp" android:maxLines="1" android:ellipsize="end"/>

    <!-- Hidden — not shown in compact -->
    <TextView android:id="@+id/manga_source" android:layout_width="0dp"
        android:layout_height="0dp" android:visibility="gone"/>
    <TextView android:id="@+id/manga_status" android:layout_width="0dp"
        android:layout_height="0dp" android:visibility="gone"/>

</FrameLayout>
CF_EOF_66
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/item_manga_list.xml" << 'CF_EOF_67'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent" android:layout_height="80dp"
    android:orientation="horizontal" android:gravity="center_vertical"
    android:paddingHorizontal="12dp" android:paddingVertical="8dp"
    android:background="?attr/selectableItemBackground">

    <ImageView android:id="@+id/manga_cover"
        android:layout_width="48dp" android:layout_height="64dp"
        android:scaleType="centerCrop" android:background="?attr/colorSurfaceVariant"/>

    <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content"
        android:layout_weight="1" android:orientation="vertical" android:paddingStart="12dp">
        <TextView android:id="@+id/manga_title"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="15sp" android:textStyle="bold"
            android:maxLines="1" android:ellipsize="end"/>
        <TextView android:id="@+id/manga_source"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:alpha="0.6"/>
        <TextView android:id="@+id/manga_status"
            android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:alpha="0.5"/>
    </LinearLayout>

    <TextView android:id="@+id/manga_unread_badge"
        android:layout_width="28dp" android:layout_height="28dp"
        android:background="@drawable/bg_badge" android:gravity="center"
        android:textColor="@color/cf_on_scrim" android:textSize="11sp" android:textStyle="bold"
        android:visibility="gone"/>

</LinearLayout>
CF_EOF_67
mkdir -p "app/src/main/res/layout"
cat > "app/src/main/res/layout/item_recent.xml" << 'CF_EOF_68'
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent" android:layout_height="wrap_content"
    android:orientation="horizontal" android:gravity="center_vertical"
    android:paddingHorizontal="16dp" android:paddingVertical="8dp"
    android:background="?attr/selectableItemBackground">
    <com.google.android.material.imageview.ShapeableImageView android:id="@+id/recent_cover"
        android:layout_width="48dp" android:layout_height="68dp" android:scaleType="centerCrop"
        android:background="?attr/colorSurfaceVariant"
        app:shapeAppearanceOverlay="@style/ShapeAppearance.Material3.Corner.Small"/>
    <LinearLayout android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1"
        android:orientation="vertical" android:paddingStart="14dp" android:paddingEnd="8dp">
        <TextView android:id="@+id/recent_title" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="15sp" android:textStyle="bold" android:maxLines="1" android:ellipsize="end"
            android:textColor="?attr/colorOnSurface"/>
        <TextView android:id="@+id/recent_chapter" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="13sp" android:maxLines="1" android:ellipsize="end"
            android:drawablePadding="6dp" android:textColor="?attr/colorOnSurfaceVariant"/>
        <TextView android:id="@+id/recent_sub" android:layout_width="match_parent" android:layout_height="wrap_content"
            android:textSize="12sp" android:textColor="?attr/colorOnSurfaceVariant" android:alpha="0.8"/>
    </LinearLayout>
    <ImageButton android:id="@+id/recent_action" android:layout_width="44dp" android:layout_height="44dp"
        android:background="?attr/selectableItemBackgroundBorderless" android:contentDescription="Action"
        android:src="@drawable/ic_download"/>
</LinearLayout>
CF_EOF_68
mkdir -p "app/src/main/res/menu"
cat > "app/src/main/res/menu/bottom_nav_menu.xml" << 'CF_EOF_69'
<?xml version="1.0" encoding="utf-8"?>
<menu xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:id="@+id/nav_library"  android:icon="@drawable/ic_library"  android:title="Library"/>
    <item android:id="@+id/nav_updates"  android:icon="@drawable/ic_history"  android:title="Recents"/>
    <item android:id="@+id/nav_search"   android:icon="@drawable/ic_search"   android:title="Search"/>
    <item android:id="@+id/nav_sources"  android:icon="@drawable/ic_sources"  android:title="Sources"/>
    <item android:id="@+id/nav_settings" android:icon="@drawable/ic_settings" android:title="Settings"/>
</menu>
CF_EOF_69
mkdir -p "app/src/main/res/values-night"
cat > "app/src/main/res/values-night/colors.xml" << 'CF_EOF_70'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="cf_purple_container">#5A1FA3</color>
    <color name="cf_purple_on_container">#F0DBFF</color>
    <color name="cf_red_container">#93000F</color>
    <color name="cf_red_on_container">#FFDAD6</color>
    <color name="cf_blue_container">#1B4CB8</color>
    <color name="cf_blue_on_container">#D9E2FF</color>
    <color name="cf_teal_container">#005048</color>
    <color name="cf_teal_on_container">#B2F2EA</color>
    <color name="cf_green_container">#1D5E28</color>
    <color name="cf_green_on_container">#C4F0C6</color>
    <color name="cf_orange_container">#8A4500</color>
    <color name="cf_orange_on_container">#FFDCC0</color>
    <color name="cf_pink_container">#8E1745</color>
    <color name="cf_pink_on_container">#FFD9E4</color>
    <color name="cf_amber_container">#6B4F00</color>
    <color name="cf_amber_on_container">#FFE08C</color>
</resources>
CF_EOF_70
mkdir -p "app/src/main/res/values-night"
cat > "app/src/main/res/values-night/themes.xml" << 'CF_EOF_71'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="ThemeOverlay.CF.Amoled" parent="">
        <item name="android:colorBackground">@color/cf_amoled</item>
        <item name="colorBackground">@color/cf_amoled</item>
        <item name="colorSurface">@color/cf_amoled</item>
        <item name="colorSurfaceContainerLowest">@color/cf_amoled</item>
        <item name="colorSurfaceContainerLow">@color/cf_amoled_surface</item>
        <item name="colorSurfaceContainer">@color/cf_amoled_container</item>
        <item name="colorSurfaceContainerHigh">@color/cf_amoled_high</item>
        <item name="colorSurfaceContainerHighest">@color/cf_amoled_high</item>
        <item name="colorSurfaceVariant">@color/cf_amoled_container</item>
    </style>
</resources>
CF_EOF_71
mkdir -p "app/src/main/res/values"
cat > "app/src/main/res/values/colors.xml" << 'CF_EOF_72'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- Accent palettes: every colour the app uses lives here; layouts and code only use theme attributes. -->
    <color name="cf_purple">#9b30ff</color>
    <color name="cf_purple_container">#EBD6FF</color>
    <color name="cf_purple_on_container">#2E0059</color>
    <color name="cf_red">#e63946</color>
    <color name="cf_red_container">#FFDAD8</color>
    <color name="cf_red_on_container">#410005</color>
    <color name="cf_blue">#2f6fed</color>
    <color name="cf_blue_container">#D9E2FF</color>
    <color name="cf_blue_on_container">#001945</color>
    <color name="cf_teal">#00897b</color>
    <color name="cf_teal_container">#B2F2EA</color>
    <color name="cf_teal_on_container">#00201C</color>
    <color name="cf_green">#3d9a4a</color>
    <color name="cf_green_container">#C4F0C6</color>
    <color name="cf_green_on_container">#00210A</color>
    <color name="cf_orange">#e8740c</color>
    <color name="cf_orange_container">#FFDCC0</color>
    <color name="cf_orange_on_container">#2E1500</color>
    <color name="cf_pink">#d6336c</color>
    <color name="cf_pink_container">#FFD9E4</color>
    <color name="cf_pink_on_container">#3E001D</color>
    <color name="cf_amber">#c79100</color>
    <color name="cf_amber_container">#FFE08C</color>
    <color name="cf_amber_on_container">#261A00</color>

    <color name="cf_on_accent">#FFFFFF</color>
    <!-- Overlays drawn on top of cover art / pages (must stay light-on-dark in every theme) -->
    <color name="cf_on_scrim">#FFFFFF</color>
    <color name="cf_on_scrim_dim">#B3FFFFFF</color>
    <color name="cf_scrim">#99000000</color>
    <color name="cf_scrim_strong">#CC000000</color>
    <color name="cf_scrim_clear">#00000000</color>
    <color name="cf_badge_pill">#99000000</color>
    <color name="cf_success">#2E9E57</color>
    <color name="cf_error">#E5484D</color>
    <color name="cf_splash_bg">#14091F</color>
    <!-- Reader page backgrounds -->
    <color name="cf_reader_black">#000000</color>
    <color name="cf_reader_gray">#1A1A1A</color>
    <color name="cf_reader_white">#FFFFFF</color>
    <!-- AMOLED surfaces (used only by the dark-mode overlay) -->
    <color name="cf_amoled">#000000</color>
    <color name="cf_amoled_surface">#0A0A0A</color>
    <color name="cf_amoled_container">#141414</color>
    <color name="cf_amoled_high">#1C1C1C</color>
</resources>
CF_EOF_72
mkdir -p "app/src/main/res/values"
cat > "app/src/main/res/values/themes.xml" << 'CF_EOF_73'
<?xml version="1.0" encoding="utf-8"?>
<resources>

    <!-- Base theme: follows the system light/dark setting (AppCompatDelegate also lets the user force one). -->
    <style name="Theme.ComiFountain" parent="Theme.Material3.DayNight.NoActionBar">
        <item name="colorPrimary">@color/cf_purple</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_purple_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_purple_on_container</item>
        <item name="colorSecondary">@color/cf_red</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_red_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_red_on_container</item>
        <item name="android:statusBarColor">@android:color/transparent</item>
        <item name="android:windowLayoutInDisplayCutoutMode">shortEdges</item>
        <item name="android:windowSplashScreenBackground">@color/cf_splash_bg</item>
        <item name="android:windowSplashScreenAnimatedIcon">@drawable/ic_launcher_foreground</item>
    </style>

    <style name="Theme.ComiFountain.Reader" parent="Theme.ComiFountain"/>

    <style name="ThemeOverlay.CF.Primary.Purple" parent="">
        <item name="colorPrimary">@color/cf_purple</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_purple_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_purple_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Purple" parent="">
        <item name="colorSecondary">@color/cf_purple</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_purple_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_purple_on_container</item>
        <item name="colorTertiary">@color/cf_purple</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Red" parent="">
        <item name="colorPrimary">@color/cf_red</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_red_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_red_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Red" parent="">
        <item name="colorSecondary">@color/cf_red</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_red_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_red_on_container</item>
        <item name="colorTertiary">@color/cf_red</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Blue" parent="">
        <item name="colorPrimary">@color/cf_blue</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_blue_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_blue_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Blue" parent="">
        <item name="colorSecondary">@color/cf_blue</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_blue_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_blue_on_container</item>
        <item name="colorTertiary">@color/cf_blue</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Teal" parent="">
        <item name="colorPrimary">@color/cf_teal</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_teal_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_teal_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Teal" parent="">
        <item name="colorSecondary">@color/cf_teal</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_teal_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_teal_on_container</item>
        <item name="colorTertiary">@color/cf_teal</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Green" parent="">
        <item name="colorPrimary">@color/cf_green</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_green_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_green_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Green" parent="">
        <item name="colorSecondary">@color/cf_green</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_green_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_green_on_container</item>
        <item name="colorTertiary">@color/cf_green</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Orange" parent="">
        <item name="colorPrimary">@color/cf_orange</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_orange_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_orange_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Orange" parent="">
        <item name="colorSecondary">@color/cf_orange</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_orange_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_orange_on_container</item>
        <item name="colorTertiary">@color/cf_orange</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Pink" parent="">
        <item name="colorPrimary">@color/cf_pink</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_pink_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_pink_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Pink" parent="">
        <item name="colorSecondary">@color/cf_pink</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_pink_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_pink_on_container</item>
        <item name="colorTertiary">@color/cf_pink</item>
    </style>
    <style name="ThemeOverlay.CF.Primary.Amber" parent="">
        <item name="colorPrimary">@color/cf_amber</item>
        <item name="colorOnPrimary">@color/cf_on_accent</item>
        <item name="colorPrimaryContainer">@color/cf_amber_container</item>
        <item name="colorOnPrimaryContainer">@color/cf_amber_on_container</item>
    </style>
    <style name="ThemeOverlay.CF.Secondary.Amber" parent="">
        <item name="colorSecondary">@color/cf_amber</item>
        <item name="colorOnSecondary">@color/cf_on_accent</item>
        <item name="colorSecondaryContainer">@color/cf_amber_container</item>
        <item name="colorOnSecondaryContainer">@color/cf_amber_on_container</item>
        <item name="colorTertiary">@color/cf_amber</item>
    </style>

    <!-- AMOLED: empty in light mode, pure black surfaces in dark mode (see values-night) -->
    <style name="ThemeOverlay.CF.Amoled" parent=""/>
</resources>
CF_EOF_73
rm -f "app/src/main/java/com/fountainpdl/comifountain/ui/history/HistoryAdapter.java"
rm -f "app/src/main/res/layout/item_history.xml"
echo "Applied 74 files, removed 2"
