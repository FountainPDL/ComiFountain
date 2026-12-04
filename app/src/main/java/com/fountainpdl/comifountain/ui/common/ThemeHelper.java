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
