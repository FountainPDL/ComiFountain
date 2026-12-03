package com.fountainpdl.comifountain.search;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Manga;
import java.util.List;
import java.util.concurrent.*;

/** Refreshes the chapter lists of every library title from all of its sources. */
public class LibraryUpdater {

    public interface Done { void onDone(int titles, int chaptersAdded); }

    private static final ExecutorService EXEC = Executors.newSingleThreadExecutor();
    private final MangaRepository repo;
    private final TitleSourceSync sync;

    public LibraryUpdater(Context ctx, MangaRepository repo) {
        this.repo = repo;
        this.sync = new TitleSourceSync(ctx.getApplicationContext(), repo);
    }

    public void run(Done done) {
        EXEC.execute(() -> {
            List<Manga> lib = repo.getLibraryBlocking();
            int added = 0;
            for (Manga m : lib) {
                int before = repo.getChaptersBlocking(m.id).size();
                try { sync.refreshChapters(m.id); } catch (Exception ignored) { }
                added += Math.max(0, repo.getChaptersBlocking(m.id).size() - before);
            }
            final int n = lib.size(), a = added;
            if (done != null) new Handler(Looper.getMainLooper()).post(() -> done.onDone(n, a));
        });
    }
}
