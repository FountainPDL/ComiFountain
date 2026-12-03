package com.fountainpdl.comifountain.sources;

import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.data.model.Page;
import java.util.List;

public interface Source {
    String getId();
    String getName();
    String getLang();
    String getBaseUrl();
    int    getIconResId();

    /** 18+ site: hidden (and not searched) unless "Show 18+ content" is on in Settings. */
    default boolean isNsfw() { return false; }

    /** Whether the global (all-sources) search should query this source. */
    default boolean supportsGlobalSearch() { return true; }

    /** See ContentType: decides the Library page and which reader opens. */
    default String getContentType() { return ContentType.MANGA; }

    /** Novel sources: the readable HTML of one chapter (raw ids as given by getChapterList). */
    default String getChapterText(String mangaRawId, String chapterRawId) throws Exception {
        throw new UnsupportedOperationException(getName() + " has no text chapters");
    }

    List<Manga>   browse(int page) throws Exception;
    List<Manga>   search(String query, int page) throws Exception;
    Manga         getMangaDetails(String mangaId) throws Exception;
    List<Chapter> getChapterList(String mangaId) throws Exception;
    List<Page>    getPageList(String mangaId, String chapterId) throws Exception;
}
