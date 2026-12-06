package com.fountainpdl.comifountain.network;

import com.fountainpdl.comifountain.ComiFountainApp;
import java.io.File;
import java.util.concurrent.TimeUnit;
import okhttp3.Cache;
import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.Response;
import okhttp3.logging.HttpLoggingInterceptor;

public class HttpClient {
    /** One browser identity for every request (OkHttp, Glide, downloads, the Cloudflare WebView). */
    public static final String UA =
        "Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36";

    private static volatile OkHttpClient instance;

    public static OkHttpClient get() {
        if (instance == null) {
            synchronized (HttpClient.class) {
                if (instance == null) {
                    HttpLoggingInterceptor logging = new HttpLoggingInterceptor();
                    logging.setLevel(HttpLoggingInterceptor.Level.BASIC);
                    OkHttpClient.Builder b = new OkHttpClient.Builder()
                        .callTimeout(40, TimeUnit.SECONDS)
                        .connectTimeout(15, TimeUnit.SECONDS)
                        .readTimeout(30, TimeUnit.SECONDS)
                        .writeTimeout(30, TimeUnit.SECONDS)
                        .cookieJar(new WebViewCookieJar())
                        .addInterceptor(chain -> {
                            Request req = chain.request().newBuilder()
                                .header("User-Agent", UA)
                                .header("Accept-Language", "en-US,en;q=0.9")
                                .build();
                            return chain.proceed(req);
                        })
                        .addInterceptor(HttpClient::cloudflare)
                        .addInterceptor(logging);
                    try {   // 50 MB HTTP cache: repeated page / API requests are served from disk
                        File dir = new File(ComiFountainApp.getInstance().getCacheDir(), "http");
                        b.cache(new Cache(dir, 50L * 1024 * 1024));
                    } catch (Throwable ignored) { }
                    instance = b.build();
                }
            }
        }
        return instance;
    }

    private static Response cloudflare(okhttp3.Interceptor.Chain chain) throws java.io.IOException {
        Request req = chain.request();
        Response resp = chain.proceed(req);
        if ((resp.code() == 403 || resp.code() == 503) && isCloudflare(resp)) {
            String url = req.url().toString();
            resp.close();
            boolean solved = CloudflareSolver.solve(ComiFountainApp.getInstance(), url);
            if (solved) return chain.proceed(req);
            return chain.proceed(req);   // give the caller the real answer (it will report the failure)
        }
        return resp;
    }

    private static boolean isCloudflare(Response r) {
        String server = r.header("Server");
        return (server != null && server.toLowerCase().contains("cloudflare")) || r.header("cf-mitigated") != null;
    }
}

