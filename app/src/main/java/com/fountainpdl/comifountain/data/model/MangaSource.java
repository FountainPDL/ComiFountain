package com.fountainpdl.comifountain.data.model;

import androidx.annotation.NonNull;
import androidx.room.ColumnInfo;
import androidx.room.Entity;
import androidx.room.ForeignKey;
import androidx.room.Index;

/**
 * One place a title can be read. A unified title ("t:<hash>") owns many of these, so the library holds a
 * single entry per work while each source stays selectable (streaming-style: pick the "server").
 */
@Entity(
    tableName = "manga_sources",
    primaryKeys = {"manga_id", "source_id"},
    foreignKeys = @ForeignKey(
        entity = Manga.class, parentColumns = "id", childColumns = "manga_id",
        onDelete = ForeignKey.CASCADE),
    indices = @Index("manga_id")
)
public class MangaSource {

    @NonNull @ColumnInfo(name = "manga_id")  public String mangaId  = "";
    @NonNull @ColumnInfo(name = "source_id") public String sourceId = "";
    /** The id this source uses for the title (what Source.getMangaDetails / getChapterList expect). */
    @ColumnInfo(name = "raw_id")        public String rawId;
    @ColumnInfo(name = "url")           public String url;
    @ColumnInfo(name = "source_title")  public String sourceTitle;
    @ColumnInfo(name = "cover")         public String cover;
    @ColumnInfo(name = "chapter_count") public int    chapterCount;
    @ColumnInfo(name = "last_sync")     public long   lastSync;
    @ColumnInfo(name = "failed")        public boolean failed;
    @ColumnInfo(name = "priority")      public int    priority;

    public MangaSource() {}
}
