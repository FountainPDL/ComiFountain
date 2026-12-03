package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.MangaSource;
import java.util.List;

@Dao
public interface MangaSourceDao {

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    long insertIgnore(MangaSource s);

    @Query("UPDATE manga_sources SET raw_id = :raw, url = :url, source_title = :title, cover = :cover " +
           "WHERE manga_id = :mangaId AND source_id = :sourceId")
    void updateInfo(String mangaId, String sourceId, String raw, String url, String title, String cover);

    @Query("UPDATE manga_sources SET chapter_count = :count, last_sync = :ts, failed = :failed " +
           "WHERE manga_id = :mangaId AND source_id = :sourceId")
    void updateSync(String mangaId, String sourceId, int count, long ts, boolean failed);

    @Query("UPDATE manga_sources SET failed = 1, last_sync = :ts WHERE manga_id = :mangaId AND source_id = :sourceId")
    void markFailed(String mangaId, String sourceId, long ts);

    @Query("SELECT * FROM manga_sources WHERE manga_id = :mangaId ORDER BY failed ASC, chapter_count DESC, priority ASC")
    List<MangaSource> getForManga(String mangaId);

    @Query("SELECT * FROM manga_sources WHERE manga_id = :mangaId ORDER BY failed ASC, chapter_count DESC, priority ASC")
    LiveData<List<MangaSource>> observeForManga(String mangaId);

    @Query("SELECT * FROM manga_sources WHERE manga_id = :mangaId AND source_id = :sourceId LIMIT 1")
    MangaSource get(String mangaId, String sourceId);

    @Query("DELETE FROM manga_sources WHERE manga_id = :mangaId AND source_id = :sourceId")
    void delete(String mangaId, String sourceId);
}
