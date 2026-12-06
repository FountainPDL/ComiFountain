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
            // A crash on a BACKGROUND thread (a source parser, a download, a sync) is logged and that thread simply ends;
            // only a crash on the UI thread takes the app down.
            if (t == android.os.Looper.getMainLooper().getThread() && prev != null) prev.uncaughtException(t, e);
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

