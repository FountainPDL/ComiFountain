package com.fountainpdl.comifountain.network;

import android.webkit.CookieManager;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import okhttp3.Cookie;
import okhttp3.CookieJar;
import okhttp3.HttpUrl;

/** Shares cookies between OkHttp and Android's WebView, so a Cloudflare clearance earned in the WebView is used by every request. */
public class WebViewCookieJar implements CookieJar {
    @Override public void saveFromResponse(HttpUrl url, List<Cookie> cookies) {
        try {
            CookieManager cm = CookieManager.getInstance();
            for (Cookie c : cookies) cm.setCookie(url.toString(), c.toString());
        } catch (Throwable ignored) { }
    }

    @Override public List<Cookie> loadForRequest(HttpUrl url) {
        try {
            String raw = CookieManager.getInstance().getCookie(url.toString());
            if (raw == null || raw.isEmpty()) return Collections.emptyList();
            List<Cookie> out = new ArrayList<>();
            for (String part : raw.split(";")) {
                Cookie c = Cookie.parse(url, part.trim());
                if (c != null) out.add(c);
            }
            return out;
        } catch (Throwable t) { return Collections.emptyList(); }
    }
}

