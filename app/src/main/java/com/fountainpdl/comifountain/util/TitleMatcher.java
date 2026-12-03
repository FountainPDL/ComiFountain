package com.fountainpdl.comifountain.util;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.text.Normalizer;
import java.util.Arrays;
import java.util.HashSet;
import java.util.LinkedHashSet;
import java.util.Set;
import java.util.regex.Pattern;

/**
 * Decides whether two source titles are the same work. This is what lets one library entry (and one search
 * result) stand for a title that several sources carry under slightly different names.
 */
public final class TitleMatcher {

    /** At or above this two titles are treated as the same work (digits must also agree, see sameTitle). */
    public static final double SAME_TITLE = 0.92;

    private static final Pattern BRACKETS = Pattern.compile("[(\\[{][^)\\]}]*[)\\]}]");
    private static final Pattern MARKS    = Pattern.compile("\\p{M}+");
    private static final Pattern NON_WORD = Pattern.compile("[^\\p{L}\\p{N}\\s]");
    private static final Pattern SPACES   = Pattern.compile("\\s+");
    private static final Pattern DIGITS   = Pattern.compile("\\d+");
    private static final Set<String> STOP = new HashSet<>(Arrays.asList("the", "a", "an", "of", "and", "to", "in"));

    private TitleMatcher() {}

    /** Lower-case, accent-free, no "(Official)"-style tags, punctuation collapsed to single spaces. */
    public static String normalize(String title) {
        if (title == null) return "";
        String s = Normalizer.normalize(title, Normalizer.Form.NFD);
        s = MARKS.matcher(s).replaceAll("");
        s = s.toLowerCase(java.util.Locale.ROOT);
        s = BRACKETS.matcher(s).replaceAll(" ");
        s = s.replace("&", " and ");
        s = NON_WORD.matcher(s).replaceAll(" ");
        return SPACES.matcher(s).replaceAll(" ").trim();
    }

    private static Set<String> tokens(String normalized) {
        Set<String> out = new LinkedHashSet<>();
        if (normalized.isEmpty()) return out;
        for (String t : normalized.split(" ")) if (!STOP.contains(t)) out.add(t);
        return out;
    }

    /** Stable key: normalised title without stop words or spaces ("The Tower of God" == "Tower of God"). */
    public static String key(String title) {
        String n = normalize(title);
        StringBuilder sb = new StringBuilder();
        for (String t : tokens(n)) sb.append(t);
        return sb.length() > 0 ? sb.toString() : n.replace(" ", "");
    }

    /** 0.0 (unrelated) .. 1.0 (identical once normalised). */
    public static double similarity(String a, String b) {
        String na = normalize(a), nb = normalize(b);
        if (na.isEmpty() || nb.isEmpty()) return 0.0;
        if (na.equals(nb)) return 1.0;
        Set<String> ta = tokens(na), tb = tokens(nb);
        double jaccard = 0.0;
        if (!ta.isEmpty() && !tb.isEmpty()) {
            Set<String> inter = new HashSet<>(ta); inter.retainAll(tb);
            Set<String> union = new HashSet<>(ta); union.addAll(tb);
            jaccard = (double) inter.size() / union.size();
        }
        double edit = 1.0 - (double) levenshtein(na, nb) / Math.max(na.length(), nb.length());
        return Math.max(jaccard, edit);
    }

    /** Same work? Numbers must match exactly so "Naruto 2" and "Naruto" (or season 2 vs 3) never merge. */
    public static boolean sameTitle(String a, String b) {
        String na = normalize(a), nb = normalize(b);
        if (na.isEmpty() || nb.isEmpty()) return false;
        if (key(a).equals(key(b))) return true;
        if (!numbers(na).equals(numbers(nb))) return false;
        return similarity(a, b) >= SAME_TITLE;
    }

    private static Set<String> numbers(String normalized) {
        Set<String> out = new HashSet<>();
        java.util.regex.Matcher m = DIGITS.matcher(normalized);
        while (m.find()) out.add(m.group().replaceFirst("^0+(?=\\d)", ""));
        return out;
    }

    /** Id of a unified library title, e.g. "t:3f2a9c1d8e7b6a50". */
    public static String unifiedId(String title) { return unifiedId(title, null); }

    /** A manga and a novel with the same name are different works, so non-manga types are part of the hash. */
    public static String unifiedId(String title, String contentType) {
        boolean manga = contentType == null || contentType.isEmpty() || "manga".equals(contentType);
        return "t:" + hash(manga ? key(title) : contentType + "|" + key(title));
    }

    /** First 16 hex chars of SHA-1. */
    public static String hash(String value) {
        try {
            byte[] d = MessageDigest.getInstance("SHA-1").digest(value.getBytes(StandardCharsets.UTF_8));
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < 8; i++) sb.append(String.format("%02x", d[i]));
            return sb.toString();
        } catch (Exception e) {
            return Integer.toHexString(value.hashCode());
        }
    }

    private static int levenshtein(String a, String b) {
        int[] prev = new int[b.length() + 1];
        int[] cur  = new int[b.length() + 1];
        for (int j = 0; j <= b.length(); j++) prev[j] = j;
        for (int i = 1; i <= a.length(); i++) {
            cur[0] = i;
            for (int j = 1; j <= b.length(); j++) {
                int cost = a.charAt(i - 1) == b.charAt(j - 1) ? 0 : 1;
                cur[j] = Math.min(Math.min(cur[j - 1] + 1, prev[j] + 1), prev[j - 1] + cost);
            }
            int[] t = prev; prev = cur; cur = t;
        }
        return prev[b.length()];
    }

    /** True when any name in A is the same work as any name in B. */
    public static boolean anyMatch(java.util.Collection<String> a, java.util.Collection<String> b) {
        for (String x : a) for (String y : b) if (sameTitle(x, y)) return true;
        return false;
    }

    /** Distinctive words of a title, used to find merge candidates without comparing every pair. */
    public static Set<String> indexTokens(String title) {
        Set<String> out = new HashSet<>();
        for (String t : tokens(normalize(title))) if (t.length() > 2) out.add(t);
        return out;
    }
}
