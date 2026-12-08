package com.fountainpdl.comifountain.ui.history;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.HistoryItem;
import com.fountainpdl.comifountain.databinding.FragmentHistoryBinding;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import com.fountainpdl.comifountain.ui.updates.RecentsAdapter;
import java.text.SimpleDateFormat;
import java.util.*;

/** One row per title: the chapter you read last, grouped by day. Tap resumes; the X removes it from history. */
public class HistoryFragment extends Fragment {

    private FragmentHistoryBinding binding;
    private static final SimpleDateFormat DAY = new SimpleDateFormat("dd MMM yyyy", Locale.getDefault());
    private static final SimpleDateFormat TIME = new SimpleDateFormat("HH:mm", Locale.getDefault());

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentHistoryBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();

        binding.clearHistoryBtn.setOnClickListener(v ->
            new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
                .setTitle("Clear history?").setMessage("This removes your reading history (read marks are kept).")
                .setPositiveButton("Clear", (d, w) -> repo.clearHistory())
                .setNegativeButton("Cancel", null).show());

        RecentsAdapter adapter = new RecentsAdapter(new RecentsAdapter.Listener() {
            @Override public void onOpen(RecentsAdapter.Row r) {
                if (getActivity() instanceof MainActivity)
                    ((MainActivity) getActivity()).pushFragment(ReaderFragment.newInstance(r.mangaId, r.chapterId), "reader");
            }
            @Override public void onAction(RecentsAdapter.Row r) { if (r.tag instanceof Integer) repo.deleteHistory((Integer) r.tag); }
        });
        binding.historyRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.historyRecycler.setAdapter(adapter);

        com.fountainpdl.comifountain.security.PinManager.observe(getViewLifecycleOwner(), repo.getHistoryItems(), list -> {
            if (list == null) return;
            List<RecentsAdapter.Row> rows = new ArrayList<>();
            String last = null;
            for (HistoryItem h : list) {
                if (!com.fountainpdl.comifountain.security.PinManager.galleriesVisible()
                        && com.fountainpdl.comifountain.sources.ContentType.GALLERY.equals(h.contentType)) continue;
                String day = DAY.format(new Date(h.entry.readAt));
                if (!day.equals(last)) { RecentsAdapter.Row hd = new RecentsAdapter.Row(); hd.header = day; rows.add(hd); last = day; }
                RecentsAdapter.Row r = new RecentsAdapter.Row();
                r.mangaId = h.entry.mangaId; r.chapterId = h.entry.chapterId; r.cover = h.mangaCover;
                r.title = h.mangaTitle; r.chapter = h.chapterName(); r.sub = TIME.format(new Date(h.entry.readAt));
                r.unread = false; r.tag = h.entry.id; r.actionIcon = R.drawable.ic_close;
                rows.add(r);
            }
            adapter.submit(rows);
            binding.historyEmpty.setVisibility(rows.isEmpty() ? View.VISIBLE : View.GONE);
            binding.clearHistoryBtn.setVisibility(rows.isEmpty() ? View.GONE : View.VISIBLE);
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
