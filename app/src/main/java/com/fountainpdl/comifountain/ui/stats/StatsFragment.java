package com.fountainpdl.comifountain.ui.stats;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.db.AppDatabase;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.security.PinManager;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.ui.settings.BaseSettingsSubFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import java.io.File;
import java.util.ArrayList;
import java.util.List;

/** Mihon-style statistics: library, reading and storage numbers, computed from the local database. */
public class StatsFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Statistics"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        SettingsKit.action(ctx, c, "Calculating…", null, 0, null);
        final android.content.Context app = ctx.getApplicationContext();
        new Thread(() -> {
            try {
                AppDatabase db = AppDatabase.getInstance(app);
                List<String> types = new ArrayList<>();
                types.add(ContentType.MANGA);
                if (AppPreferences.getInstance(app).isShow18Plus() && PinManager.galleriesVisible()) types.add(ContentType.GALLERY);
                types.add(ContentType.NOVEL);
                int titles = 0, unreadTitles = 0, chapters = 0, read = 0, downloaded = 0, history = 0, days = 0;
                long bytes = 0;
                List<String> perType = new ArrayList<>();
                for (String t : types) {
                    int n = db.mangaDao().countLibraryByType(t);
                    titles += n;
                    unreadTitles += db.mangaDao().countUnreadTitlesByType(t);
                    chapters += db.chapterDao().countLibraryChapters(t);
                    read += db.chapterDao().countReadChapters(t);
                    downloaded += db.chapterDao().countDownloaded(t);
                    history += db.historyDao().countByType(t);
                    days = Math.max(days, db.historyDao().readingDaysByType(t));
                    List<String> paths = db.chapterDao().downloadPaths(t);
                    if (paths != null) for (String p : paths) bytes += size(new File(p));
                    if (n > 0) perType.add(ContentType.label(t) + ": " + n);
                }
                final int fTitles = titles, fUnread = unreadTitles, fCh = chapters, fRead = read, fDl = downloaded, fHist = history, fDays = days;
                final long fBytes = bytes;
                final String split = perType.isEmpty() ? "No titles yet" : android.text.TextUtils.join("   ·   ", perType);
                if (getActivity() == null) return;
                getActivity().runOnUiThread(() -> {
                    if (binding == null) return;
                    c.removeAllViews();
                    LinearLayout lib = SettingsKit.section(ctx, c, "Library");
                    SettingsKit.action(ctx, lib, "Titles in library", fTitles + "   (" + split + ")", 0, null);
                    SettingsKit.action(ctx, lib, "Titles with unread chapters", String.valueOf(fUnread), 0, null);
                    SettingsKit.action(ctx, lib, "Chapters", fCh + " total, " + fRead + " read, " + Math.max(0, fCh - fRead) + " unread", 0, null);
                    int pct = fCh == 0 ? 0 : Math.round(fRead * 100f / fCh);
                    SettingsKit.action(ctx, lib, "Completion", pct + "% of your library chapters are read", 0, null);
                    LinearLayout rd = SettingsKit.section(ctx, c, "Reading");
                    SettingsKit.action(ctx, rd, "History entries", String.valueOf(fHist), 0, null);
                    SettingsKit.action(ctx, rd, "Days you read", String.valueOf(fDays), 0, null);
                    LinearLayout st = SettingsKit.section(ctx, c, "Storage");
                    SettingsKit.action(ctx, st, "Downloaded chapters", String.valueOf(fDl), 0, null);
                    SettingsKit.action(ctx, st, "Downloads size", android.text.format.Formatter.formatFileSize(ctx, fBytes), 0, null);
                });
            } catch (Throwable t) {
                if (getActivity() != null) getActivity().runOnUiThread(() -> {
                    if (binding == null) return;
                    c.removeAllViews();
                    SettingsKit.action(ctx, c, "Could not calculate statistics", String.valueOf(t.getMessage()), 0, null);
                });
            }
        }, "stats").start();
    }

    private static long size(File f) {
        if (f == null || !f.exists()) return 0;
        if (f.isFile()) return f.length();
        long s = 0;
        File[] kids = f.listFiles();
        if (kids != null) for (File k : kids) s += size(k);
        return s;
    }
}
