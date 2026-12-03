package com.fountainpdl.comifountain.ui.settings;

import android.content.Context;
import android.graphics.Typeface;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.*;
import androidx.appcompat.app.AlertDialog;
import com.google.android.material.card.MaterialCardView;
import com.google.android.material.materialswitch.MaterialSwitch;

/**
 * Small builder for settings screens: titled cards containing rows (switch / choice / action).
 * Every control writes through its callback immediately, and choice rows refresh their own value text.
 */
public final class SettingsKit {
    private SettingsKit() {}

    public interface BoolSetter   { void set(boolean v); }
    public interface ChoiceSetter { void set(String value); }
    public interface Getter       { String get(); }

    private static int dp(Context c, int v) { return Math.round(v * c.getResources().getDisplayMetrics().density); }

    /** A rounded card with a small section title; returns the card's inner column. */
    public static LinearLayout section(Context c, LinearLayout parent, String title) {
        TextView t = new TextView(c);
        t.setText(title.toUpperCase());
        t.setTextSize(12);
        t.setTypeface(t.getTypeface(), Typeface.BOLD);
        t.setLetterSpacing(0.08f);
        t.setTextColor(c.getColor(com.fountainpdl.comifountain.R.color.cf_purple));
        t.setPadding(dp(c, 8), dp(c, 18), 0, dp(c, 6));
        parent.addView(t);

        MaterialCardView card = new MaterialCardView(c);
        card.setRadius(dp(c, 16));
        card.setCardElevation(0);
        card.setStrokeWidth(dp(c, 1));
        card.setStrokeColor(0x22FFFFFF);
        card.setCardBackgroundColor(c.getColor(com.fountainpdl.comifountain.R.color.surface_dark));
        LinearLayout col = new LinearLayout(c);
        col.setOrientation(LinearLayout.VERTICAL);
        card.addView(col, new ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        parent.addView(card, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return col;
    }

    private static LinearLayout row(Context c, LinearLayout card, String title, String sub, boolean divider) {
        if (divider && card.getChildCount() > 0) {
            View d = new View(c);
            d.setBackgroundColor(0x14FFFFFF);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 1);
            lp.setMarginStart(dp(c, 16));
            card.addView(d, lp);
        }
        LinearLayout row = new LinearLayout(c);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        row.setPadding(dp(c, 16), dp(c, 12), dp(c, 12), dp(c, 12));
        android.util.TypedValue tv = new android.util.TypedValue();
        c.getTheme().resolveAttribute(android.R.attr.selectableItemBackground, tv, true);
        row.setBackgroundResource(tv.resourceId);

        LinearLayout text = new LinearLayout(c);
        text.setOrientation(LinearLayout.VERTICAL);
        text.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        TextView t = new TextView(c); t.setText(title); t.setTextSize(16); t.setTag("title");
        text.addView(t);
        TextView s = new TextView(c); s.setTextSize(13); s.setAlpha(0.65f); s.setTag("sub");
        if (sub == null || sub.isEmpty()) s.setVisibility(View.GONE); else s.setText(sub);
        text.addView(s);
        row.addView(text);
        card.addView(row, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        return row;
    }

    public static void toggle(Context c, LinearLayout card, String title, String sub, boolean checked, BoolSetter setter) {
        LinearLayout r = row(c, card, title, sub, true);
        MaterialSwitch sw = new MaterialSwitch(c);
        sw.setChecked(checked);
        sw.setOnCheckedChangeListener((b, v) -> setter.set(v));
        r.addView(sw);
        r.setOnClickListener(v -> sw.toggle());
    }

    /** Single-choice row: shows the current label, opens a radio dialog, saves and refreshes the label. */
    public static void choice(Context c, LinearLayout card, String title, String[] labels, String[] values,
                              Getter current, ChoiceSetter setter, Runnable after) {
        LinearLayout r = row(c, card, title, labelOf(labels, values, current.get()), true);
        TextView sub = r.findViewWithTag("sub");
        sub.setVisibility(View.VISIBLE);
        sub.setTextColor(c.getColor(com.fountainpdl.comifountain.R.color.cf_purple));
        sub.setAlpha(1f);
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
        LinearLayout r = row(c, card, title, sub, true);
        if (l != null) r.setOnClickListener(l);
    }

    private static String labelOf(String[] labels, String[] values, String v) {
        for (int i = 0; i < values.length; i++) if (values[i].equals(v)) return labels[i];
        return labels.length > 0 ? labels[0] : "";
    }
}
