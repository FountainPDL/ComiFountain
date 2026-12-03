package com.fountainpdl.comifountain.data.model;

/** A title as one source reported it (before it is merged into a unified title). */
public class SourceHit {
    public String sourceId;
    public String sourceName;
    public String rawId;
    public String title;
    public String cover;
    public String url;
    public java.util.List<String> altTitles = new java.util.ArrayList<>();

    public SourceHit() {}

    public SourceHit(String sourceId, String sourceName, String rawId, String title, String cover, String url) {
        this.sourceId = sourceId; this.sourceName = sourceName; this.rawId = rawId;
        this.title = title; this.cover = cover; this.url = url;
    }

    /** Builds a hit from a Manga returned by Source.search/browse/getMangaDetails. */
    public static SourceHit from(Manga m) {
        String raw = m.getRawId();
        SourceHit h = new SourceHit(m.sourceId, m.sourceName, raw, m.title, m.cover, m.url);
        if (m.altTitleList != null) h.altTitles.addAll(m.altTitleList);
        return h;
    }
}
