package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.recyclerview.widget.*;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;
import java.util.List;

public class ChapterListSheet extends BottomSheetDialogFragment {
    public interface Sel { void onSelect(Chapter c, int i); }
    private List<Chapter> chapters; private int cur; private Sel sel;
    public static ChapterListSheet newInstance() { return new ChapterListSheet(); }
    public void setData(List<Chapter> ch, int cur, Sel s) { chapters=ch; this.cur=cur; sel=s; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        LinearLayout root = new LinearLayout(requireContext());
        root.setOrientation(LinearLayout.VERTICAL); root.setPadding(0,8,0,0);
        TextView title = new TextView(requireContext());
        title.setText("Chapters (" + (chapters!=null?chapters.size():0) + ")");
        title.setTextSize(18); title.setTypeface(title.getTypeface(), android.graphics.Typeface.BOLD);
        title.setPadding(20,12,20,12); root.addView(title);
        RecyclerView rv = new RecyclerView(requireContext());
        rv.setLayoutManager(new LinearLayoutManager(requireContext()));
        rv.setAdapter(new RecyclerView.Adapter<RecyclerView.ViewHolder>() {
            @NonNull @Override
            public RecyclerView.ViewHolder onCreateViewHolder(@NonNull ViewGroup p, int t) {
                TextView tv = new TextView(p.getContext());
                tv.setPadding(20,14,20,14); tv.setTextSize(15);
                tv.setLayoutParams(new RecyclerView.LayoutParams(
                    RecyclerView.LayoutParams.MATCH_PARENT, RecyclerView.LayoutParams.WRAP_CONTENT));
                return new RecyclerView.ViewHolder(tv){};
            }
            @Override public int getItemCount() { return chapters!=null?chapters.size():0; }
            @Override public void onBindViewHolder(@NonNull RecyclerView.ViewHolder h, int pos) {
                TextView tv = (TextView)h.itemView;
                Chapter c = chapters.get(pos);
                tv.setText(c.displayName());
                if (pos == cur) { tv.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(tv.getContext(), com.google.android.material.R.attr.colorPrimary));
                    tv.setTypeface(tv.getTypeface(), android.graphics.Typeface.BOLD); }
                else { tv.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(tv.getContext(), com.google.android.material.R.attr.colorOnSurface));
                    tv.setTypeface(android.graphics.Typeface.DEFAULT); }
                tv.setOnClickListener(v -> { if(sel!=null) sel.onSelect(c,pos); dismiss(); });
            }
        });
        root.addView(rv);
        rv.post(() -> { if(chapters!=null&&cur>=0) rv.scrollToPosition(cur); });
        return root;
    }
}
