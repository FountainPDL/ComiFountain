package com.fountainpdl.comifountain.security;

import android.app.Dialog;
import android.content.Context;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.CountDownTimer;
import android.view.*;
import android.view.animation.CycleInterpolator;
import android.view.animation.TranslateAnimation;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.DialogFragment;
import androidx.fragment.app.FragmentManager;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.ui.common.ThemeHelper;
import com.google.android.material.button.MaterialButton;

/**
 * Full-screen PIN pad: four dots, a round 3x4 keypad, shake on a wrong PIN, lock-out countdown.
 * Modes: VERIFY (enter the PIN), SETUP (choose a PIN, type it twice), CHANGE (verify the old one, then SETUP).
 * Colours all come from the theme, so it follows light / dark / AMOLED and the chosen accent.
 */
public class PinDialog extends DialogFragment {
    public enum Mode { VERIFY, SETUP, CHANGE }
    public interface Callback { void onSuccess(); default void onCancel() {} }

    private Mode mode = Mode.VERIFY;
    private Callback callback;
    private String title;

    private final StringBuilder entry = new StringBuilder();
    private String firstEntry;            // SETUP: the first typed PIN, waiting for confirmation
    private boolean verifiedOld;          // CHANGE: old PIN accepted
    private boolean finished;

    private TextView titleView, hintView;
    private LinearLayout dots;
    private CountDownTimer lockTimer;

    public static void show(FragmentManager fm, Mode mode, @Nullable String title, Callback cb) {
        PinDialog d = new PinDialog();
        d.mode = mode; d.callback = cb; d.title = title;
        d.setCancelable(false);
        d.show(fm, "pin_dialog");
    }

    @NonNull @Override
    public Dialog onCreateDialog(@Nullable Bundle s) {
        Dialog d = new Dialog(requireContext(), R.style.CF_FullscreenDialog);
        d.setOnKeyListener((dlg, code, ev) -> {
            if (code == KeyEvent.KEYCODE_BACK && ev.getAction() == KeyEvent.ACTION_UP) { cancel(); return true; }
            if (ev.getAction() == KeyEvent.ACTION_DOWN && code >= KeyEvent.KEYCODE_0 && code <= KeyEvent.KEYCODE_9) { press(String.valueOf(code - KeyEvent.KEYCODE_0)); return true; }
            if (ev.getAction() == KeyEvent.ACTION_DOWN && code == KeyEvent.KEYCODE_DEL) { backspace(); return true; }
            return false;
        });
        return d;
    }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        Context c = requireContext();
        if (callback == null) { dismissAllowingStateLoss(); return new View(c); }   // restored after process death: nothing to call back
        int pad = dp(24);
        LinearLayout root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setGravity(Gravity.CENTER_HORIZONTAL);
        root.setPadding(pad, dp(32), pad, dp(16));
        root.setBackgroundColor(ThemeHelper.attr(c, com.google.android.material.R.attr.colorSurface));

        ImageView logo = new ImageView(c);
        logo.setImageResource(R.drawable.cf_logo);
        logo.setAdjustViewBounds(true);
        root.addView(logo, new LinearLayout.LayoutParams(dp(120), dp(96)));

        titleView = new TextView(c);
        titleView.setTextSize(22);
        titleView.setTypeface(null, android.graphics.Typeface.BOLD);
        titleView.setTextColor(ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSurface));
        titleView.setGravity(Gravity.CENTER);
        LinearLayout.LayoutParams tl = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        tl.topMargin = dp(12);
        root.addView(titleView, tl);

        hintView = new TextView(c);
        hintView.setTextSize(14);
        hintView.setGravity(Gravity.CENTER);
        LinearLayout.LayoutParams hl = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        hl.topMargin = dp(6); hl.bottomMargin = dp(20);
        root.addView(hintView, hl);

        dots = new LinearLayout(c);
        dots.setGravity(Gravity.CENTER);
        for (int i = 0; i < PinManager.PIN_LENGTH; i++) {
            View dot = new View(c);
            LinearLayout.LayoutParams dp_ = new LinearLayout.LayoutParams(dp(16), dp(16));
            dp_.setMargins(dp(10), 0, dp(10), 0);
            dots.addView(dot, dp_);
        }
        root.addView(dots, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        View spacer = new View(c);
        root.addView(spacer, new LinearLayout.LayoutParams(1, 0, 1f));

        GridLayout pad3 = new GridLayout(c);
        pad3.setColumnCount(3);
        String[] keys = {"1", "2", "3", "4", "5", "6", "7", "8", "9", "cancel", "0", "back"};
        for (String k : keys) pad3.addView(key(c, k));
        root.addView(pad3, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        refreshTexts();
        refreshDots(false);
        checkLockout();
        return root;
    }

    private View key(Context c, String k) {
        MaterialButton b = new MaterialButton(c);
        b.setBackgroundTintList(android.content.res.ColorStateList.valueOf(ThemeHelper.attr(c, com.google.android.material.R.attr.colorSecondaryContainer)));
        b.setTextColor(ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSecondaryContainer));
        int size = dp(76);
        GridLayout.LayoutParams lp = new GridLayout.LayoutParams();
        lp.width = size; lp.height = size;
        lp.setMargins(dp(8), dp(6), dp(8), dp(6));
        b.setLayoutParams(lp);
        b.setInsetTop(0); b.setInsetBottom(0);
        b.setCornerRadius(size / 2);
        b.setPadding(0, 0, 0, 0);
        if (k.equals("back")) {
            b.setIconResource(R.drawable.ic_backspace);
            b.setIconTint(android.content.res.ColorStateList.valueOf(ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSecondaryContainer)));
            b.setIconGravity(MaterialButton.ICON_GRAVITY_TEXT_START);
            b.setIconPadding(0);
            b.setIconSize(dp(26));
            b.setContentDescription("Delete");
            b.setOnClickListener(v -> { v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP); backspace(); });
        } else if (k.equals("cancel")) {
            b.setText("Cancel");
            b.setTextSize(13);
            b.setAllCaps(false);
            b.setBackgroundTintList(android.content.res.ColorStateList.valueOf(android.graphics.Color.TRANSPARENT));
            b.setTextColor(ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSurfaceVariant));
            b.setOnClickListener(v -> cancel());
        } else {
            b.setText(k);
            b.setTextSize(26);
            b.setAllCaps(false);
            b.setOnClickListener(v -> { v.performHapticFeedback(HapticFeedbackConstants.KEYBOARD_TAP); press(k); });
        }
        return b;
    }

    // ── Logic ─────────────────────────────────────────────────────────────────

    private void press(String digit) {
        if (finished || locked() || entry.length() >= PinManager.PIN_LENGTH) return;
        entry.append(digit);
        refreshDots(false);
        if (entry.length() == PinManager.PIN_LENGTH) dots.postDelayed(this::submit, 120);
    }

    private void backspace() {
        if (finished || entry.length() == 0) return;
        entry.deleteCharAt(entry.length() - 1);
        refreshDots(false);
    }

    private boolean needsVerify() { return mode == Mode.VERIFY || (mode == Mode.CHANGE && !verifiedOld); }

    private void submit() {
        if (finished || !isAdded()) return;
        String pin = entry.toString();
        Context c = requireContext();
        if (needsVerify()) {
            PinManager.Result r = PinManager.verify(c, pin);
            if (r == PinManager.Result.OK) {
                if (mode == Mode.VERIFY) { succeed(); return; }
                verifiedOld = true; reset(); refreshTexts(); return;
            }
            wrong(r == PinManager.Result.LOCKED_OUT ? null : "Wrong PIN, try again");
            if (r == PinManager.Result.LOCKED_OUT) checkLockout();
            return;
        }
        // SETUP / second half of CHANGE
        if (firstEntry == null) { firstEntry = pin; reset(); refreshTexts(); return; }
        if (!firstEntry.equals(pin)) { firstEntry = null; wrong("PINs did not match. Start again"); refreshTexts(); return; }
        PinManager.setPin(c, pin);
        succeed();
    }

    private void succeed() {
        finished = true;
        dismissAllowingStateLoss();
        callback.onSuccess();
    }

    private void cancel() {
        if (finished) return;
        finished = true;
        dismissAllowingStateLoss();
        callback.onCancel();
    }

    private void reset() { entry.setLength(0); refreshDots(false); }

    private void wrong(@Nullable String message) {
        refreshDots(true);
        if (message != null) { hintView.setText(message); hintView.setTextColor(ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorError)); }
        TranslateAnimation shake = new TranslateAnimation(0, dp(10), 0, 0);
        shake.setDuration(320);
        shake.setInterpolator(new CycleInterpolator(3));
        dots.startAnimation(shake);
        dots.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS);
        dots.postDelayed(() -> { if (isAdded()) reset(); }, 360);
    }

    private boolean locked() { return isAdded() && PinManager.lockoutSecondsLeft(requireContext()) > 0; }

    private void checkLockout() {
        if (lockTimer != null) lockTimer.cancel();
        if (!isAdded()) return;
        long left = PinManager.lockoutSecondsLeft(requireContext());
        if (left <= 0 || !needsVerify()) return;
        lockTimer = new CountDownTimer(left * 1000, 1000) {
            @Override public void onTick(long ms) {
                if (!isAdded()) return;
                hintView.setText("Too many attempts. Try again in " + ((ms + 999) / 1000) + " s");
                hintView.setTextColor(ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorError));
            }
            @Override public void onFinish() { refreshTexts(); }
        }.start();
    }

    private void refreshTexts() {
        if (!isAdded()) return;
        String t, h;
        if (needsVerify()) {
            t = title != null ? title : mode == Mode.CHANGE ? "Enter current PIN" : "Enter PIN";
            h = "Enter your " + PinManager.PIN_LENGTH + "-digit PIN";
        } else if (firstEntry == null) {
            t = mode == Mode.CHANGE ? "Choose a new PIN" : (title != null ? title : "Create a PIN");
            h = "Choose " + PinManager.PIN_LENGTH + " digits you will remember";
        } else {
            t = "Confirm your PIN"; h = "Type the same digits again";
        }
        titleView.setText(t);
        hintView.setText(h);
        hintView.setTextColor(ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorOnSurfaceVariant));
    }

    private void refreshDots(boolean error) {
        Context c = requireContext();
        int on = ThemeHelper.attr(c, error ? com.google.android.material.R.attr.colorError : com.google.android.material.R.attr.colorPrimary);
        int off = ThemeHelper.attr(c, com.google.android.material.R.attr.colorOutline);
        for (int i = 0; i < dots.getChildCount(); i++) {
            GradientDrawable g = new GradientDrawable();
            g.setShape(GradientDrawable.OVAL);
            if (i < entry.length()) g.setColor(on);
            else { g.setColor(0); g.setStroke(dp(2), error ? on : off); }
            dots.getChildAt(i).setBackground(g);
        }
    }

    private int dp(int v) { return Math.round(v * getResources().getDisplayMetrics().density); }

    @Override public void onDestroyView() {
        if (lockTimer != null) lockTimer.cancel();
        super.onDestroyView();
    }
}
