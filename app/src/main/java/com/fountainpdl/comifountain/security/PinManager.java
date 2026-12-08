package com.fountainpdl.comifountain.security;

import android.content.Context;
import android.content.SharedPreferences;
import android.os.Handler;
import android.os.Looper;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.preference.AppPreferences;
import java.security.SecureRandom;
import java.util.concurrent.CopyOnWriteArrayList;
import javax.crypto.SecretKeyFactory;
import javax.crypto.spec.PBEKeySpec;

/**
 * PIN for the hidden galleries. The PIN itself is never stored: only a random salt and a PBKDF2 hash.
 * "Unlocked" lives in memory only, so it ends when the app is closed or sent to the background.
 * Five wrong tries lock the pad for 30 seconds (doubling each time up to 10 minutes).
 */
public final class PinManager {
    public static final int PIN_LENGTH = 4;
    public enum Result { OK, WRONG, LOCKED_OUT }

    private static final String FILE = "cf_security";
    private static final int ITER = 20000;
    private static volatile boolean unlocked = false;
    private static final CopyOnWriteArrayList<Runnable> LISTENERS = new CopyOnWriteArrayList<>();
    private static final Handler MAIN = new Handler(Looper.getMainLooper());

    private PinManager() {}

    private static SharedPreferences sp(Context c) { return c.getApplicationContext().getSharedPreferences(FILE, Context.MODE_PRIVATE); }
    private static Context app() { return ComiFountainApp.getInstance(); }

    public static boolean hasPin(Context c) { return sp(c).getString("hash", null) != null; }

    public static boolean isHidingGalleries(Context c) { return hasPin(c) && sp(c).getBoolean("hide_galleries", false); }
    public static void setHidingGalleries(Context c, boolean v) {
        sp(c).edit().putBoolean("hide_galleries", v).apply();
        if (!v) unlocked = false;
        fire();
    }

    /** True when galleries may be shown right now (the 18+ switch is checked separately). */
    public static boolean galleriesVisible() {
        Context c = app();
        if (c == null) return true;
        return !isHidingGalleries(c) || unlocked;
    }

    /** True when there is something to unlock (hiding is on and the PIN has not been entered this session). */
    public static boolean isLocked(Context c) { return isHidingGalleries(c) && !unlocked; }

    public static void lock() { if (unlocked) { unlocked = false; fire(); } }
    public static void unlock() { if (!unlocked) { unlocked = true; fire(); } }

    public static void addListener(Runnable r) { LISTENERS.addIfAbsent(r); }
    public static void removeListener(Runnable r) { LISTENERS.remove(r); }
    private static void fire() { for (Runnable r : LISTENERS) MAIN.post(r); }

    /** Like LiveData.observe, but also re-delivers the latest value whenever galleries are locked or unlocked. */
    public static <T> void observe(androidx.lifecycle.LifecycleOwner owner, androidx.lifecycle.LiveData<T> ld,
                                   androidx.lifecycle.Observer<T> obs) {
        ld.observe(owner, obs);
        Runnable r = () -> obs.onChanged(ld.getValue());
        addListener(r);
        owner.getLifecycle().addObserver((androidx.lifecycle.LifecycleEventObserver) (src, ev) -> {
            if (ev == androidx.lifecycle.Lifecycle.Event.ON_DESTROY) removeListener(r);
        });
    }

    // ── PIN storage ───────────────────────────────────────────────────────────

    public static void setPin(Context c, String pin) {
        byte[] salt = new byte[16];
        new SecureRandom().nextBytes(salt);
        sp(c).edit().putString("salt", hex(salt)).putString("hash", hex(hash(pin, salt)))
            .putInt("fails", 0).putLong("lock_until", 0).putInt("lock_level", 0).apply();
    }

    public static void clearPin(Context c) {
        sp(c).edit().clear().apply();
        unlocked = false;
        fire();
    }

    public static long lockoutSecondsLeft(Context c) {
        long left = sp(c).getLong("lock_until", 0) - System.currentTimeMillis();
        return left > 0 ? (left + 999) / 1000 : 0;
    }

    public static Result verify(Context c, String pin) {
        SharedPreferences s = sp(c);
        if (lockoutSecondsLeft(c) > 0) return Result.LOCKED_OUT;
        String salt = s.getString("salt", null), want = s.getString("hash", null);
        if (salt == null || want == null) return Result.WRONG;
        boolean ok = constantEquals(want, hex(hash(pin, unhex(salt))));
        if (ok) {
            s.edit().putInt("fails", 0).putInt("lock_level", 0).putLong("lock_until", 0).apply();
            return Result.OK;
        }
        int fails = s.getInt("fails", 0) + 1;
        SharedPreferences.Editor e = s.edit().putInt("fails", fails);
        if (fails >= 5) {
            int level = s.getInt("lock_level", 0);
            long secs = Math.min(600, 30L << level);
            e.putInt("fails", 0).putInt("lock_level", level + 1).putLong("lock_until", System.currentTimeMillis() + secs * 1000);
            e.apply();
            return Result.LOCKED_OUT;
        }
        e.apply();
        return Result.WRONG;
    }

    private static byte[] hash(String pin, byte[] salt) {
        try {
            return SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
                .generateSecret(new PBEKeySpec(pin.toCharArray(), salt, ITER, 256)).getEncoded();
        } catch (Exception e) { throw new IllegalStateException(e); }
    }

    private static boolean constantEquals(String a, String b) {
        if (a.length() != b.length()) return false;
        int r = 0;
        for (int i = 0; i < a.length(); i++) r |= a.charAt(i) ^ b.charAt(i);
        return r == 0;
    }

    private static String hex(byte[] b) {
        StringBuilder sb = new StringBuilder();
        for (byte x : b) sb.append(String.format("%02x", x));
        return sb.toString();
    }

    private static byte[] unhex(String s) {
        byte[] out = new byte[s.length() / 2];
        for (int i = 0; i < out.length; i++) out[i] = (byte) Integer.parseInt(s.substring(2 * i, 2 * i + 2), 16);
        return out;
    }
}
