package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.UpdateItem;
import java.util.List;

@Dao
public interface ChapterDao {

    /** REPLACE wipes read state/bookmarks/downloads and cascades into history; only the backup restore uses it. */
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insertChapter(Chapter c);
    @Insert(onConflict = OnConflictStrategy.REPLACE) void insertChapters(List<Chapter> list);

    @Insert(onConflict = OnConflictStrategy.IGNORE) long insertIgnore(Chapter c);

    @Query("UPDATE chapters SET title = :title, number = :number, date = :date WHERE id = :id")
    void updateMeta(String id, String title, float number, long date);

    @Query("SELECT c.* FROM chapters c INNER JOIN chapter_sources s ON s.chapter_id = c.id " +
           "WHERE c.manga_id = :mangaId AND s.source_id = :sourceId ORDER BY c.number DESC")
    LiveData<List<Chapter>> getChaptersFromSource(String mangaId, String sourceId);
    @Update void updateChapter(Chapter c);
    @Delete void deleteChapter(Chapter c);

    @Query("DELETE FROM chapters WHERE manga_id = :mangaId")
    void deleteChaptersForManga(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId ORDER BY number DESC")
    LiveData<List<Chapter>> getChaptersForManga(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId ORDER BY number DESC")
    List<Chapter> getChaptersForMangaSync(String mangaId);

    @Query("SELECT * FROM chapters WHERE id = :id LIMIT 1")
    Chapter getChapterById(String id);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND is_read = 0 ORDER BY number ASC LIMIT 1")
    Chapter getFirstUnreadChapter(String mangaId);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND is_read = 0 AND last_page_read > 0 ORDER BY number DESC LIMIT 1")
    Chapter getResumeChapter(String mangaId);

    @Query("UPDATE chapters SET is_read = 1 WHERE id = :id")   void markRead(String id);
    @Query("UPDATE chapters SET is_read = 0 WHERE id = :id")   void markUnread(String id);
    @Query("UPDATE chapters SET is_read = 1 WHERE manga_id = :mangaId AND number < :number") void markPreviousRead(String mangaId, float number);
    @Query("UPDATE chapters SET is_read = 1 WHERE manga_id = :mangaId") void markAllRead(String mangaId);
    @Query("UPDATE chapters SET is_read = 0 WHERE manga_id = :mangaId") void markAllUnread(String mangaId);

    @Query("UPDATE chapters SET last_page_read = :page WHERE id = :id")
    void updateLastPageRead(String id, int page);

    @Query("UPDATE chapters SET last_page_read = :page, page_count = :total WHERE id = :id")
    void updateProgress(String id, int page, int total);

    @Query("UPDATE chapters SET bookmarked = :b WHERE id = :id")
    void setBookmark(String id, boolean b);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND bookmarked = 1 ORDER BY number DESC")
    LiveData<List<Chapter>> getBookmarkedChapters(String mangaId);

    @Query("UPDATE chapters SET downloaded_date = :ts, download_path = :path WHERE id = :id")
    void markDownloaded(String id, long ts, String path);

    @Query("UPDATE chapters SET downloaded_date = 0, download_path = NULL WHERE id = :id")
    void clearDownload(String id);

    @Query("SELECT * FROM chapters WHERE manga_id = :mangaId AND downloaded_date > 0")
    List<Chapter> getDownloadedChapters(String mangaId);

    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId")             int getTotalCount(String mangaId);
    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId AND is_read = 0") int getUnreadCount(String mangaId);
    @Query("SELECT chapters.*, manga.title AS manga_title, manga.cover AS manga_cover, manga.content_type AS content_type FROM chapters JOIN manga ON manga.id = chapters.manga_id " +
           "WHERE manga.in_library = 1 AND chapters.date > 0 ORDER BY chapters.date DESC, chapters.number DESC LIMIT 300")
    LiveData<List<UpdateItem>> observeRecentUpdates();

    @Query("SELECT chapters.*, manga.title AS manga_title, manga.content_type AS content_type FROM chapters JOIN manga ON manga.id = chapters.manga_id "
         + "WHERE chapters.downloaded_date > 0 ORDER BY manga.title COLLATE NOCASE, chapters.number")
    androidx.lifecycle.LiveData<List<com.fountainpdl.comifountain.data.model.DownloadedChapter>> observeDownloaded();

    @Query("SELECT COUNT(*) FROM chapters WHERE manga_id = :mangaId AND downloaded_date > 0") int getDownloadedCount(String mangaId);

    @Query("SELECT COUNT(*) FROM chapters c JOIN manga m ON m.id = c.manga_id WHERE m.in_library = 1 AND COALESCE(m.content_type,'manga') = :type")
    int countLibraryChapters(String type);
    @Query("SELECT COUNT(*) FROM chapters c JOIN manga m ON m.id = c.manga_id WHERE m.in_library = 1 AND c.is_read = 1 AND COALESCE(m.content_type,'manga') = :type")
    int countReadChapters(String type);
    @Query("SELECT COUNT(*) FROM chapters c JOIN manga m ON m.id = c.manga_id WHERE c.downloaded_date > 0 AND COALESCE(m.content_type,'manga') = :type")
    int countDownloaded(String type);
    @Query("SELECT c.download_path FROM chapters c JOIN manga m ON m.id = c.manga_id WHERE c.downloaded_date > 0 AND c.download_path IS NOT NULL AND COALESCE(m.content_type,'manga') = :type")
    List<String> downloadPaths(String type);
    @Query("SELECT date FROM chapters WHERE manga_id = :mangaId AND date > 0 ORDER BY date DESC LIMIT 8")
    List<Long> recentDates(String mangaId);

    @Query("SELECT manga_id, COUNT(*) AS n FROM chapters WHERE downloaded_date > 0 GROUP BY manga_id")
    LiveData<List<com.fountainpdl.comifountain.data.model.DownloadCount>> observeDownloadCounts();
}
