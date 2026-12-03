package com.fountainpdl.comifountain.sources;

/** What a source's titles are. Each type gets its own page in the Library and its own reader. */
public final class ContentType {
    public static final String MANGA   = "manga";
    /** Adult image galleries (one gallery = one title with one chapter). Always behind the 18+ switch. */
    public static final String GALLERY = "gallery";
    /** Text novels (chapters are HTML text, read in the novel reader). */
    public static final String NOVEL   = "novel";

    private ContentType() {}

    public static String normalize(String t) { return t == null || t.isEmpty() ? MANGA : t; }

    public static String label(String t) {
        switch (normalize(t)) {
            case GALLERY: return "Galleries";
            case NOVEL:   return "Novels";
            default:      return "Manga";
        }
    }
}
