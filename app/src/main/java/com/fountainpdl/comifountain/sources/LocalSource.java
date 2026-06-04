package com.fountainpdl.comifountain.sources;

import android.content.Context;
import android.net.Uri;
import androidx.documentfile.provider.DocumentFile;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.*;
import java.io.*;
import java.util.*;
import java.util.zip.*;

public class LocalSource implements Source {
    public static final String ID = "local";
    private final Context ctx;
    private Uri rootUri;

    public LocalSource(Context c) { ctx = c.getApplicationContext(); }
    public void setRootUri(Uri u) { rootUri = u; }
    public Uri  getRootUri()      { return rootUri; }

    @Override public String getId()        { return ID; }
    @Override public String getName()      { return "Local"; }
    @Override public String getLang()      { return "local"; }
    @Override public String getBaseUrl()   { return ""; }
    @Override public int    getIconResId() { return R.drawable.ic_source_local; }

    @Override public List<Manga> browse(int page) throws Exception {
        List<Manga> r = new ArrayList<>();
        if (rootUri == null) return r;
        DocumentFile root = safe(rootUri.toString());
        if (root == null || !root.isDirectory()) return r;
        DocumentFile[] kids = root.listFiles();
        if (kids == null) return r;
        for (DocumentFile k : kids) {
            try {
                if (k.isDirectory()) { Manga m = toManga(k); if (m != null) r.add(m); }
                else if (cbz(k.getName())) r.add(cbzManga(k));
            } catch (Exception e) { e.printStackTrace(); }
        }
        return r;
    }

    @Override public List<Manga> search(String q, int p) throws Exception {
        String ql = q.toLowerCase(); List<Manga> r = new ArrayList<>();
        for (Manga m : browse(p)) if (m.title != null && m.title.toLowerCase().contains(ql)) r.add(m);
        return r;
    }

    @Override public Manga getMangaDetails(String id) throws Exception {
        DocumentFile f = safe(raw(id));
        return f == null ? null : f.isDirectory() ? toManga(f) : cbzManga(f);
    }

    @Override public List<Chapter> getChapterList(String id) throws Exception {
        DocumentFile dir = safe(raw(id));
        if (dir == null || !dir.isDirectory()) return new ArrayList<>();
        List<Chapter> r = new ArrayList<>();
        DocumentFile[] kids = dir.listFiles();
        if (kids == null) return r;
        Arrays.sort(kids, (a,b) -> nat(a.getName(), b.getName()));
        int idx = 0;
        for (DocumentFile k : kids) {
            if (!k.isDirectory() && !cbz(k.getName())) continue;
            Chapter c = new Chapter(Chapter.buildId(ID, k.getUri().toString()),
                id, ID, k.getName(), num(k.getName()), k.lastModified());
            c.index = idx++;
            r.add(c);
        }
        return r;
    }

    @Override public List<Page> getPageList(String mangaId, String chapId) throws Exception {
        DocumentFile f = safe(raw(chapId));
        if (f == null) throw new Exception("Chapter not found");
        return f.isDirectory() ? pagesDir(f) : pagesCbz(f);
    }

    private DocumentFile safe(String uriStr) {
        if (uriStr == null || uriStr.isEmpty()) return null;
        try {
            Uri u = Uri.parse(uriStr);
            if ("content".equals(u.getScheme())) {
                try { DocumentFile f = DocumentFile.fromTreeUri(ctx, u);
                    if (f != null && f.exists()) return f; } catch (Exception ignored) {}
                try { DocumentFile f = DocumentFile.fromSingleUri(ctx, u);
                    if (f != null && f.exists()) return f; } catch (Exception ignored) {}
            } else if ("file".equals(u.getScheme())) {
                File file = new File(u.getPath());
                if (file.exists()) return DocumentFile.fromFile(file);
            }
        } catch (Exception e) { e.printStackTrace(); }
        return null;
    }

    private Manga toManga(DocumentFile dir) {
        if (dir == null) return null;
        String uri = dir.getUri().toString();
        Manga m = new Manga(Manga.buildId(ID,uri), dir.getName(), null, ID, getName());
        m.url = uri;
        DocumentFile[] kids = dir.listFiles();
        if (kids == null) return m;
        for (DocumentFile f : kids) {
            String n = f.getName() != null ? f.getName().toLowerCase() : "";
            if (n.startsWith("cover") && img(n)) { m.cover = f.getUri().toString(); return m; }
        }
        Arrays.sort(kids, (a,b) -> nat(a.getName(), b.getName()));
        for (DocumentFile f : kids) {
            if (f.isDirectory()) {
                DocumentFile[] inner = f.listFiles();
                if (inner != null) {
                    Arrays.sort(inner, (a,b) -> nat(a.getName(), b.getName()));
                    for (DocumentFile i : inner) {
                        if (img(i.getName())) { m.cover = i.getUri().toString(); return m; }
                    }
                }
            } else if (img(f.getName())) { m.cover = f.getUri().toString(); return m; }
        }
        return m;
    }

    private Manga cbzManga(DocumentFile f) {
        String t = f.getName();
        if (t != null && t.toLowerCase().endsWith(".cbz")) t = t.substring(0, t.length()-4);
        return new Manga(Manga.buildId(ID, f.getUri().toString()), t, null, ID, getName());
    }

    private List<Page> pagesDir(DocumentFile dir) {
        List<Page> r = new ArrayList<>();
        DocumentFile[] kids = dir.listFiles();
        if (kids == null) return r;
        Arrays.sort(kids, (a,b) -> nat(a.getName(), b.getName()));
        int idx = 0;
        for (DocumentFile f : kids) if (f.isFile() && img(f.getName()))
            r.add(new Page(idx++, null, f.getUri().toString()));
        return r;
    }

    private List<Page> pagesCbz(DocumentFile cbz) throws Exception {
        List<Page> r = new ArrayList<>();
        File cache = new File(ctx.getCacheDir(), "cbz_" + Math.abs(cbz.getName().hashCode()));
        cache.mkdirs();
        try (InputStream is = ctx.getContentResolver().openInputStream(cbz.getUri());
             ZipInputStream zis = new ZipInputStream(is)) {
            ZipEntry e;
            while ((e = zis.getNextEntry()) != null) {
                if (!e.isDirectory() && img(e.getName())) {
                    File out = new File(cache, new File(e.getName()).getName());
                    if (!out.exists()) {
                        try (FileOutputStream fos = new FileOutputStream(out)) {
                            byte[] buf = new byte[8192]; int n;
                            while ((n = zis.read(buf)) > 0) fos.write(buf, 0, n);
                        }
                    }
                }
                zis.closeEntry();
            }
        }
        File[] files = cache.listFiles();
        if (files == null) return r;
        Arrays.sort(files, (a,b) -> nat(a.getName(), b.getName()));
        int idx = 0;
        for (File f : files) if (img(f.getName())) r.add(new Page(idx++, null, f.getAbsolutePath()));
        return r;
    }

    private String raw(String id) {
        int c = id.indexOf(':'); return c >= 0 ? id.substring(c+1) : id;
    }
    private boolean cbz(String n) { return n != null && n.toLowerCase().endsWith(".cbz"); }
    private boolean img(String n) {
        if (n == null) return false; String l = n.toLowerCase();
        return l.endsWith(".jpg")||l.endsWith(".jpeg")||l.endsWith(".png")
             ||l.endsWith(".webp")||l.endsWith(".gif");
    }
    private float num(String n) {
        if (n == null) return 0;
        java.util.regex.Matcher m = java.util.regex.Pattern.compile("(\\d+\\.?\\d*)").matcher(n);
        if (m.find()) try { return Float.parseFloat(m.group(1)); } catch (Exception ignored) {}
        return 0;
    }
    private int nat(String a, String b) {
        if (a==null) a=""; if (b==null) b="";
        int i=0,j=0;
        while (i<a.length() && j<b.length()) {
            if (Character.isDigit(a.charAt(i)) && Character.isDigit(b.charAt(j))) {
                int na=0,nb=0;
                while (i<a.length()&&Character.isDigit(a.charAt(i))) na=na*10+(a.charAt(i++)-'0');
                while (j<b.length()&&Character.isDigit(b.charAt(j))) nb=nb*10+(b.charAt(j++)-'0');
                if (na!=nb) return Integer.compare(na,nb);
            } else { if (a.charAt(i)!=b.charAt(j)) return a.charAt(i)-b.charAt(j); i++; j++; }
        }
        return a.length()-b.length();
    }
}
