package com.fountainpdl.comifountain.services;

import android.app.*;
import android.content.Intent;
import android.os.IBinder;
import androidx.core.app.NotificationCompat;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.search.LibraryUpdater;

/** Refreshes every library title from all of its sources, then reports how many chapters are new. */
public class UpdateService extends Service {
    private static final String CH = "cf_updates";

    @Override public void onCreate() { super.onCreate(); makeChannel(); }

    @Override public int onStartCommand(Intent i, int f, int id) {
        startForeground(2, new NotificationCompat.Builder(this, CH)
            .setSmallIcon(R.drawable.ic_notification).setContentTitle("ComiFountain")
            .setContentText("Checking for updates…").setOngoing(true).build());
        new LibraryUpdater(this, ((ComiFountainApp) getApplication()).getRepository())
            .run((titles, added) -> {
                if (added > 0) {
                    getSystemService(NotificationManager.class).notify(3,
                        new NotificationCompat.Builder(this, CH)
                            .setSmallIcon(R.drawable.ic_notification)
                            .setContentTitle("New chapters")
                            .setContentText(added + " new chapters across your library")
                            .setAutoCancel(true).build());
                }
                stopForeground(true);
                stopSelf();
            });
        return START_NOT_STICKY;
    }

    @Override public IBinder onBind(Intent i) { return null; }

    private void makeChannel() {
        getSystemService(NotificationManager.class).createNotificationChannel(
            new NotificationChannel(CH, "Library Updates", NotificationManager.IMPORTANCE_DEFAULT));
    }
}
