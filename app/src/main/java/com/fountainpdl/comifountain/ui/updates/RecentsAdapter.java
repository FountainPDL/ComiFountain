package com.fountainpdl.comifountain.ui.updates;

import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageButton;
import android.widget.ImageView;
import android.widget.TextView;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.ArrayList;
import java.util.List;

/** Shared list adapter for Updates and History: date headers + rows with a cover, two text lines and an action. */
public class RecentsAdapter extends RecyclerView.Adapter<RecyclerView.ViewHolder> {

    public static class Row {
        public String header;                    // non-null = a date header row
        public String mangaId, chapterId, cover, title, chapter, sub;
        public boolean unread, downloaded;
        public int actionIcon;                   // drawable res (0 = hidden)
        public Object tag;
    }

    public interface Listener {
        void onOpen(Row r);
        void onAction(Row r);
    }

    private final List<Row> rows = new ArrayList<>();
    private final Listener listener;
    public RecentsAdapter(Listener l) { listener = l; }

    public void submit(List<Row> list) {
        rows.clear(); if (list != null) rows.addAll(list);
        notifyDataSetChanged();
    }

    @Override public int getItemViewType(int pos) { return rows.get(pos).header != null ? 0 : 1; }
    @Override public int getItemCount() { return rows.size(); }

    @NonNull @Override
    public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup p, int type) {
        LayoutInflater inf = LayoutInflater.from(p.getContext());
        if (type == 0) return new RecyclerView.ViewHolder(inf.inflate(R.layout.item_date_header, p, false)) {};
        return new VH(inf.inflate(R.layout.item_recent, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull RecyclerView.ViewHolder h, int pos) {
        Row r = rows.get(pos);
        if (r.header != null) { ((TextView) h.itemView).setText(r.header); return; }
        VH v = (VH) h;
        v.title.setText(r.title);
        v.chapter.setText(r.chapter);
        v.sub.setText(r.sub == null ? "" : r.sub);
        v.sub.setVisibility(r.sub == null || r.sub.isEmpty() ? View.GONE : View.VISIBLE);
        v.title.setAlpha(1f);
        v.chapter.setAlpha(r.unread ? 1f : 0.6f);
        // unread dot, like Mihon/Kotatsu
        if (r.unread) {
            android.graphics.drawable.Drawable d = androidx.core.content.ContextCompat.getDrawable(v.itemView.getContext(), R.drawable.bg_badge);
            int sz = Math.round(8 * v.itemView.getResources().getDisplayMetrics().density);
            d.setBounds(0, 0, sz, sz);
            v.chapter.setCompoundDrawablesRelative(d, null, null, null);
        } else v.chapter.setCompoundDrawablesRelative(null, null, null, null);
        GlideManager.loadCover(v.itemView.getContext(), r.cover, v.cover);
        if (r.actionIcon != 0) { v.action.setVisibility(View.VISIBLE); v.action.setImageResource(r.actionIcon); }
        else v.action.setVisibility(View.GONE);
        v.itemView.setOnClickListener(x -> listener.onOpen(r));
        v.action.setOnClickListener(x -> listener.onAction(r));
    }

    static class VH extends RecyclerView.ViewHolder {
        ImageView cover; TextView title, chapter, sub; ImageButton action;
        VH(View v) { super(v);
            cover = v.findViewById(R.id.recent_cover); title = v.findViewById(R.id.recent_title);
            chapter = v.findViewById(R.id.recent_chapter); sub = v.findViewById(R.id.recent_sub);
            action = v.findViewById(R.id.recent_action); }
    }
}
