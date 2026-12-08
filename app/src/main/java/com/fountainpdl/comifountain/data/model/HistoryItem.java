package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** Latest read chapter of a title (query result for the History list). */
public class HistoryItem {
    @Embedded public HistoryEntry entry;
    @ColumnInfo(name = "manga_title")     public String mangaTitle;
    @ColumnInfo(name = "manga_cover")     public String mangaCover;
    @ColumnInfo(name = "content_type")     public String contentType;
    @ColumnInfo(name = "chapter_title")   public String chapterTitle;
    @ColumnInfo(name = "chapter_number")  public float  chapterNumber;

    public String chapterName() {
        if (chapterTitle != null && !chapterTitle.isEmpty() && !chapterTitle.equals(String.valueOf(chapterNumber))) return chapterTitle;
        return chapterNumber == (int) chapterNumber ? "Chapter " + (int) chapterNumber : "Chapter " + chapterNumber;
    }
}
