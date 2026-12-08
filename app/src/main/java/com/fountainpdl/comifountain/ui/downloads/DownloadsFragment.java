package com.fountainpdl.comifountain.ui.downloads;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageButton;
import android.widget.TextView;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.DownloadedChapter;
import com.fountainpdl.comifountain.databinding.FragmentDownloadsBinding;
import com.fountainpdl.comifountain.download.DownloadManager;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import com.google.android.material.progressindicator.LinearProgressIndicator;
import com.google.android.material.tabs.TabLayout;
import java.util.ArrayList;
import java.util.List;

/** Queue (live progress, cancel/retry) and Downloaded (read offline, delete) pages. */
public class DownloadsFragment extends Fragment {

    private FragmentDownloadsBinding b;
    private DownloadManager dm;
    private final List<DownloadManager.Item> queue = new ArrayList<>();
    private final List<DownloadedChapter> done = new ArrayList<>();
    private boolean showQueue = true;
    private Adapter adapter;

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup c, @Nullable Bundle s) {
        b = FragmentDownloadsBinding.inflate(inf, c, false);
        return b.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        dm = DownloadManager.getInstance(requireContext());
        b.dlBack.setOnClickListener(x -> requireActivity().getOnBackPressedDispatcher().onBackPressed());
        b.dlClear.setOnClickListener(x -> dm.clearFinished());
        b.dlTabs.addTab(b.dlTabs.newTab().setText("Queue"));
        b.dlTabs.addTab(b.dlTabs.newTab().setText("Downloaded"));
        b.dlTabs.addOnTabSelectedListener(new TabLayout.OnTabSelectedListener() {
            @Override public void onTabSelected(TabLayout.Tab t) { showQueue = t.getPosition() == 0; refresh(); }
            @Override public void onTabUnselected(TabLayout.Tab t) {}
            @Override public void onTabReselected(TabLayout.Tab t) {}
        });
        adapter = new Adapter();
        b.dlRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        b.dlRecycler.setAdapter(adapter);
        dm.items().observe(getViewLifecycleOwner(), list -> {
            queue.clear();
            for (DownloadManager.Item i : list) if (i.status != DownloadManager.Status.DONE) queue.add(i);
            refresh();
        });
        com.fountainpdl.comifountain.security.PinManager.observe(getViewLifecycleOwner(), ComiFountainApp.getInstance().getRepository().observeDownloaded(), list -> {
            done.clear();
            if (list != null) for (DownloadedChapter d : list) {
                if (!com.fountainpdl.comifountain.security.PinManager.galleriesVisible()
                        && com.fountainpdl.comifountain.sources.ContentType.GALLERY.equals(d.contentType)) continue;
                done.add(d);
            }
            refresh();
        });
    }

    private void refresh() {
        if (b == null) return;
        int n = showQueue ? queue.size() : done.size();
        b.dlEmpty.setVisibility(n == 0 ? View.VISIBLE : View.GONE);
        b.dlEmpty.setText(showQueue ? "Nothing downloading.\nUse the Download button on a title to queue chapters."
                                    : "No downloaded chapters yet.");
        b.dlClear.setVisibility(showQueue ? View.VISIBLE : View.GONE);
        adapter.notifyDataSetChanged();
    }

    private class Adapter extends RecyclerView.Adapter<Adapter.VH> {
        @NonNull @Override
        public VH onCreateViewHolder(@NonNull ViewGroup p, int t) {
            return new VH(LayoutInflater.from(p.getContext()).inflate(R.layout.item_download, p, false));
        }
        @Override public int getItemCount() { return showQueue ? queue.size() : done.size(); }

        @Override
        public void onBindViewHolder(@NonNull VH h, int pos) {
            if (showQueue) bindQueue(h, queue.get(pos)); else bindDone(h, done.get(pos));
        }

        private void bindQueue(VH h, DownloadManager.Item it) {
            h.manga.setText(it.mangaTitle);
            h.chapter.setText(it.chapterTitle);
            h.itemView.setOnClickListener(null);
            h.bar.setVisibility(View.VISIBLE);
            switch (it.status) {
                case DOWNLOADING:
                    if (it.total > 0) { h.bar.setIndeterminate(false); h.bar.setProgressCompat(it.done * 100 / it.total, true); }
                    else h.bar.setIndeterminate(true);
                    h.status.setText(it.total > 0 ? "Downloading " + it.done + " / " + it.total + " pages" : "Starting…");
                    h.action.setImageResource(R.drawable.ic_close);
                    h.action.setOnClickListener(x -> dm.cancel(it.chapterId));
                    break;
                case ERROR:
                    h.bar.setVisibility(View.GONE);
                    h.status.setText("Failed: " + (it.error != null ? it.error : "unknown error") + " — tap ↻ to retry");
                    h.action.setImageResource(R.drawable.ic_refresh);
                    h.action.setOnClickListener(x -> dm.retry(it.chapterId));
                    break;
                default:
                    h.bar.setIndeterminate(true);
                    h.status.setText("Waiting…");
                    h.action.setImageResource(R.drawable.ic_close);
                    h.action.setOnClickListener(x -> dm.cancel(it.chapterId));
            }
        }

        private void bindDone(VH h, DownloadedChapter d) {
            h.manga.setText(d.mangaTitle);
            h.chapter.setText(d.chapter.displayName());
            h.bar.setVisibility(View.GONE);
            h.status.setText("Downloaded · tap to read offline");
            h.action.setImageResource(R.drawable.ic_close);
            h.action.setOnClickListener(x -> new MaterialAlertDialogBuilder(requireContext())
                .setTitle("Delete download?").setMessage(d.mangaTitle + " — " + d.chapter.displayName())
                .setPositiveButton("Delete", (dlg, w) -> dm.deleteDownload(d.chapter))
                .setNegativeButton("Cancel", null).show());
            h.itemView.setOnClickListener(x -> ((MainActivity) requireActivity()).pushFragment(
                ReaderFragment.newInstance(d.chapter.mangaId, d.chapter.id), "reader"));
        }

        class VH extends RecyclerView.ViewHolder {
            TextView manga, chapter, status; LinearProgressIndicator bar; ImageButton action;
            VH(View v) { super(v);
                manga = v.findViewById(R.id.dl_manga); chapter = v.findViewById(R.id.dl_chapter);
                status = v.findViewById(R.id.dl_status); bar = v.findViewById(R.id.dl_bar);
                action = v.findViewById(R.id.dl_action); }
        }
    }

    @Override public void onDestroyView() { super.onDestroyView(); b = null; }
}
