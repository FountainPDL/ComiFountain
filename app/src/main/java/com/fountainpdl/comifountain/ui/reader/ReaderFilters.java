package com.fountainpdl.comifountain.ui.reader;

import android.graphics.ColorMatrix;
import android.graphics.ColorMatrixColorFilter;
import android.widget.ImageView;

/** Grayscale / invert colour filters shared by every reading mode. */
final class ReaderFilters {
    private ReaderFilters() {}

    static void apply(ImageView iv, boolean grayscale, boolean invert) {
        if (!grayscale && !invert) { iv.clearColorFilter(); return; }
        ColorMatrix cm = new ColorMatrix();
        if (grayscale) cm.setSaturation(0);
        if (invert) {
            ColorMatrix inv = new ColorMatrix(new float[]{
                -1, 0, 0, 0, 255,
                 0,-1, 0, 0, 255,
                 0, 0,-1, 0, 255,
                 0, 0, 0, 1, 0});
            cm.postConcat(inv);
        }
        iv.setColorFilter(new ColorMatrixColorFilter(cm));
    }
}
