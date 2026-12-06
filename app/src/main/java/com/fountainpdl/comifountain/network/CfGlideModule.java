package com.fountainpdl.comifountain.network;

import android.content.Context;
import androidx.annotation.NonNull;
import com.bumptech.glide.Glide;
import com.bumptech.glide.GlideBuilder;
import com.bumptech.glide.Registry;
import com.bumptech.glide.annotation.GlideModule;
import com.bumptech.glide.integration.okhttp3.OkHttpUrlLoader;
import com.bumptech.glide.load.DecodeFormat;
import com.bumptech.glide.load.engine.cache.InternalCacheDiskCacheFactory;
import com.bumptech.glide.load.model.GlideUrl;
import com.bumptech.glide.module.AppGlideModule;
import com.bumptech.glide.request.RequestOptions;
import com.fountainpdl.comifountain.preference.AppPreferences;
import java.io.InputStream;

/**
 * Image loading: full-quality decoding, a big persistent disk cache (size is a setting) and the app's shared
 * OkHttp client, so images use the same cookies / Cloudflare clearance / browser identity as the sources.
 */
@GlideModule
public class CfGlideModule extends AppGlideModule {
    @Override
    public void applyOptions(@NonNull Context context, @NonNull GlideBuilder builder) {
        long mb = AppPreferences.getInstance(context).getImageCacheMb();
        builder.setDiskCache(new InternalCacheDiskCacheFactory(context, "images", mb * 1024L * 1024L));
        builder.setDefaultRequestOptions(new RequestOptions().format(DecodeFormat.PREFER_ARGB_8888));
    }

    @Override
    public void registerComponents(@NonNull Context context, @NonNull Glide glide, @NonNull Registry registry) {
        registry.replace(GlideUrl.class, InputStream.class, new OkHttpUrlLoader.Factory(HttpClient.get()));
    }

    @Override public boolean isManifestParsingEnabled() { return false; }
}

