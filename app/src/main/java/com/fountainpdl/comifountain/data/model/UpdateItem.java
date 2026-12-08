package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** A chapter of a library title plus the title's name/cover (query result for the Updates list). */
public class UpdateItem {
    @Embedded public Chapter chapter;
    @ColumnInfo(name = "manga_title") public String mangaTitle;
    @ColumnInfo(name = "manga_cover") public String mangaCover;
    @ColumnInfo(name = "content_type") public String contentType;
}
