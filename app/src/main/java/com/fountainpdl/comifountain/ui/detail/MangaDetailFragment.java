package com.fountainpdl.comifountain.ui.detail;

import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import android.os.Bundle;
import android.text.Html;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.LinearLayoutManager;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.data.model.*;
import com.fountainpdl.comifountain.databinding.FragmentMangaDetailBinding;
import com.fountainpdl.comifountain.network.GlideManager;
import com.fountainpdl.comifountain.sources.*;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import com.fountainpdl.comifountain.ui.reader.NovelReaderFragment;
import com.fountainpdl.comifountain.ui.reader.ReaderFragment;
import java.util.*;

public class MangaDetailFragment extends Fragment {

    private static final String ARG = "manga_id";
    private FragmentMangaDetailBinding binding;
    private MangaDetailViewModel vm;
    private ChapterListAdapter adapter;
    private String mangaId;
    private List<MangaSource> currentSources = new ArrayList<>();
    private List<Chapter> currentChapters = new ArrayList<>();
    private String contentType = ContentType.MANGA;

    public static MangaDetailFragment newInstance(String id) {
        MangaDetailFragment f = new MangaDetailFragment();
        Bundle b = new Bundle(); b.putString(ARG, id); f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        mangaId = getArguments() != null ? getArguments().getString(ARG) : "";
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentMangaDetailBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(this).get(MangaDetailViewModel.class);
        vm.init(mangaId);

        binding.detailBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.libraryBtn.setOnClickListener(v -> vm.toggleLibrary());
        binding.sourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.moreSourcesBtn.setOnClickListener(v -> {
            ToastManager.show(requireContext(), "Searching other sources…");
            vm.findMoreSources();
        });
        binding.continueBtn.setOnClickListener(v -> continueReading());
        binding.detailDescription.setOnClickListener(v ->
            binding.detailDescription.setMaxLines(binding.detailDescription.getMaxLines() == 4 ? Integer.MAX_VALUE : 4));

        adapter = new ChapterListAdapter(new ChapterListAdapter.Listener() {
            @Override public void onRead(Chapter c)       { openReader(c, c.isDownloaded() ? null : vm.sourceFilter.getValue()); }
            @Override public void onDownload(Chapter c)   { download(c); }
            @Override public void onPickSource(Chapter c) { pickSourceForChapter(c); }
            @Override public void onLongPress(Chapter c) {
                if ("source".equals(AppPreferences.getInstance(requireContext()).getChapterLongPress())) pickSourceForChapter(c);
                else showChapterMenu(c);
            }
        });
        binding.chapterRecycler.setLayoutManager(new LinearLayoutManager(requireContext()));
        binding.chapterRecycler.setAdapter(adapter);
        binding.downloadMenuBtn.setOnClickListener(v -> showDownloadMenu());
        attachSwipe();
        com.fountainpdl.comifountain.download.DownloadManager.getInstance(requireContext()).items()
            .observe(getViewLifecycleOwner(), list -> {
                java.util.Map<String, com.fountainpdl.comifountain.download.DownloadManager.Item> m = new java.util.HashMap<>();
                for (com.fountainpdl.comifountain.download.DownloadManager.Item i : list) if (i.status != com.fountainpdl.comifountain.download.DownloadManager.Status.DONE) m.put(i.chapterId, i);
                adapter.setDownloads(m);
            });

        vm.manga.observe(getViewLifecycleOwner(), m -> {
            if (m == null) return;
            contentType = ContentType.normalize(m.contentType);
            binding.detailTitle.setText(m.title);
            binding.detailAuthor.setText(m.author != null && !m.author.isEmpty() ? m.author : "Unknown");
            binding.detailStatus.setText(m.status != null ? capitalize(m.status) : "");
            if (m.description != null && !m.description.isEmpty())
                binding.detailDescription.setText(Html.fromHtml(m.description, Html.FROM_HTML_MODE_COMPACT));
            GlideManager.loadCover(requireContext(), m.cover, binding.detailCover);
            binding.detailCover.setOnClickListener(x -> {
                if (m.cover != null && !m.cover.isEmpty())
                    com.fountainpdl.comifountain.ui.common.CoverViewerDialog.show(getParentFragmentManager(), m.cover, m.title, m.url);
            });
            binding.libraryBtn.setText(m.inLibrary ? "In library" : "Add to library");
        });

        vm.chapters.observe(getViewLifecycleOwner(), list -> {
            if (list == null) return;
            currentChapters = list;
            AppPreferences ap = AppPreferences.getInstance(requireContext());
            List<Chapter> shown = new ArrayList<>(list);
            if (ap.isHideReadChapters()) { List<Chapter> keep = new ArrayList<>(); for (Chapter c : shown) if (!c.isRead) keep.add(c); shown = keep; }
            if (ap.isChapterAscending()) java.util.Collections.reverse(shown);
            adapter.submitList(shown);
            binding.chapterCount.setText(list.size() + " chapters");
            boolean busy = Boolean.TRUE.equals(vm.refreshing.getValue());
            binding.emptyChapters.setVisibility(list.isEmpty() && !busy ? View.VISIBLE : View.GONE);
            updateContinueLabel();
        });

        vm.sources.observe(getViewLifecycleOwner(), list -> {
            currentSources = list == null ? new ArrayList<>() : list;
            updateSourceButton();
        });
        vm.sourceFilter.observe(getViewLifecycleOwner(), f -> updateSourceButton());
        vm.chapterSourceCounts.observe(getViewLifecycleOwner(), m -> { if (m != null) adapter.setSourceCounts(m); });

        vm.refreshing.observe(getViewLifecycleOwner(), b ->
            binding.detailProgress.setVisibility(Boolean.TRUE.equals(b) ? View.VISIBLE : View.GONE));
        vm.message.observe(getViewLifecycleOwner(), msg -> {
            if (msg != null && !msg.isEmpty()) ToastManager.showLong(requireContext(), msg);
        });
    }

    private void updateSourceButton() {
        String f = vm.sourceFilter.getValue();
        String label = "Auto (" + currentSources.size() + " sources)";
        if (f != null) for (MangaSource s : currentSources)
            if (s.sourceId.equals(f)) { label = s.sourceTitle != null ? sourceName(s) : f; break; }
        binding.sourceBtn.setText("Source: " + label);
    }

    private String sourceName(MangaSource s) {
        Source src = SourceManager.getInstance(requireContext()).getById(s.sourceId);
        return src != null ? src.getName() : s.sourceId;
    }

    /** Every enabled source of this content type, found ones first. */
    private List<Source> allSourcesOfType() {
        SourceManager mgr = SourceManager.getInstance(requireContext());
        List<Source> out = new ArrayList<>();
        java.util.Set<String> seen = new java.util.HashSet<>();
        for (MangaSource ms : currentSources) { Source s = mgr.getById(ms.sourceId); if (s != null && seen.add(s.getId())) out.add(s); }
        for (Source s : mgr.getSearchable())
            if (contentType.equals(ContentType.normalize(s.getContentType())) && seen.add(s.getId())) out.add(s);
        return out;
    }

    private MangaSource foundFor(String sourceId) {
        for (MangaSource ms : currentSources) if (ms.sourceId.equals(sourceId)) return ms;
        return null;
    }

    private void searchSourceNow(Source s, Runnable afterFound) {
        ToastManager.show(requireContext(), "Searching " + s.getName() + "…");
        vm.findInSource(s.getId(), ok -> {
            if (!isAdded()) return;
            ToastManager.show(requireContext(), ok ? "Found on " + s.getName() : "Not found on " + s.getName());
            if (ok && afterFound != null) afterFound.run();
        });
    }

    private void showSourcePicker() {
        final List<Source> all = allSourcesOfType();
        List<String> labels = new ArrayList<>();
        labels.add("Auto — best available, falls back automatically");
        for (Source s : all) {
            MangaSource ms = foundFor(s.getId());
            String lang = s.getLang() != null && !s.getLang().isEmpty() ? "  [" + s.getLang().toUpperCase() + "]" : "";
            labels.add(s.getName() + lang + (ms != null ? " · " + ms.chapterCount + " ch" + (ms.failed ? " · unavailable" : "")
                                                         : " · not found yet — tap to search"));
        }
        new AlertDialog.Builder(requireContext())
            .setTitle("Choose source (" + all.size() + ")")
            .setItems(labels.toArray(new String[0]), (d, which) -> {
                if (which == 0) { vm.chooseSource(null); return; }
                Source s = all.get(which - 1);
                if (foundFor(s.getId()) != null) vm.chooseSource(s.getId());
                else searchSourceNow(s, () -> vm.chooseSource(s.getId()));
            })
            .show();
    }

    /** Every source is listed; ones lacking this chapter are greyed out and ones not found yet can be searched. */
    private void pickSourceForChapter(Chapter c) {
        vm.sourcesOfChapter(c.id, have -> {
            if (!isAdded()) return;
            java.util.Set<String> ids = new java.util.HashSet<>();
            if (have != null) for (ChapterSource cs : have) ids.add(cs.sourceId);
            final List<Source> all = allSourcesOfType();
            if (all.isEmpty()) { ToastManager.show(requireContext(), "No sources available"); return; }
            // chapter-carrying sources first, then the rest
            java.util.Collections.sort(all, (x, y) -> Integer.compare(ids.contains(x.getId()) ? 0 : foundFor(x.getId()) != null ? 1 : 2,
                                                                      ids.contains(y.getId()) ? 0 : foundFor(y.getId()) != null ? 1 : 2));
            android.widget.ArrayAdapter<Source> ad = new android.widget.ArrayAdapter<Source>(
                    requireContext(), android.R.layout.simple_list_item_1, all) {
                @NonNull @Override public View getView(int pos, View cv, @NonNull ViewGroup parent) {
                    android.widget.TextView tv = (android.widget.TextView) super.getView(pos, cv, parent);
                    Source s = getItem(pos);
                    boolean ok = ids.contains(s.getId());
                    String lang = s.getLang() != null && !s.getLang().isEmpty() ? "  [" + s.getLang().toUpperCase() + "]" : "";
                    tv.setText(s.getName() + lang + (ok ? "" : foundFor(s.getId()) != null ? "  — not available for this chapter"
                                                                                           : "  — not found yet (tap to search)"));
                    tv.setAlpha(ok ? 1f : 0.5f);
                    return tv;
                }
            };
            new AlertDialog.Builder(requireContext())
                .setTitle(c.displayName() + " — read from (" + all.size() + ")")
                .setAdapter(ad, (d, which) -> {
                    Source s = all.get(which);
                    if (ids.contains(s.getId())) openReader(c, s.getId());
                    else if (foundFor(s.getId()) == null) searchSourceNow(s, null);
                    else ToastManager.show(requireContext(), s.getName() + " doesn't have this chapter");
                })
                .show();
        });
    }

    private void download(Chapter c) {
        if (ContentType.NOVEL.equals(contentType)) { ToastManager.show(requireContext(), "Novel downloads aren't supported yet"); return; }
        com.fountainpdl.comifountain.download.DownloadManager dm = com.fountainpdl.comifountain.download.DownloadManager.getInstance(requireContext());
        if (c.isDownloaded()) {
            new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
                .setTitle("Delete download?").setMessage(c.displayName())
                .setPositiveButton("Delete", (d, w) -> dm.deleteDownload(c))
                .setNegativeButton("Cancel", null).show();
            return;
        }
        if (dm.isDownloading(c.id)) { dm.cancel(c.id); return; }
        final String forced = vm.sourceFilter.getValue();
        final android.content.Context app = requireContext().getApplicationContext();
        new Thread(() -> dm.enqueue(mangaId, java.util.Collections.singletonList(c), forced)).start();
    }

    private static final int DL_UNSEEN = -2, DL_ALL = -1, DL_BOOKMARKED = -3;

    /** limit > 0: next N unread chapters (oldest first); DL_UNSEEN / DL_ALL / DL_BOOKMARKED select by state. */
    private void downloadBatch(int limit) {
        if (ContentType.NOVEL.equals(contentType)) { ToastManager.show(requireContext(), "Novel downloads aren't supported yet"); return; }
        java.util.List<Chapter> list = new java.util.ArrayList<>(adapter.getCurrentList());
        java.util.Collections.reverse(list); // oldest first
        java.util.List<Chapter> pick = new java.util.ArrayList<>();
        for (Chapter c : list) {
            if (c.isDownloaded()) continue;
            if (limit == DL_BOOKMARKED && !c.bookmarked) continue;
            if (limit != DL_ALL && limit != DL_BOOKMARKED && c.isRead) continue;
            pick.add(c);
        }
        if (limit > 0 && pick.size() > limit) pick = new java.util.ArrayList<>(pick.subList(0, limit));
        final java.util.List<Chapter> fin = pick;
        final String forced = vm.sourceFilter.getValue();
        final android.content.Context app = requireContext().getApplicationContext();
        new Thread(() -> {
            int n = com.fountainpdl.comifountain.download.DownloadManager.getInstance(app).enqueue(mangaId, fin, forced);
            new android.os.Handler(android.os.Looper.getMainLooper()).post(() ->
                ToastManager.show(app, n == 0 ? "Nothing to download" : "Queued " + n + " chapter" + (n == 1 ? "" : "s")));
        }).start();
    }

    // ── Chapter options + swipe gestures ─────────────────────────────────────

    private String actionLabel(String a, Chapter c) {
        switch (a) {
            case "read":     return c.isRead ? "Mark unread" : "Mark read";
            case "bookmark": return c.bookmarked ? "Remove bookmark" : "Bookmark";
            case "download": return c.isDownloaded() ? "Delete download" : "Download";
            default:         return "";
        }
    }

    private void doAction(String a, Chapter c) {
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        switch (a) {
            case "read":     if (c.isRead) repo.markChapterUnread(c.id, mangaId); else repo.markChapterRead(c.id, mangaId); break;
            case "bookmark": repo.setBookmark(c.id, !c.bookmarked); break;
            case "download": download(c); break;
            default: break;
        }
    }

    private void showChapterMenu(Chapter c) {
        List<String> labels = new ArrayList<>();
        List<Runnable> acts = new ArrayList<>();
        labels.add("Read"); acts.add(() -> openReader(c, c.isDownloaded() ? null : vm.sourceFilter.getValue()));
        labels.add(actionLabel("read", c)); acts.add(() -> doAction("read", c));
        labels.add(actionLabel("bookmark", c)); acts.add(() -> doAction("bookmark", c));
        labels.add(actionLabel("download", c)); acts.add(() -> doAction("download", c));
        labels.add("Mark previous chapters as read");
        acts.add(() -> ComiFountainApp.getInstance().getRepository().markPreviousRead(mangaId, c.number));
        labels.add("Choose source…"); acts.add(() -> pickSourceForChapter(c));
        new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
            .setTitle(c.displayName())
            .setItems(labels.toArray(new String[0]), (d, w) -> acts.get(w).run()).show();
    }

    private void attachSwipe() {
        final AppPreferences prefs = AppPreferences.getInstance(requireContext());
        final android.content.Context ctx = requireContext();
        final android.graphics.Paint bg = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
        final android.graphics.Paint tx = new android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG);
        bg.setColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorPrimaryContainer));
        tx.setColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(ctx, com.google.android.material.R.attr.colorOnPrimaryContainer));
        tx.setTextSize(14 * ctx.getResources().getDisplayMetrics().scaledDensity);
        tx.setFakeBoldText(true);
        new androidx.recyclerview.widget.ItemTouchHelper(new androidx.recyclerview.widget.ItemTouchHelper.SimpleCallback(0,
                androidx.recyclerview.widget.ItemTouchHelper.LEFT | androidx.recyclerview.widget.ItemTouchHelper.RIGHT) {
            @Override public boolean onMove(@NonNull androidx.recyclerview.widget.RecyclerView r, @NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder a, @NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder b) { return false; }
            private String actionFor(int dir) {
                return dir == androidx.recyclerview.widget.ItemTouchHelper.LEFT ? prefs.getSwipeLeft() : prefs.getSwipeRight();
            }
            @Override public int getSwipeDirs(@NonNull androidx.recyclerview.widget.RecyclerView r, @NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder h) {
                int d = 0;
                if (!"none".equals(prefs.getSwipeLeft()))  d |= androidx.recyclerview.widget.ItemTouchHelper.LEFT;
                if (!"none".equals(prefs.getSwipeRight())) d |= androidx.recyclerview.widget.ItemTouchHelper.RIGHT;
                return d;
            }
            @Override public float getSwipeThreshold(@NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder h) { return 0.35f; }
            @Override public void onSwiped(@NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder h, int dir) {
                int pos = h.getBindingAdapterPosition();
                if (pos == androidx.recyclerview.widget.RecyclerView.NO_POSITION) return;
                Chapter c = adapter.getCurrentList().get(pos);
                doAction(actionFor(dir), c);
                adapter.notifyItemChanged(pos);   // snap the row back
            }
            @Override public void onChildDraw(@NonNull android.graphics.Canvas cv, @NonNull androidx.recyclerview.widget.RecyclerView r,
                    @NonNull androidx.recyclerview.widget.RecyclerView.ViewHolder h, float dX, float dY, int state, boolean active) {
                View v = h.itemView;
                int pos = h.getBindingAdapterPosition();
                if (dX != 0 && pos >= 0 && pos < adapter.getCurrentList().size()) {
                    boolean right = dX > 0;
                    String label = actionLabel(actionFor(right ? androidx.recyclerview.widget.ItemTouchHelper.RIGHT : androidx.recyclerview.widget.ItemTouchHelper.LEFT),
                                               adapter.getCurrentList().get(pos));
                    if (right) cv.drawRect(v.getLeft(), v.getTop(), v.getLeft() + dX, v.getBottom(), bg);
                    else       cv.drawRect(v.getRight() + dX, v.getTop(), v.getRight(), v.getBottom(), bg);
                    float ty = v.getTop() + v.getHeight() / 2f - (tx.descent() + tx.ascent()) / 2f;
                    float pad = 24 * ctx.getResources().getDisplayMetrics().density;
                    if (right) cv.drawText(label, v.getLeft() + pad, ty, tx);
                    else cv.drawText(label, v.getRight() - pad - tx.measureText(label), ty, tx);
                }
                super.onChildDraw(cv, r, h, dX, dY, state, active);
            }
        }).attachToRecyclerView(binding.chapterRecycler);
    }

    private void showDownloadMenu() {
        String[] o = {"Next chapter", "Next 5 chapters", "Next 10 chapters", "Next 25 chapters", "Unread", "Bookmarked", "All chapters", "Open Downloads"};
        int[] v = {1, 5, 10, 25, DL_UNSEEN, DL_BOOKMARKED, DL_ALL, 0};
        new com.google.android.material.dialog.MaterialAlertDialogBuilder(requireContext())
            .setTitle("Download").setItems(o, (d, w) -> {
                if (v[w] != 0) downloadBatch(v[w]);
                else ((com.fountainpdl.comifountain.MainActivity) requireActivity()).pushFragment(
                    new com.fountainpdl.comifountain.ui.downloads.DownloadsFragment(), "downloads");
            }).show();
    }

    private void continueReading() {
        Chapter target = null;
        // list is newest-first; the first unread from the oldest end is the "continue" chapter
        for (int i = currentChapters.size() - 1; i >= 0; i--) {   // a chapter you started wins over untouched ones
            Chapter c = currentChapters.get(i);
            if (!c.isRead && c.lastPageRead > 0) { target = c; break; }
        }
        for (int i = currentChapters.size() - 1; target == null && i >= 0; i--) {
            if (!currentChapters.get(i).isRead) { target = currentChapters.get(i); break; }
        }
        if (target == null && !currentChapters.isEmpty()) target = currentChapters.get(0);
        if (target != null) openReader(target, vm.sourceFilter.getValue());
    }

    private void refreshTrackLabel() {
        if (binding == null) return;
        com.fountainpdl.comifountain.track.TrackerStore.Entry e = com.fountainpdl.comifountain.track.TrackerStore.get(requireContext(), mangaId);
        binding.trackBtn.setText(e == null ? "Track" : e.summary());
        binding.trackBtn.setOnClickListener(v -> {
            String t = binding.detailTitle.getText() == null ? "" : binding.detailTitle.getText().toString();
            com.fountainpdl.comifountain.track.TrackDialog.show(requireContext(), mangaId, t, this::refreshTrackLabel);
        });
    }

    @Override public void onResume() { super.onResume(); refreshTrackLabel(); }

    private void updateContinueLabel() {
        boolean any = false, all = !currentChapters.isEmpty();
        for (Chapter c : currentChapters) { if (c.isRead) any = true; else all = false; }
        binding.continueBtn.setVisibility(currentChapters.isEmpty() ? View.GONE : View.VISIBLE);
        binding.continueBtn.setText(all ? "Read again" : any ? "Continue reading" : "Start reading");
    }

    private void openReader(Chapter chapter, @Nullable String forcedSource) {
        if (!(getActivity() instanceof MainActivity)) return;
        if (chapter.isDownloaded()) forcedSource = null;   // downloaded = read the saved pages, no source involved
        Fragment f = ContentType.NOVEL.equals(contentType)
            ? NovelReaderFragment.newInstance(mangaId, chapter.id, forcedSource)
            : ReaderFragment.newInstance(mangaId, chapter.id, forcedSource);
        ((MainActivity) getActivity()).pushFragment(f, "reader_" + chapter.id);
    }

    private String capitalize(String s) {
        return s == null || s.isEmpty() ? s : Character.toUpperCase(s.charAt(0)) + s.substring(1);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
