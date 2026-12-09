package com.fountainpdl.comifountain.services;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import androidx.annotation.NonNull;
import androidx.core.app.NotificationCompat;
import androidx.work.*;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.search.LibraryUpdater;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;

/** Periodic background library update (WorkManager): works with the app closed and survives reboots. */
public class UpdateWorker extends Worker {
    private static final String WORK = "library_update";
    private static final String CH = "cf_updates_bg";

    public UpdateWorker(@NonNull Context ctx, @NonNull WorkerParameters p) { super(ctx, p); }

    /** (Re)schedules or cancels the job from the current settings. Safe to call any time. */
    public static void schedule(Context c) {
        Context app = c.getApplicationContext();
        AppPreferences p = AppPreferences.getInstance(app);
        WorkManager wm = WorkManager.getInstance(app);
        if (!p.isAutoUpdate()) { wm.cancelUniqueWork(WORK); return; }
        Constraints cons = new Constraints.Builder()
            .setRequiredNetworkType(p.isUpdateWifiOnly() ? NetworkType.UNMETERED : NetworkType.CONNECTED)
            .setRequiresCharging(p.isUpdateCharging())
            .build();
        PeriodicWorkRequest req = new PeriodicWorkRequest.Builder(UpdateWorker.class, Math.max(1, p.getUpdateInterval()), TimeUnit.HOURS)
            .setConstraints(cons)
            .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 15, TimeUnit.MINUTES)
            .build();
        wm.enqueueUniquePeriodicWork(WORK, ExistingPeriodicWorkPolicy.UPDATE, req);
    }

    @NonNull @Override public Result doWork() {
        Context ctx = getApplicationContext();
        if (!AppPreferences.getInstance(ctx).isAutoUpdate()) return Result.success();
        try {
            final LibraryUpdater u = new LibraryUpdater(ctx, ((ComiFountainApp) ctx.getApplicationContext()).getRepository());
            final CountDownLatch done = new CountDownLatch(1);
            final int[] added = {0};
            u.runWithProgress((d, t, fin, a) -> { if (fin) { added[0] = a; done.countDown(); } });
            if (!done.await(40, TimeUnit.MINUTES)) return Result.retry();
            if (added[0] > 0) notifyNew(ctx, added[0], u.getSummary().lines);
            return Result.success();
        } catch (InterruptedException e) {
            return Result.retry();
        } catch (Throwable t) {
            return Result.failure();
        }
    }

    private static void notifyNew(Context ctx, int added, List<String> lines) {
        NotificationManager nm = ctx.getSystemService(NotificationManager.class);
        if (nm == null || !androidx.core.app.NotificationManagerCompat.from(ctx).areNotificationsEnabled()) return;
        if (Build.VERSION.SDK_INT >= 26)
            nm.createNotificationChannel(new NotificationChannel(CH, "New chapters", NotificationManager.IMPORTANCE_DEFAULT));
        Intent open = new Intent(ctx, MainActivity.class).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent pi = PendingIntent.getActivity(ctx, 0, open, PendingIntent.FLAG_IMMUTABLE | PendingIntent.FLAG_UPDATE_CURRENT);
        NotificationCompat.InboxStyle style = new NotificationCompat.InboxStyle();
        int shown = 0;
        for (String l : lines) { if (shown++ >= 8) break; style.addLine(l); }
        if (lines.size() > 8) style.setSummaryText("+" + (lines.size() - 8) + " more titles");
        String text = added + (added == 1 ? " new chapter" : " new chapters") + (lines.isEmpty() ? "" : " in " + lines.size() + (lines.size() == 1 ? " title" : " titles"));
        nm.notify(3, new NotificationCompat.Builder(ctx, CH)
            .setSmallIcon(R.drawable.ic_notification)
            .setContentTitle("New chapters")
            .setContentText(text)
            .setStyle(style)
            .setContentIntent(pi)
            .setAutoCancel(true)
            .build());
    }
}
