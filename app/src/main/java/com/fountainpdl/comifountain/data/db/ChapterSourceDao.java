package com.fountainpdl.comifountain.data.db;

import androidx.lifecycle.LiveData;
import androidx.room.*;
import com.fountainpdl.comifountain.data.model.ChapterSource;
import com.fountainpdl.comifountain.data.model.ChapterSourceCount;
import java.util.List;

@Dao
public interface ChapterSourceDao {

    @Insert(onConflict = OnConflictStrategy.IGNORE)
    long insertIgnore(ChapterSource s);

    @Query("UPDATE chapter_sources SET raw_chapter_id = :raw, title = :title, date = :date " +
           "WHERE chapter_id = :chapterId AND source_id = :sourceId")
    void update(String chapterId, String sourceId, String raw, String title, long date);

    @Query("SELECT * FROM chapter_sources WHERE chapter_id = :chapterId")
    List<ChapterSource> getForChapter(String chapterId);

    @Query("SELECT chapter_id AS chapterId, COUNT(*) AS cnt FROM chapter_sources " +
           "WHERE chapter_id IN (SELECT id FROM chapters WHERE manga_id = :mangaId) GROUP BY chapter_id")
    LiveData<List<ChapterSourceCount>> observeCounts(String mangaId);
}
