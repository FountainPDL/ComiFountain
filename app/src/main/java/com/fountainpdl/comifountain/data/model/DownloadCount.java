package com.fountainpdl.comifountain.data.model;

import androidx.room.ColumnInfo;

/** Number of downloaded chapters of one title (for the library's downloaded badge). */
public class DownloadCount {
    @ColumnInfo(name = "manga_id") public String mangaId;
    @ColumnInfo(name = "n")        public int n;
}
