package com.fountainpdl.comifountain.track;

import android.content.Context;
import android.content.SharedPreferences;
import org.json.JSONObject;

/**
 * Local reading tracker (Mihon's tracking, without an online account): a status, a score and the chapter you are up
 * to for each title. Kept in its own preferences file so it never touches the library database.
 * Progress moves forward by itself when you finish a chapter of a tracked title.
 */
public final class TrackerStore {
    public static final String[] STATUSES = {"Reading", "Completed", "On hold", "Dropped", "Plan to read"};

    public static class Entry {
        public int status = 0;       // index into STATUSES
        public int score = 0;        // 0 = none, 1..10
        public int chaptersRead = 0;
        public long started, finished;
        public String summary() {
            StringBuilder sb = new StringBuilder(STATUSES[Math.max(0, Math.min(STATUSES.length - 1, status))]);
            if (chaptersRead > 0) sb.append(" · ch. ").append(chaptersRead);
            if (score > 0) sb.append(" · ").append(score).append("/10");
            return sb.toString();
        }
    }

    private TrackerStore() {}
    private static SharedPreferences sp(Context c) { return c.getApplicationContext().getSharedPreferences("cf_tracking", Context.MODE_PRIVATE); }

    public static Entry get(Context c, String mangaId) {
        String raw = sp(c).getString(mangaId, null);
        if (raw == null) return null;
        try {
            JSONObject o = new JSONObject(raw);
            Entry e = new Entry();
            e.status = o.optInt("status"); e.score = o.optInt("score"); e.chaptersRead = o.optInt("read");
            e.started = o.optLong("started"); e.finished = o.optLong("finished");
            return e;
        } catch (Exception ex) { return null; }
    }

    public static void put(Context c, String mangaId, Entry e) {
        try {
            JSONObject o = new JSONObject();
            o.put("status", e.status).put("score", e.score).put("read", e.chaptersRead)
             .put("started", e.started).put("finished", e.finished);
            sp(c).edit().putString(mangaId, o.toString()).apply();
        } catch (Exception ignored) { }
    }

    /** All tracking entries as {mangaId: {status, score, read, started, finished}} JSON (for backups). */
    public static String exportAll(Context c) {
        JSONObject all = new JSONObject();
        for (java.util.Map.Entry<String, ?> e : sp(c).getAll().entrySet()) {
            try { if (e.getValue() instanceof String) all.put(e.getKey(), new JSONObject((String) e.getValue())); } catch (Exception ignored) { }
        }
        return all.toString();
    }

    /** Merges entries from a backup; entries already on this device win. */
    public static void importAll(Context c, String json) {
        try {
            JSONObject all = new JSONObject(json);
            SharedPreferences.Editor ed = sp(c).edit();
            java.util.Iterator<String> it = all.keys();
            while (it.hasNext()) {
                String id = it.next();
                if (!sp(c).contains(id)) ed.putString(id, all.getJSONObject(id).toString());
            }
            ed.apply();
        } catch (Exception ignored) { }
    }

    public static void remove(Context c, String mangaId) { sp(c).edit().remove(mangaId).apply(); }

    /** Called when a chapter is finished: moves a tracked title's progress forward (never backwards). */
    public static void onChapterRead(Context c, String mangaId, float chapterNumber) {
        Entry e = get(c, mangaId);
        if (e == null) return;
        int n = (int) Math.floor(chapterNumber);
        if (n > e.chaptersRead) e.chaptersRead = n;
        if (e.started == 0) e.started = System.currentTimeMillis();
        if (e.status == 4) e.status = 0;     // "Plan to read" becomes "Reading" once you read something
        put(c, mangaId, e);
    }
}
