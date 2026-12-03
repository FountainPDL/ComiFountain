package com.fountainpdl.comifountain.data.model;

import androidx.annotation.NonNull;
import androidx.room.ColumnInfo;
import androidx.room.Entity;
import androidx.room.ForeignKey;
import androidx.room.Ignore;
import androidx.room.Index;

/** Which sources have a given (merged) chapter, and under which raw id each one knows it. */
@Entity(
    tableName = "chapter_sources",
    primaryKeys = {"chapter_id", "source_id"},
    foreignKeys = @ForeignKey(
        entity = Chapter.class, parentColumns = "id", childColumns = "chapter_id",
        onDelete = ForeignKey.CASCADE),
    indices = @Index("chapter_id")
)
public class ChapterSource {

    @NonNull @ColumnInfo(name = "chapter_id") public String chapterId = "";
    @NonNull @ColumnInfo(name = "source_id")  public String sourceId  = "";
    @ColumnInfo(name = "raw_chapter_id")      public String rawChapterId;
    @ColumnInfo(name = "title")               public String title;
    @ColumnInfo(name = "date")                public long   date;

    public ChapterSource() {}

    @Ignore
    public ChapterSource(String chapterId, String sourceId, String rawChapterId, String title, long date) {
        this.chapterId    = chapterId;
        this.sourceId     = sourceId;
        this.rawChapterId = rawChapterId;
        this.title        = title;
        this.date         = date;
    }
}
