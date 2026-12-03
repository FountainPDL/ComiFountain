package com.fountainpdl.comifountain.ui.reader;

import android.graphics.Bitmap;
import androidx.annotation.NonNull;
import com.bumptech.glide.load.engine.bitmap_recycle.BitmapPool;
import com.bumptech.glide.load.resource.bitmap.BitmapTransformation;
import java.nio.charset.Charset;
import java.security.MessageDigest;

/** Trims near-uniform margins (white or black) around a page; never removes more than 22% per side. */
public class CropBordersTransformation extends BitmapTransformation {
    private static final String ID = "com.fountainpdl.comifountain.CropBorders.v1";
    private static final int TOLERANCE = 28, STEP = 3;

    @Override
    protected Bitmap transform(@NonNull BitmapPool pool, @NonNull Bitmap src, int outW, int outH) {
        int w = src.getWidth(), h = src.getHeight();
        if (w < 60 || h < 60) return src;
        int bg = src.getPixel(2, 2);
        int maxX = (int) (w * 0.22f), maxY = (int) (h * 0.22f);

        int top = 0;
        while (top < maxY && rowIsBlank(src, top, bg)) top++;
        int bottom = 0;
        while (bottom < maxY && rowIsBlank(src, h - 1 - bottom, bg)) bottom++;
        int left = 0;
        while (left < maxX && colIsBlank(src, left, bg)) left++;
        int right = 0;
        while (right < maxX && colIsBlank(src, w - 1 - right, bg)) right++;

        if (top + bottom + left + right < 6) return src;
        int nw = w - left - right, nh = h - top - bottom;
        if (nw < 40 || nh < 40) return src;
        return Bitmap.createBitmap(src, left, top, nw, nh);
    }

    private static boolean rowIsBlank(Bitmap b, int y, int bg) {
        for (int x = 0; x < b.getWidth(); x += STEP) if (differs(b.getPixel(x, y), bg)) return false;
        return true;
    }

    private static boolean colIsBlank(Bitmap b, int x, int bg) {
        for (int y = 0; y < b.getHeight(); y += STEP) if (differs(b.getPixel(x, y), bg)) return false;
        return true;
    }

    private static boolean differs(int a, int b) {
        return Math.abs(((a >> 16) & 255) - ((b >> 16) & 255)) > TOLERANCE
            || Math.abs(((a >> 8) & 255) - ((b >> 8) & 255)) > TOLERANCE
            || Math.abs((a & 255) - (b & 255)) > TOLERANCE;
    }

    @Override public boolean equals(Object o) { return o instanceof CropBordersTransformation; }
    @Override public int hashCode() { return ID.hashCode(); }
    @Override public void updateDiskCacheKey(@NonNull MessageDigest md) { md.update(ID.getBytes(Charset.forName("UTF-8"))); }
}
