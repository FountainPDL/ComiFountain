package com.fountainpdl.comifountain.track;

import android.content.Context;
import android.text.InputType;
import android.view.Gravity;
import android.widget.*;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.slider.Slider;

/** Edit a title's tracking: status, score (0-10) and chapters read. */
public final class TrackDialog {
    private TrackDialog() {}

    public static void show(Context ctx, String mangaId, String title, Runnable onSaved) {
        TrackerStore.Entry e = TrackerStore.get(ctx, mangaId);
        final TrackerStore.Entry cur = e != null ? e : new TrackerStore.Entry();

        LinearLayout box = new LinearLayout(ctx);
        box.setOrientation(LinearLayout.VERTICAL);
        int p = SettingsKit.dp(ctx, 20);
        box.setPadding(p, SettingsKit.dp(ctx, 8), p, 0);

        TextView l1 = label(ctx, "Status");
        Spinner status = new Spinner(ctx);
        status.setAdapter(new ArrayAdapter<>(ctx, android.R.layout.simple_spinner_dropdown_item, TrackerStore.STATUSES));
        status.setSelection(cur.status);

        TextView scoreLabel = label(ctx, scoreText(cur.score));
        Slider score = new Slider(ctx);
        score.setValueFrom(0); score.setValueTo(10); score.setStepSize(1);
        score.setValue(cur.score);
        score.addOnChangeListener((s, v, user) -> scoreLabel.setText(scoreText((int) v)));

        TextView l3 = label(ctx, "Chapters read");
        EditText read = new EditText(ctx);
        read.setInputType(InputType.TYPE_CLASS_NUMBER);
        read.setText(String.valueOf(cur.chaptersRead));
        read.setGravity(Gravity.START);

        box.addView(l1); box.addView(status);
        box.addView(scoreLabel); box.addView(score);
        box.addView(l3); box.addView(read);

        new MaterialAlertDialogBuilder(ctx)
            .setTitle("Tracking: " + title)
            .setView(box)
            .setPositiveButton("Save", (d, w) -> {
                cur.status = status.getSelectedItemPosition();
                cur.score = (int) score.getValue();
                try { cur.chaptersRead = Math.max(0, Integer.parseInt(read.getText().toString().trim())); } catch (Exception ignored) { }
                long now = System.currentTimeMillis();
                if (cur.started == 0 && (cur.status == 0 || cur.chaptersRead > 0)) cur.started = now;
                if (cur.status == 1 && cur.finished == 0) cur.finished = now;
                TrackerStore.put(ctx, mangaId, cur);
                if (onSaved != null) onSaved.run();
            })
            .setNeutralButton(e != null ? "Stop tracking" : null, (d, w) -> {
                TrackerStore.remove(ctx, mangaId);
                if (onSaved != null) onSaved.run();
            })
            .setNegativeButton("Cancel", null)
            .show();
    }

    private static String scoreText(int s) { return s == 0 ? "Score: not set" : "Score: " + s + " / 10"; }

    private static TextView label(Context c, String t) {
        TextView v = new TextView(c);
        v.setText(t);
        v.setPadding(0, SettingsKit.dp(c, 12), 0, 0);
        v.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(c, com.google.android.material.R.attr.colorOnSurfaceVariant));
        return v;
    }
}
