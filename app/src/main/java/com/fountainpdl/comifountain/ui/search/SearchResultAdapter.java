package com.fountainpdl.comifountain.ui.search;

import android.view.*;
import android.widget.*;
import androidx.annotation.NonNull;
import androidx.recyclerview.widget.DiffUtil;
import androidx.recyclerview.widget.ListAdapter;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.network.GlideManager;
import com.fountainpdl.comifountain.search.GlobalSearch;
import com.fountainpdl.comifountain.sources.ContentType;

public class SearchResultAdapter extends ListAdapter<GlobalSearch.Result, SearchResultAdapter.VH> {

    public interface Listener { void onClick(GlobalSearch.Result r); }
    private final Listener listener;

    public SearchResultAdapter(Listener l) {
        super(new DiffUtil.ItemCallback<GlobalSearch.Result>() {
            @Override public boolean areItemsTheSame(@NonNull GlobalSearch.Result a, @NonNull GlobalSearch.Result b) {
                return a.contentType.equals(b.contentType) && a.title.equals(b.title);
            }
            @Override public boolean areContentsTheSame(@NonNull GlobalSearch.Result a, @NonNull GlobalSearch.Result b) {
                return a.hits.size() == b.hits.size() && java.util.Objects.equals(a.cover, b.cover);
            }
        });
        this.listener = l;
    }

    @NonNull @Override public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
        return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_manga_card, p, false));
    }

    @Override public void onBindViewHolder(@NonNull VH h, int pos) {
        GlobalSearch.Result r = getItem(pos);
        h.title.setText(r.title);
        GlideManager.loadCover(h.itemView.getContext(), r.cover, h.cover, r.hits.isEmpty() ? null : r.hits.get(0).url);
        int n = r.hits.size();
        com.fountainpdl.comifountain.preference.AppPreferences ap = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(h.itemView.getContext());
        h.sources.setVisibility(ap.isShowSourceBadge() ? View.VISIBLE : View.GONE);
        h.sources.setText(n + (n == 1 ? " source" : " sources"));
        ((com.google.android.material.card.MaterialCardView) h.itemView).setRadius(ap.getCoverRadius() * h.itemView.getResources().getDisplayMetrics().density);
        boolean typed = ap.isShowTypeBadge() && !ContentType.MANGA.equals(r.contentType);
        h.type.setVisibility(typed ? View.VISIBLE : View.GONE);
        if (typed) h.type.setText(ContentType.label(r.contentType));
        h.itemView.setOnClickListener(v -> listener.onClick(r));
    }

    static class VH extends RecyclerView.ViewHolder {
        final ImageView cover; final TextView title, sources, type;
        VH(View v) {
            super(v);
            cover = v.findViewById(R.id.manga_cover);
            title = v.findViewById(R.id.manga_title);
            sources = v.findViewById(R.id.manga_source_badge);
            type = v.findViewById(R.id.manga_type_badge);
        }
    }
}
