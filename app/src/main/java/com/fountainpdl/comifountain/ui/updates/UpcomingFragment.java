package com.fountainpdl.comifountain.ui.updates;

import android.view.*;
import android.widget.*;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.data.db.AppDatabase;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.security.PinManager;
import com.fountainpdl.comifountain.sources.ContentType;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.fountainpdl.comifountain.ui.detail.MangaDetailFragment;
import com.fountainpdl.comifountain.ui.settings.BaseSettingsSubFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import java.util.*;

/**
 * Upcoming releases: a month calendar with a dot on each day a library title is expected to update.
 * The date is a guess from the gaps between a title's last few chapter dates (median gap, titles with fewer than
 * three dated chapters, or an irregular or stalled schedule, are left out).
 */
public class UpcomingFragment extends BaseSettingsSubFragment {
    private static class Guess { Manga manga; long when; }

    private final Map<Integer, List<Guess>> byDay = new HashMap<>();   // key = yyyyMMdd
    private Calendar month = Calendar.getInstance();
    private int selectedKey = key(Calendar.getInstance());
    private LinearLayout host;
    private TextView status;

    @Override protected String getTitle() { return "Upcoming"; }

    @Override protected void buildContent(LinearLayout c) {
        host = c;
        month.set(Calendar.DAY_OF_MONTH, 1);
        status = new TextView(requireContext());
        status.setPadding(SettingsKit.dp(requireContext(), 16), SettingsKit.dp(requireContext(), 12), SettingsKit.dp(requireContext(), 16), 0);
        status.setText("Working out release dates…");
        c.addView(status);
        final android.content.Context app = requireContext().getApplicationContext();
        new Thread(() -> {
            Map<Integer, List<Guess>> result = new HashMap<>();
            try {
                AppDatabase db = AppDatabase.getInstance(app);
                boolean galleries = PinManager.galleriesVisible();
                long today = startOfDay(System.currentTimeMillis());
                for (Manga m : db.mangaDao().getLibraryMangaSync()) {
                    if (!galleries && ContentType.GALLERY.equals(m.contentType)) continue;
                    List<Long> dates = db.chapterDao().recentDates(m.id);
                    Long next = predict(dates, today);
                    if (next == null) continue;
                    Guess g = new Guess(); g.manga = m; g.when = next;
                    List<Guess> l = result.get(key(next)); if (l == null) { l = new ArrayList<>(); result.put(key(next), l); }
                    l.add(g);
                }
            } catch (Throwable ignored) { }
            if (getActivity() != null) getActivity().runOnUiThread(() -> {
                if (binding == null) return;
                byDay.clear(); byDay.putAll(result);
                render();
            });
        }, "upcoming").start();
    }

    /** Next expected release in millis, or null when the title has no usable rhythm. */
    private static Long predict(List<Long> datesDesc, long today) {
        if (datesDesc == null || datesDesc.size() < 3) return null;
        List<Long> gaps = new ArrayList<>();
        for (int i = 0; i + 1 < datesDesc.size(); i++) {
            long g = (datesDesc.get(i) - datesDesc.get(i + 1)) / 86_400_000L;
            if (g >= 1) gaps.add(g);
        }
        if (gaps.size() < 2) return null;
        Collections.sort(gaps);
        long median = gaps.get(gaps.size() / 2);
        if (median < 1 || median > 45) return null;
        long last = startOfDay(datesDesc.get(0));
        long step = median * 86_400_000L;
        if (today - last > step * 4) return null;                    // stalled: no longer on a schedule
        long next = last + step;
        while (next < today) next += step;
        if (next - today > 90L * 86_400_000L) return null;
        return next;
    }

    private void render() {
        android.content.Context ctx = requireContext();
        host.removeAllViews();
        int fg = ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorOnSurface);
        int dim = ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorOnSurfaceVariant);
        int primary = ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorPrimary);

        LinearLayout nav = new LinearLayout(ctx);
        nav.setGravity(Gravity.CENTER_VERTICAL);
        nav.setPadding(SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8), 0);
        nav.addView(arrow(ctx, com.fountainpdl.comifountain.R.drawable.ic_back, "Previous month", -1));
        TextView title = new TextView(ctx);
        title.setText(new java.text.SimpleDateFormat("MMMM yyyy", Locale.getDefault()).format(month.getTime()));
        title.setTextSize(18); title.setTypeface(null, android.graphics.Typeface.BOLD); title.setTextColor(fg);
        title.setGravity(Gravity.CENTER);
        nav.addView(title, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        ImageButton next = arrow(ctx, com.fountainpdl.comifountain.R.drawable.ic_back, "Next month", +1);
        next.setRotation(180);
        nav.addView(next);
        host.addView(nav);

        GridLayout grid = new GridLayout(ctx);
        grid.setColumnCount(7);
        grid.setPadding(SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 8));
        Calendar first = (Calendar) month.clone();
        int firstDow = first.getFirstDayOfWeek();
        String[] names = {"S", "M", "T", "W", "T", "F", "S"};
        for (int i = 0; i < 7; i++) grid.addView(cell(ctx, names[(firstDow - 1 + i) % 7], dim, false, false, primary));
        int lead = (first.get(Calendar.DAY_OF_WEEK) - firstDow + 7) % 7;
        for (int i = 0; i < lead; i++) grid.addView(cell(ctx, "", dim, false, false, primary));
        int days = first.getActualMaximum(Calendar.DAY_OF_MONTH);
        int todayKey = key(Calendar.getInstance());
        for (int d = 1; d <= days; d++) {
            Calendar day = (Calendar) first.clone(); day.set(Calendar.DAY_OF_MONTH, d);
            final int k = key(day);
            boolean has = byDay.containsKey(k);
            TextView cell = cell(ctx, String.valueOf(d), k == todayKey ? primary : fg, has, k == selectedKey, primary);
            cell.setOnClickListener(v -> { selectedKey = k; render(); });
            grid.addView(cell);
        }
        host.addView(grid);

        List<Guess> list = byDay.get(selectedKey);
        TextView head = new TextView(ctx);
        head.setPadding(SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 8), SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 4));
        head.setTextColor(primary); head.setTypeface(null, android.graphics.Typeface.BOLD);
        head.setText(byDay.isEmpty() ? "No predictions yet" : "Expected on this day");
        host.addView(head);
        if (list == null || list.isEmpty()) {
            SettingsKit.action(ctx, host, byDay.isEmpty() ? "Nothing to predict yet"
                : "No titles expected on this day",
                byDay.isEmpty() ? "Needs library titles with at least three dated chapters. Update your library first." : "Days with a dot have releases.", 0, null);
        } else {
            for (Guess g : list) {
                SettingsKit.action(ctx, host, g.manga.title, g.manga.sourceName, 0, v -> {
                    if (getActivity() instanceof MainActivity)
                        ((MainActivity) getActivity()).pushFragment(MangaDetailFragment.newInstance(g.manga.id), "detail_" + g.manga.id);
                });
            }
        }
        TextView note = new TextView(ctx);
        note.setPadding(SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 16), SettingsKit.dp(ctx, 16));
        note.setTextColor(dim); note.setTextSize(12);
        note.setText("Dates are estimates based on how often each title has updated lately; they are not announced release dates.");
        host.addView(note);
    }

    private ImageButton arrow(android.content.Context c, int icon, String desc, int delta) {
        ImageButton b = new ImageButton(c);
        b.setImageResource(icon);
        b.setBackgroundResource(android.R.color.transparent);
        b.setContentDescription(desc); b.setTooltipText(desc);
        b.setLayoutParams(new LinearLayout.LayoutParams(SettingsKit.dp(c, 44), SettingsKit.dp(c, 44)));
        b.setOnClickListener(v -> { month.add(Calendar.MONTH, delta); render(); });
        return b;
    }

    private TextView cell(android.content.Context c, String text, int color, boolean dot, boolean selected, int primary) {
        TextView t = new TextView(c);
        t.setText(dot ? text + "\n●" : text);
        t.setGravity(Gravity.CENTER);
        t.setTextColor(color);
        t.setTextSize(14);
        GridLayout.LayoutParams lp = new GridLayout.LayoutParams(GridLayout.spec(GridLayout.UNDEFINED, 1f), GridLayout.spec(GridLayout.UNDEFINED, 1f));
        lp.width = 0; lp.height = SettingsKit.dp(c, 48);
        t.setLayoutParams(lp);
        if (selected) {
            android.graphics.drawable.GradientDrawable g = new android.graphics.drawable.GradientDrawable();
            g.setShape(android.graphics.drawable.GradientDrawable.RECTANGLE);
            g.setCornerRadius(SettingsKit.dp(c, 12));
            g.setStroke(SettingsKit.dp(c, 2), primary);
            t.setBackground(g);
        }
        return t;
    }

    private static int key(Calendar c) { return c.get(Calendar.YEAR) * 10000 + (c.get(Calendar.MONTH) + 1) * 100 + c.get(Calendar.DAY_OF_MONTH); }
    private static int key(long ms) { Calendar c = Calendar.getInstance(); c.setTimeInMillis(ms); return key(c); }
    private static long startOfDay(long ms) {
        Calendar c = Calendar.getInstance(); c.setTimeInMillis(ms);
        c.set(Calendar.HOUR_OF_DAY, 0); c.set(Calendar.MINUTE, 0); c.set(Calendar.SECOND, 0); c.set(Calendar.MILLISECOND, 0);
        return c.getTimeInMillis();
    }
}
