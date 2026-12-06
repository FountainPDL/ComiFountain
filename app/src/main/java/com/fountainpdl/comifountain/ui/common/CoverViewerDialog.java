package com.fountainpdl.comifountain.ui.common;

import android.app.Dialog;
import android.content.Intent;
import android.net.Uri;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.view.Window;
import android.widget.Button;
import android.widget.FrameLayout;
import android.widget.LinearLayout;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.DialogFragment;
import androidx.fragment.app.FragmentManager;
import com.bumptech.glide.Glide;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.network.GlideManager;
import com.github.chrisbanes.photoview.PhotoView;
import java.io.File;
import java.io.FileInputStream;
import java.io.InputStream;
import java.io.OutputStream;

/** Full-screen poster: pinch to zoom, "Save" writes the full image to a place you pick, "Share" sends it elsewhere. */
public class CoverViewerDialog extends DialogFragment {

    private static final String A_URL = "url", A_TITLE = "title", A_REF = "ref";
    private File cached;
    private ActivityResultLauncher<String> saver;

    public static void show(FragmentManager fm, String url, String title, String referer) {
        CoverViewerDialog d = new CoverViewerDialog();
        Bundle b = new Bundle();
        b.putString(A_URL, url); b.putString(A_TITLE, title); b.putString(A_REF, referer);
        d.setArguments(b);
        d.show(fm, "cover_viewer");
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        setStyle(STYLE_NORMAL, com.google.android.material.R.style.ThemeOverlay_Material3_Dialog);
        saver = registerForActivityResult(new ActivityResultContracts.CreateDocument("image/jpeg"), uri -> { if (uri != null) write(uri); });
    }

    @NonNull @Override
    public Dialog onCreateDialog(@Nullable Bundle s) {
        Dialog d = new Dialog(requireContext(), android.R.style.Theme_Black_NoTitleBar_Fullscreen);
        d.requestWindowFeature(Window.FEATURE_NO_TITLE);
        return d;
    }

    @Nullable @Override
    public View onCreateView(@NonNull android.view.LayoutInflater inf, @Nullable ViewGroup c, @Nullable Bundle s) {
        android.content.Context ctx = requireContext();
        FrameLayout root = new FrameLayout(ctx);
        root.setBackgroundColor(ctx.getColor(R.color.cf_reader_black));
        PhotoView pv = new PhotoView(ctx);
        root.addView(pv, new FrameLayout.LayoutParams(-1, -1));

        LinearLayout bar = new LinearLayout(ctx);
        bar.setOrientation(LinearLayout.HORIZONTAL);
        bar.setGravity(Gravity.CENTER);
        bar.setBackgroundColor(ctx.getColor(R.color.cf_scrim_strong));
        int p = Math.round(12 * ctx.getResources().getDisplayMetrics().density);
        bar.setPadding(p, p, p, p);
        bar.addView(button(ctx, "Save to device", v -> save()));
        bar.addView(button(ctx, "Share", v -> share()));
        bar.addView(button(ctx, "Close", v -> dismiss()));
        FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(-1, -2, Gravity.BOTTOM);
        root.addView(bar, lp);
        pv.setOnClickListener(v -> bar.setVisibility(bar.getVisibility() == View.VISIBLE ? View.GONE : View.VISIBLE));

        String url = requireArguments().getString(A_URL);
        Glide.with(this).load(GlideManager.target(url, requireArguments().getString(A_REF)))
            .override(com.bumptech.glide.request.target.Target.SIZE_ORIGINAL).into(pv);
        // also keep a file copy for save/share
        new Thread(() -> {
            try {
                File f = Glide.with(ctx.getApplicationContext()).downloadOnly()
                    .load(GlideManager.target(url, requireArguments().getString(A_REF))).submit().get();
                cached = f;
            } catch (Throwable ignored) { }
        }).start();
        return root;
    }

    private Button button(android.content.Context ctx, String text, View.OnClickListener l) {
        Button b = new Button(ctx, null, android.R.attr.buttonBarButtonStyle);
        b.setText(text);
        b.setTextColor(ctx.getColor(R.color.cf_on_scrim));
        b.setOnClickListener(l);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        b.setLayoutParams(lp);
        return b;
    }

    private String fileName() {
        String t = requireArguments().getString(A_TITLE);
        return (t == null ? "cover" : t.replaceAll("[^a-zA-Z0-9._ -]", "_")) + ".jpg";
    }

    private void save() {
        if (cached == null) { ToastManager.show(requireContext(), "Still loading the image…"); return; }
        saver.launch(fileName());
    }

    private void write(Uri uri) {
        try (InputStream in = new FileInputStream(cached);
             OutputStream out = requireContext().getContentResolver().openOutputStream(uri)) {
            byte[] buf = new byte[16384]; int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
            ToastManager.show(requireContext(), "Saved");
        } catch (Exception e) { ToastManager.show(requireContext(), "Could not save: " + e.getMessage()); }
    }

    private void share() {
        if (cached == null) { ToastManager.show(requireContext(), "Still loading the image…"); return; }
        try {
            File dir = new File(requireContext().getCacheDir(), "shared"); dir.mkdirs();
            File out = new File(dir, "cover.jpg");
            try (InputStream in = new FileInputStream(cached); java.io.FileOutputStream fo = new java.io.FileOutputStream(out)) {
                byte[] buf = new byte[16384]; int n; while ((n = in.read(buf)) > 0) fo.write(buf, 0, n);
            }
            Uri uri = androidx.core.content.FileProvider.getUriForFile(requireContext(), requireContext().getPackageName() + ".provider", out);
            Intent i = new Intent(Intent.ACTION_SEND);
            i.setType("image/jpeg"); i.putExtra(Intent.EXTRA_STREAM, uri); i.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION);
            startActivity(Intent.createChooser(i, "Share cover"));
        } catch (Exception e) { ToastManager.show(requireContext(), "Could not share: " + e.getMessage()); }
    }
}

