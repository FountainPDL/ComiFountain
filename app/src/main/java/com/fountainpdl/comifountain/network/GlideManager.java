package com.fountainpdl.comifountain.network;

import android.content.Context;
import android.net.Uri;
import android.widget.ImageView;
import com.bumptech.glide.Glide;
import com.bumptech.glide.load.engine.DiskCacheStrategy;
import com.bumptech.glide.load.model.GlideUrl;
import com.bumptech.glide.load.model.LazyHeaders;
import com.fountainpdl.comifountain.R;
import java.io.File;
import java.net.URI;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Centralised image loading. Handles content:// and file paths, and attaches the Referer/Origin a site needs
 * (many CDNs refuse hot-linked images). Every source registers its host so covers and pages "come from" the
 * right site even when the CDN lives on another domain.
 */
public class GlideManager {

    private static final String UA = "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36";
    /** host (e.g. "toonily.com") -> site base URL used as Referer. */
    private static final Map<String, String> HOST_REFERERS = new ConcurrentHashMap<>();

    /** Called by SourceManager for every source so images from its host get the right Referer. */
    public static void registerSite(String baseUrl) {
        String host = hostOf(baseUrl);
        if (host != null) HOST_REFERERS.put(host, originOf(baseUrl));
    }

    public static void loadCover(Context context, String url, ImageView into) {
        loadCover(context, url, into, null);
    }

    public static void loadCover(Context context, String url, ImageView into, String referer) {
        if (url == null || url.isEmpty()) {
            into.setImageResource(R.drawable.ic_manga_placeholder);
            return;
        }
        Glide.with(context)
            .load(target(url, referer))
            .placeholder(R.drawable.ic_manga_placeholder)
            .error(R.drawable.ic_manga_placeholder)
            .diskCacheStrategy(DiskCacheStrategy.ALL)
            .override(360, 540)          // covers are thumbnails: never decode them at full size
            .format(com.bumptech.glide.load.DecodeFormat.PREFER_RGB_565)
            .centerCrop()
            .into(into);
    }

    public static void loadPage(Context context, String url, ImageView into) {
        Glide.with(context)
            .load(target(url, null))
            .diskCacheStrategy(DiskCacheStrategy.ALL)
            .fitCenter()
            .into(into);
    }

    /** What to hand to Glide for a page/cover location: Uri, File or a GlideUrl carrying the right headers. */
    public static Object target(String pathOrUrl, String referer) {
        if (pathOrUrl == null) return null;
        if (pathOrUrl.startsWith("content://")) return Uri.parse(pathOrUrl);
        if (pathOrUrl.startsWith("/"))          return new File(pathOrUrl);
        return buildUrl(pathOrUrl, referer);
    }

    private static GlideUrl buildUrl(String url, String referer) {
        LazyHeaders.Builder headers = new LazyHeaders.Builder().addHeader("User-Agent", UA);
        String ref = referer != null && !referer.isEmpty() ? originOf(referer) : refererFor(url);
        if (ref != null) {
            headers.addHeader("Referer", ref + "/");
            headers.addHeader("Origin", ref);
        }
        return new GlideUrl(url, headers.build());
    }

    private static String refererFor(String url) {
        if (url.contains("allanime") || url.contains("allanimecdn") || url.contains("cdnjs"))
            return "https://allmanga.to";
        String host = hostOf(url);
        if (host != null) {
            // exact host, then parent domains (cdn.toonily.com -> toonily.com)
            String h = host;
            while (h.contains(".")) {
                String ref = HOST_REFERERS.get(h);
                if (ref != null) return ref;
                h = h.substring(h.indexOf('.') + 1);
            }
        }
        return originOf(url); // same-origin Referer is accepted by most CDNs
    }

    private static String hostOf(String url) {
        try { return URI.create(url).getHost(); } catch (Exception e) { return null; }
    }

    private static String originOf(String url) {
        try {
            URI u = URI.create(url);
            if (u.getScheme() == null || u.getHost() == null) return null;
            return u.getScheme() + "://" + u.getHost() + (u.getPort() > 0 ? ":" + u.getPort() : "");
        } catch (Exception e) { return null; }
    }
}
