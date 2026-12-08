package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;
import androidx.room.Embedded;

/** A downloaded chapter together with its title's name (query result, not a table). */
public class DownloadedChapter {
    @Embedded public Chapter chapter;
    @ColumnInfo(name = "manga_title") public String mangaTitle;
    @ColumnInfo(name = "content_type") public String contentType;
}
