package com.fountainpdl.comifountain.util;

import com.fountainpdl.comifountain.data.model.Chapter;
import java.util.Locale;
import java.util.regex.Pattern;

/** Identifies "the same chapter" across sources: by number when it has one, otherwise by its title. */
public final class ChapterKey {

    private static final Pattern ZERO = Pattern.compile(
        "(?i)\\b(?:chapter|chap|ch|episode|ep)\\.?\\s*0+(?:\\.0+)?\\b");

    private ChapterKey() {}

    public static String of(Chapter c) {
        if (c.number > 0f || (c.title != null && ZERO.matcher(c.title).find()))
            return "n" + String.format(Locale.US, "%.2f", c.number);
        String t = TitleMatcher.key(c.title == null ? "" : c.title);
        if (!t.isEmpty()) return "t" + TitleMatcher.hash(t);
        return "r" + TitleMatcher.hash(c.getRawId() == null ? "" : c.getRawId());
    }
}
