package com.fountainpdl.comifountain.ui.library;

import android.view.*;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.*;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Manga;
import com.fountainpdl.comifountain.network.GlideManager;
import java.util.*;

public class MangaGridAdapter extends RecyclerView.Adapter<MangaGridAdapter.VH> {

    public interface Listener {
        void onClick(Manga m);
        void onLongClick(Manga m);
    }

    private static final int VIEW_GRID    = 0;
    private static final int VIEW_LIST    = 1;
    private static final int VIEW_COMPACT = 2;

    private final Listener listener;
    private List<Manga> fullList    = new ArrayList<>();
    private List<Manga> displayList = new ArrayList<>();
    private int viewType = VIEW_GRID;

    public MangaGridAdapter(Listener listener) { this.listener = listener; }

    public void setFullList(List<Manga> list) {
        fullList    = list != null ? new ArrayList<>(list) : new ArrayList<>();
        sortList(fullList);
        rebuild();
    }

    private static void sortList(List<Manga> l) {
        String mode = com.fountainpdl.comifountain.preference.AppPreferences
            .getInstance(com.fountainpdl.comifountain.ComiFountainApp.getInstance()).getLibSort();
        if ("title".equals(mode)) java.util.Collections.sort(l, (a, b) -> String.valueOf(a.title).compareToIgnoreCase(String.valueOf(b.title)));
        else if ("unread".equals(mode)) java.util.Collections.sort(l, (a, b) -> Integer.compare(b.unreadCount, a.unreadCount));
        else if ("added".equals(mode)) java.util.Collections.sort(l, (a, b) -> Long.compare(b.addedDate, a.addedDate));
        // "recent": the query already orders by last read
    }

    public void submitList(List<Manga> list) { setFullList(list); }

    private String query = "", category = "";
    private boolean unreadOnly = false;

    public void filter(String q) { query = q == null ? "" : q; rebuild(); }
    public void setCategory(String c) { category = c == null ? "" : c; rebuild(); }
    public void setUnreadOnly(boolean b) { unreadOnly = b; rebuild(); }
    public int shownCount() { return displayList.size(); }

    private void rebuild() {
        String q = query.toLowerCase();
        displayList = new ArrayList<>();
        for (Manga m : fullList) {
            if (!q.isEmpty() && (m.title == null || !m.title.toLowerCase().contains(q))) continue;
            if (!category.isEmpty() && (m.categories == null || !m.categories.contains(category))) continue;
            if (unreadOnly && m.unreadCount <= 0) continue;
            displayList.add(m);
        }
        notifyDataSetChanged();
    }

    public void setDisplayMode(boolean grid, boolean compact) {
        viewType = compact ? VIEW_COMPACT : grid ? VIEW_GRID : VIEW_LIST;
        notifyDataSetChanged();
    }

    @Override public int getItemViewType(int pos) { return viewType; }
    @Override public int getItemCount()           { return displayList.size(); }

    @NonNull @Override
    public VH onCreateViewHolder(@NonNull ViewGroup p, int type) {
        int layout = type == VIEW_LIST    ? R.layout.item_manga_list
                   : type == VIEW_COMPACT ? R.layout.item_manga_compact
                   :                        R.layout.item_manga_card;
        return new VH(LayoutInflater.from(p.getContext()).inflate(layout, p, false));
    }

    @Override
    public void onBindViewHolder(@NonNull VH h, int pos) {
        Manga m = displayList.get(pos);
        if (h.title      != null) h.title.setText(m.title);
        if (h.sourceName != null) h.sourceName.setText(m.sourceName);
        if (h.status     != null) h.status.setText(m.status != null ? m.status : "");
        if (h.badge      != null) {
            boolean showBadge = m.unreadCount > 0 && com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.itemView.getContext()).isShowUnread();
            h.badge.setVisibility(showBadge ? View.VISIBLE : View.GONE);
            if (showBadge) h.badge.setText(String.valueOf(m.unreadCount));
        }
        if (h.itemView instanceof com.google.android.material.card.MaterialCardView) {
            com.fountainpdl.comifountain.preference.AppPreferences ap = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.itemView.getContext());
            ((com.google.android.material.card.MaterialCardView) h.itemView).setRadius(ap.getCoverRadius() * h.itemView.getResources().getDisplayMetrics().density);
            View bar = h.itemView.findViewById(R.id.manga_title_bar);
            if (bar != null) bar.setVisibility(ap.isTitleOverlay() ? View.VISIBLE : View.GONE);
        }
        if (h.cover != null)
            GlideManager.loadCover(h.cover.getContext(), m.cover, h.cover);

        h.itemView.setOnClickListener(v -> listener.onClick(m));
        h.itemView.setOnLongClickListener(v -> { listener.onLongClick(m); return true; });
    }

    static class VH extends RecyclerView.ViewHolder {
        ImageView cover; TextView title, badge, sourceName, status;
        VH(View v) {
            super(v);
            cover      = v.findViewById(R.id.manga_cover);
            title      = v.findViewById(R.id.manga_title);
            badge      = v.findViewById(R.id.manga_unread_badge);
            sourceName = v.findViewById(R.id.manga_source);
            status     = v.findViewById(R.id.manga_status);
        }
    }
}
