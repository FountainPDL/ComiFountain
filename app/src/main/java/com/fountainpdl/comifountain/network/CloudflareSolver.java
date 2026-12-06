package com.fountainpdl.comifountain.network;

import android.annotation.SuppressLint;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.webkit.CookieManager;
import android.webkit.WebSettings;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import java.util.concurrent.atomic.AtomicBoolean;

/**
 * Same approach as Mihon: when a site answers with a Cloudflare "checking your browser" page, load the URL in a real
 * (hidden) WebView so Android's own browser engine runs the JavaScript challenge, then reuse the cookies it earned
 * (cf_clearance) for normal requests. This works for the automatic JS challenge only; an interactive CAPTCHA
 * (Turnstile "I am human" box) cannot be solved this way.
 */
public final class CloudflareSolver {
    private CloudflareSolver() {}

    private static final Object LOCK = new Object();
    private static final long TIMEOUT_MS = 40_000;

    /** Blocking; call from a network thread. Returns true once clearance cookies exist for the URL. */
    @SuppressLint("SetJavaScriptEnabled")
    public static boolean solve(Context ctx, String url) {
        synchronized (LOCK) {                        // one challenge at a time
            final Context app = ctx.getApplicationContext();
            final CountDownLatch latch = new CountDownLatch(1);
            final AtomicBoolean ok = new AtomicBoolean(false);
            final Handler main = new Handler(Looper.getMainLooper());
            final WebView[] holder = new WebView[1];
            final Runnable[] poll = new Runnable[1];

            main.post(() -> {
                try {
                    WebView wv = new WebView(app);
                    holder[0] = wv;
                    WebSettings st = wv.getSettings();
                    st.setJavaScriptEnabled(true);
                    st.setDomStorageEnabled(true);
                    st.setUserAgentString(HttpClient.UA);          // must equal the UA OkHttp sends, or the cookie is rejected
                    CookieManager.getInstance().setAcceptCookie(true);
                    wv.setWebViewClient(new WebViewClient());
                    final long start = System.currentTimeMillis();
                    poll[0] = () -> {
                        String cookies = CookieManager.getInstance().getCookie(url);
                        String title = wv.getTitle();
                        boolean challenge = title != null && (title.contains("Just a moment") || title.contains("Attention Required"));
                        if (cookies != null && cookies.contains("cf_clearance") && !challenge) { ok.set(true); latch.countDown(); return; }
                        if (System.currentTimeMillis() - start > TIMEOUT_MS) { latch.countDown(); return; }
                        main.postDelayed(poll[0], 700);
                    };
                    wv.loadUrl(url);
                    main.postDelayed(poll[0], 1500);
                } catch (Throwable t) { latch.countDown(); }
            });
            try { latch.await(TIMEOUT_MS + 5000, TimeUnit.MILLISECONDS); } catch (InterruptedException ignored) { }
            main.post(() -> {
                if (poll[0] != null) main.removeCallbacks(poll[0]);
                if (holder[0] != null) { try { holder[0].stopLoading(); holder[0].destroy(); } catch (Throwable ignored) { } }
            });
            return ok.get();
        }
    }
}

