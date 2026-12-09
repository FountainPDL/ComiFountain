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
    /** Library grid look: "compact" (title on cover), "comfortable" (title below) or "cover" (cover only). */
    public String  getLibStyle()        { return p.getString("lib_style", "compact"); }
    public void    setLibStyle(String v) { p.edit().putString("lib_style", v).apply(); }
    public boolean isAutoDownloadNew()  { return p.getBoolean("auto_download_new", false); }
    public void    setAutoDownloadNew(boolean v) { p.edit().putBoolean("auto_download_new", v).apply(); }
    public boolean isUpdateWifiOnly()   { return p.getBoolean("update_wifi_only", true); }
    public void    setUpdateWifiOnly(boolean v) { p.edit().putBoolean("update_wifi_only", v).apply(); }
    public boolean isUpdateCharging()   { return p.getBoolean("update_charging", false); }
    public void    setUpdateCharging(boolean v) { p.edit().putBoolean("update_charging", v).apply(); }
    public boolean isLibUnreadOnly()    { return p.getBoolean("lib_unread_only", false); }
    public void    setLibUnreadOnly(boolean v) { p.edit().putBoolean("lib_unread_only", v).apply(); }
    public boolean isIncognito()        { return p.getBoolean("incognito", false); }
    public void    setIncognito(boolean v) { p.edit().putBoolean("incognito", v).apply(); }
    public boolean isDownloadedOnly()   { return p.getBoolean("downloaded_only", false); }
    public void    setDownloadedOnly(boolean v) { p.edit().putBoolean("downloaded_only", v).apply(); }
    public boolean isCustomBrightness() { return p.getBoolean("custom_brightness", false); }
    public void    setCustomBrightness(boolean v) { p.edit().putBoolean("custom_brightness", v).apply(); }
    public int     getBrightness()      { return p.getInt("brightness", 50); }
    public void    setBrightness(int v) { p.edit().putInt("brightness", v).apply(); }
    public int     getImageCacheMb()    { return p.getInt("image_cache_mb", 512); }
    public void    setImageCacheMb(int v) { p.edit().putInt("image_cache_mb", v).apply(); }
    public int     getFontScale()       { return p.getInt("font_scale", 100); }
    public void    setFontScale(int v)  { p.edit().putInt("font_scale", v).apply(); }
    /** none | read | bookmark | download */
    public String  getSwipeLeft()       { return p.getString("chapter_swipe_left", "bookmark"); }
    public String  getSwipeRight()      { return p.getString("chapter_swipe_right", "read"); }
    /** menu | source */
    public String  getChapterLongPress(){ return p.getString("chapter_long_press", "menu"); }
    public void    setSwipeLeft(String v)  { s("chapter_swipe_left", v); }
    public void    setSwipeRight(String v) { s("chapter_swipe_right", v); }
    public void    setChapterLongPress(String v) { s("chapter_long_press", v); }
    public boolean isHideReadChapters() { return p.getBoolean("hide_read_chapters", false); }
    public void    setHideReadChapters(boolean v) { b("hide_read_chapters", v); }
    public boolean isChapterAscending() { return p.getBoolean("chapter_ascending", false); }
    public void    setChapterAscending(boolean v) { b("chapter_ascending", v); }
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
    public String  getDownloadQuality() { return "saver".equals(p.getString(KEY_DOWNLOAD_QUALITY, "original")) ? "saver" : "original"; }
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
