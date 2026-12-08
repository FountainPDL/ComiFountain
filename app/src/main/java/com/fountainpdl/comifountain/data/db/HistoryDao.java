package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.HistoryEntry;
import java.util.List;

@Dao
public interface HistoryDao {
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insert(HistoryEntry h);
    @Query("DELETE FROM history WHERE manga_id = :mangaId") void clearForManga(String mangaId);
    @Query("DELETE FROM history") void clearAll();
    @Query("SELECT * FROM history ORDER BY read_at DESC LIMIT 200")
    LiveData<List<HistoryEntry>> getRecent();
    @Query("SELECT h.*, m.title AS manga_title, m.cover AS manga_cover, m.content_type AS content_type, c.title AS chapter_title, c.number AS chapter_number " +
           "FROM history h JOIN manga m ON m.id = h.manga_id JOIN chapters c ON c.id = h.chapter_id " +
           "WHERE h.read_at = (SELECT MAX(read_at) FROM history WHERE manga_id = h.manga_id) " +
           "GROUP BY h.manga_id ORDER BY h.read_at DESC LIMIT 200")
    LiveData<List<com.fountainpdl.comifountain.data.model.HistoryItem>> getRecentItems();
    @Query("DELETE FROM history WHERE id = :id") void deleteById(int id);
    @Query("SELECT * FROM history WHERE manga_id = :mangaId ORDER BY read_at DESC")
    List<HistoryEntry> getForManga(String mangaId);
    @Query("SELECT * FROM history WHERE chapter_id = :chapterId ORDER BY read_at DESC LIMIT 1")
    HistoryEntry getForChapter(String chapterId);

    @Query("SELECT COUNT(*) FROM history h JOIN manga m ON m.id = h.manga_id WHERE COALESCE(m.content_type,'manga') = :type")
    int countByType(String type);
    @Query("SELECT COUNT(DISTINCT date(h.read_at / 1000, 'unixepoch', 'localtime')) FROM history h JOIN manga m ON m.id = h.manga_id WHERE COALESCE(m.content_type,'manga') = :type")
    int readingDaysByType(String type);
}
