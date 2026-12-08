package com.fountainpdl.comifountain.ui.updates;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.UpdateItem;
import com.fountainpdl.comifountain.databinding.FragmentUpdatesBinding;
import com.fountainpdl.comifountain.download.DownloadManager;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import java.text.SimpleDateFormat;
import java.util.*;

/** New chapters across the library, newest first, grouped by day (Mihon-style). */
public class UpdatesFragment extends Fragment {

    private FragmentUpdatesBinding binding;
    private static final SimpleDateFormat DAY = new SimpleDateFormat("dd MMM yyyy", Locale.getDefault());

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentUpdatesBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        AppPreferences prefs = AppPreferences.getInstance(requireContext());
        final Map<String, UpdateItem> byChapter = new HashMap<>();

        RecentsAdapter adapter = new RecentsAdapter(new RecentsAdapter.Listener() {
            @Override public void onOpen(RecentsAdapter.Row r) {
                if (getActivity() instanceof MainActivity)
                    ((MainActivity) getActivity()).pushFragment(ReaderFragment.newInstance(r.mangaId, r.chapterId), "reader");
            }
            @Override public void onAction(RecentsAdapter.Row r) {
                UpdateItem u = byChapter.get(r.chapterId);
                if (u == null) return;
                Chapter ch = u.chapter;
                DownloadManager dm = DownloadManager.getInstance(requireContext());
                if (ch.isDownloaded()) dm.deleteDownload(ch);
                else if (!dm.isDownloading(ch.id)) {
                    final android.content.Context app = requireContext().getApplicationContext();
                    new Thread(() -> dm.enqueue(ch.mangaId, Collections.singletonList(ch), null)).start();
                    com.fountainpdl.comifountain.ui.common.ToastManager.show(app, "Queued " + ch.displayName());
                }
            }
        });
        binding.updatesRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.updatesRecycler.setAdapter(adapter);

        com.fountainpdl.comifountain.security.PinManager.observe(getViewLifecycleOwner(), repo.observeRecentUpdates(), list -> {
            if (list == null) return;
            boolean onlyUnread = prefs.isUpdatesOnlyUnread();
            List<RecentsAdapter.Row> rows = new ArrayList<>();
            byChapter.clear();
            String lastDay = null;
            for (UpdateItem u : list) {
                if (onlyUnread && u.chapter.isRead) continue;
                if (!com.fountainpdl.comifountain.security.PinManager.galleriesVisible()
                        && com.fountainpdl.comifountain.sources.ContentType.GALLERY.equals(u.contentType)) continue;
                String day = DAY.format(new Date(u.chapter.date));
                if (!day.equals(lastDay)) {
                    RecentsAdapter.Row h = new RecentsAdapter.Row(); h.header = day; rows.add(h); lastDay = day;
                }
                RecentsAdapter.Row r = new RecentsAdapter.Row();
                r.mangaId = u.chapter.mangaId; r.chapterId = u.chapter.id; r.cover = u.mangaCover;
                r.title = u.mangaTitle; r.chapter = u.chapter.displayName();
                r.unread = !u.chapter.isRead; r.downloaded = u.chapter.isDownloaded();
                r.actionIcon = u.chapter.isDownloaded() ? R.drawable.ic_download_done : R.drawable.ic_download;
                byChapter.put(r.chapterId, u);
                rows.add(r);
            }
            adapter.submit(rows);
            binding.emptyUpdates.setVisibility(rows.isEmpty() ? View.VISIBLE : View.GONE);
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
