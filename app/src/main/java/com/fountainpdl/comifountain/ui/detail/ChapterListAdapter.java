package com.fountainpdl.comifountain.ui.detail;

import android.view.*;
import androidx.annotation.NonNull;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.TextView;
import androidx.recyclerview.widget.DiffUtil;
import androidx.recyclerview.widget.ListAdapter;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Chapter;
import java.text.SimpleDateFormat;
import java.util.*;

public class ChapterListAdapter extends ListAdapter<Chapter, ChapterListAdapter.VH> {
    public interface Listener { void onRead(Chapter c); void onDownload(Chapter c); default void onPickSource(Chapter c) {} default void onLongPress(Chapter c) {} }

    private java.util.Map<String, Integer> sourceCounts = new java.util.HashMap<>();
    public void setSourceCounts(java.util.Map<String, Integer> m) {
        if (m == null) m = new java.util.HashMap<>();
        if (m.equals(sourceCounts)) return;
        sourceCounts = m;
        if (getItemCount() > 0) notifyItemRangeChanged(0, getItemCount(), "src");
    }

    private java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> dl = new java.util.HashMap<>();
    public void setDownloads(java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> next) {
        java.util.Set<String> changed = new java.util.HashSet<>();
        for (String k : next.keySet()) {
            com.fountainpdl.comifountain.download.DownloadManager.Item a = dl.get(k), b = next.get(k);
            if (a == null || a.status != b.status || a.done != b.done || a.total != b.total) changed.add(k);
        }
        for (String k : dl.keySet()) if (!next.containsKey(k)) changed.add(k);
        dl = next;
        for (int i = 0; i < getItemCount(); i++) if (changed.contains(getItem(i).id)) notifyItemChanged(i, "dl");
    }

    private final Listener listener;
    private static final SimpleDateFormat FMT = new SimpleDateFormat("MMM dd, yyyy", Locale.US);

    public ChapterListAdapter(Listener l) { super(DIFF); this.listener = l; }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_chapter, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos, @NonNull java.util.List<Object> payloads) {
        if (!payloads.isEmpty()) {
            bindDownload(h, getItem(pos));
            if (payloads.contains("src")) bindSources(h, getItem(pos));
            return;
        }
        super.onBindViewHolder(h, pos, payloads);
    }

    private void bindDownload(VH h, Chapter c) {
        com.fountainpdl.comifountain.download.DownloadManager.Item it = dl.get(c.id);
        h.dlRing.setVisibility(View.GONE);
        h.dlIcon.setAlpha(0.75f);
        h.dlIcon.setScaleX(1f); h.dlIcon.setScaleY(1f);
        h.dlIcon.setImageTintList(android.content.res.ColorStateList.valueOf(h.title.getCurrentTextColor()));
        if (it != null && (it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.QUEUED || it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.DOWNLOADING)) {
            h.dlRing.setVisibility(View.VISIBLE);
            if (it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.QUEUED || it.total <= 0) h.dlRing.setIndeterminate(true);
            else { h.dlRing.setIndeterminate(false); h.dlRing.setProgressCompat(it.done * 100 / it.total, true); }
            h.dlIcon.setImageResource(R.drawable.ic_close); h.dlIcon.setScaleX(0.6f); h.dlIcon.setScaleY(0.6f);
        } else if (it != null && it.status == com.fountainpdl.comifountain.download.DownloadManager.Status.ERROR) {
            h.dlIcon.setImageResource(R.drawable.ic_download_error); h.dlIcon.setImageTintList(null); h.dlIcon.setAlpha(1f);
        } else if (c.isDownloaded()) {
            h.dlIcon.setImageResource(R.drawable.ic_download_done); h.dlIcon.setImageTintList(null); h.dlIcon.setAlpha(1f);
        } else {
            h.dlIcon.setImageResource(R.drawable.ic_download);
        }
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Chapter c = getItem(pos);
        bindDownload(h, c);
        h.title.setText(c.displayName());
        h.title.setAlpha(c.isRead ? 0.4f : 1.0f);
        String when = c.date > 0 ? FMT.format(new Date(c.date)) : "";
        boolean inProgress = !c.isRead && c.lastPageRead > 0 && c.pageCount > 0;
        if (inProgress) {   // unfinished chapter: show where the reader is, out of the chapter's page count
            String pg = "Page " + Math.min(c.pageCount, c.lastPageRead + 1) + " / " + c.pageCount;
            h.date.setText(when.isEmpty() ? pg : pg + "  •  " + when);
            h.date.setTextColor(com.google.android.material.color.MaterialColors.getColor(h.date, com.google.android.material.R.attr.colorPrimary));
        } else {
            h.date.setText(when);
            h.date.setTextColor(com.google.android.material.color.MaterialColors.getColor(h.date, com.google.android.material.R.attr.colorOnSurfaceVariant));
        }
        h.bookmark.setVisibility(c.bookmarked ? View.VISIBLE : View.GONE);
        h.downloaded.setVisibility(View.GONE);
        bindSources(h, c);
        h.sources.setOnClickListener(v -> listener.onPickSource(c));
        h.itemView.setOnClickListener(v -> listener.onRead(c));
        h.itemView.setOnLongClickListener(v -> { listener.onLongPress(c); return true; });
        h.downloadBtn.setOnClickListener(v -> listener.onDownload(c));
    }

    private void bindSources(VH h, Chapter c) {
        Integer n = sourceCounts.get(c.id);
        h.sources.setVisibility(View.VISIBLE);
        h.sources.setText((n == null ? 1 : n) + ((n == null || n == 1) ? " source ▾" : " sources ▾"));
    }

    static class VH extends RecyclerView.ViewHolder {
        TextView title, date, sources; View downloadBtn; ImageView dlIcon; com.google.android.material.progressindicator.CircularProgressIndicator dlRing; View bookmark, downloaded;
        VH(View v) { super(v);
            title       = v.findViewById(R.id.chapter_title);
            date        = v.findViewById(R.id.chapter_date);
            sources     = v.findViewById(R.id.chapter_sources);
            downloadBtn = v.findViewById(R.id.chapter_download_btn);
            dlIcon      = v.findViewById(R.id.chapter_dl_icon);
            dlRing      = v.findViewById(R.id.chapter_dl_ring);
            bookmark    = v.findViewById(R.id.chapter_bookmark_icon);
            downloaded  = v.findViewById(R.id.chapter_download_icon); }
    }

    private static final DiffUtil.ItemCallback<Chapter> DIFF = new DiffUtil.ItemCallback<Chapter>() {
        @Override public boolean areItemsTheSame(@NonNull Chapter a, @NonNull Chapter b) { return a.id.equals(b.id); }
        @Override public boolean areContentsTheSame(@NonNull Chapter a, @NonNull Chapter b) {
            return a.isRead == b.isRead && a.bookmarked == b.bookmarked && a.isDownloaded() == b.isDownloaded()
                && a.number == b.number && a.date == b.date && a.lastPageRead == b.lastPageRead && a.pageCount == b.pageCount
                && java.util.Objects.equals(a.title, b.title); }
    };
}
