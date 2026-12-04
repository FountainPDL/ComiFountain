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
