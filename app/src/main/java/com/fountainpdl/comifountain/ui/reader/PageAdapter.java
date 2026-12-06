package com.fountainpdl.comifountain.ui.reader;

import android.view.*;
import android.widget.ProgressBar;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.recyclerview.widget.RecyclerView;
import com.bumptech.glide.Glide;
import com.bumptech.glide.load.DataSource;
import com.bumptech.glide.load.engine.DiskCacheStrategy;
import com.bumptech.glide.load.engine.GlideException;
import com.bumptech.glide.request.RequestListener;
import com.bumptech.glide.request.target.Target;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.*;

/** One zoomable page per ViewPager2 item (left-to-right, right-to-left and vertical paged modes). */
public class PageAdapter extends RecyclerView.Adapter<PageAdapter.VH> {

    public interface TapListener { void onTap(float xFraction, float yFraction); }

    private List<Page> pages = new ArrayList<>();
    private boolean grayscale, invert, crop;
    private TapListener tapListener;

    public void setCrop(boolean c) { crop = c; }
    public void setPages(List<Page> p)   { pages = p != null ? p : new ArrayList<>(); notifyDataSetChanged(); }
    public void setFilters(boolean gray, boolean inv) { grayscale = gray; invert = inv; notifyDataSetChanged(); }
    public void setTapListener(TapListener l) { tapListener = l; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_reader_page, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Page page = pages.get(pos);
        h.progress.setVisibility(View.VISIBLE);
        h.error.setVisibility(View.GONE);
        h.image.setScale(1f, false);
        ReaderFilters.apply(h.image, grayscale, invert);

        if (!com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.image.getContext()).isDoubleTapZoom())
            h.image.setOnDoubleTapListener(new android.view.GestureDetector.SimpleOnGestureListener() {
                @Override public boolean onDoubleTap(android.view.MotionEvent e) { return true; }
            });
        // PhotoView swallows touches, so taps have to come from it (a parent touch listener never sees them)
        h.image.setOnViewTapListener((v, x, y) -> {
            if (tapListener != null && v.getWidth() > 0 && v.getHeight() > 0)
                tapListener.onTap(x / v.getWidth(), y / v.getHeight());
        });
        h.error.setOnClickListener(v -> onBindViewHolder(h, h.getBindingAdapterPosition() >= 0 ? h.getBindingAdapterPosition() : pos));

        com.bumptech.glide.RequestBuilder<android.graphics.drawable.Drawable> rb = Glide.with(h.image.getContext())
            .load(GlideManager.target(page.getLoadPath(), page.referer))
            .diskCacheStrategy(DiskCacheStrategy.ALL);
        // full resolution for zooming (default Glide would shrink the page to the view size and look soft)
        rb = rb.override(3200, 3200).downsample(com.bumptech.glide.load.resource.bitmap.DownsampleStrategy.AT_LEAST);
        if (crop) rb = rb.transform(new CropBordersTransformation());
        rb.listener(new RequestListener<android.graphics.drawable.Drawable>() {
                @Override public boolean onLoadFailed(@Nullable GlideException e, Object m,
                        Target<android.graphics.drawable.Drawable> t, boolean f) {
                    h.progress.setVisibility(View.GONE); h.error.setVisibility(View.VISIBLE); return false; }
                @Override public boolean onResourceReady(android.graphics.drawable.Drawable r, Object m,
                        Target<android.graphics.drawable.Drawable> t, DataSource d, boolean f) {
                    h.progress.setVisibility(View.GONE); return false; }
            }).into(h.image);
    }

    @Override public void onViewRecycled(@NonNull VH h) {
        Glide.with(h.image.getContext()).clear(h.image);
    }

    @Override public int getItemCount() { return pages.size(); }

    static class VH extends RecyclerView.ViewHolder {
        final com.github.chrisbanes.photoview.PhotoView image;
        final ProgressBar progress; final View error;
        VH(View v) { super(v);
            image    = v.findViewById(R.id.page_image);
            progress = v.findViewById(R.id.page_progress);
            error    = v.findViewById(R.id.page_error); }
    }
}

