package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.appcompat.app.AlertDialog;
import androidx.fragment.app.Fragment;
import androidx.lifecycle.ViewModelProvider;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import androidx.viewpager2.widget.ViewPager2;
import com.fountainpdl.comifountain.MainActivity;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.model.Chapter;
import com.fountainpdl.comifountain.data.model.Page;
import com.fountainpdl.comifountain.databinding.FragmentReaderBinding;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import java.util.*;

/**
 * Reader for every mode:
 *  ltr / rtl / vertical  -> ViewPager2 of zoomable pages (rtl lists pages in reverse, so layout direction never matters)
 *  webtoon / vertical-gaps -> continuous RecyclerView strip
 */
public class ReaderFragment extends Fragment {

    private static final String ARG_MANGA   = "manga_id";
    private static final String ARG_CHAPTER = "chapter_id";
    private static final String ARG_SOURCE  = "source_id";
    private static final long   AUTO_HIDE_MS = 4000;

    private FragmentReaderBinding binding;
    private ReaderViewModel vm;
    private PageAdapter    pagerAdapter;
    private WebtoonAdapter webtoonAdapter;
    private LinearLayoutManager webtoonLayout;

    private boolean barsVisible = false;
    private boolean webtoon = false, rtl = false, vertical = false;
    private String  mangaId, chapterId, forcedSource;
    private List<Page> pages = new ArrayList<>();
    private int pendingPage = 0;        // page to show once the (re)loaded pages arrive
    private int currentLogical = 0;     // 0-based page number in reading order
    private boolean animate = true;
    private AppPreferences prefs;
    private boolean updatingUi = false; // true while we move the slider/pager ourselves

    private final android.os.Handler handler = new android.os.Handler(android.os.Looper.getMainLooper());
    private final Runnable autoHide = () -> { if (binding != null && barsVisible) hideBars(); };

    public static ReaderFragment newInstance(String mangaId, String chapterId) {
        return newInstance(mangaId, chapterId, null);
    }

    public static ReaderFragment newInstance(String mangaId, String chapterId, @Nullable String forcedSource) {
        ReaderFragment f = new ReaderFragment();
        Bundle b = new Bundle();
        if (forcedSource != null) b.putString(ARG_SOURCE, forcedSource);
        b.putString(ARG_MANGA, mangaId);
        b.putString(ARG_CHAPTER, chapterId);
        f.setArguments(b);
        return f;
    }

    @Override public void onCreate(@Nullable Bundle s) {
        super.onCreate(s);
        Bundle a = getArguments();
        if (a != null) {
            mangaId = a.getString(ARG_MANGA);
            chapterId = a.getString(ARG_CHAPTER);
            forcedSource = a.getString(ARG_SOURCE);
        }
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentReaderBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View view, @Nullable Bundle savedInstanceState) {
        super.onViewCreated(view, savedInstanceState);
        vm = new ViewModelProvider(this).get(ReaderViewModel.class);
        prefs = AppPreferences.getInstance(requireContext());
        applyReaderPrefs();
        makeBarsTranslucent();
        setupControls();
        observeViewModel();

        // a freshly opened chapter always starts at the top; resume point is applied once pages arrive
        vm.load(mangaId, chapterId, forcedSource);
        showBars(); // show controls briefly so the user can always find Back / Source / Settings
    }

    /**
     * Reads every reader preference and applies it to the running screen. Called when the screen opens and again
     * the moment a setting changes, so nothing needs a reopen. Adapters are rebuilt in place; the page stays put.
     */
    private void applyReaderPrefs() {
        animate = prefs.isPageAnim();
        binding.getRoot().setBackgroundColor(requireContext().getColor(
            "white".equals(prefs.getBgColor()) ? R.color.cf_reader_white : "gray".equals(prefs.getBgColor()) ? R.color.cf_reader_gray : R.color.cf_reader_black));

        WindowManager.LayoutParams wp = requireActivity().getWindow().getAttributes();
        wp.screenBrightness = prefs.isCustomBrightness() ? Math.max(0.01f, prefs.getBrightness() / 100f)
                                                         : WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE;
        requireActivity().getWindow().setAttributes(wp);
        if (prefs.isKeepScreen()) requireActivity().getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        else requireActivity().getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        if (getActivity() instanceof MainActivity) {
            if (prefs.isFullscreen()) ((MainActivity) getActivity()).hideSystemBars();
            else ((MainActivity) getActivity()).showSystemBars();
        }

        String mode = prefs.getReadingMode();
        webtoon  = "webtoon".equals(mode) || "vertical-gaps".equals(mode);
        rtl      = "rtl".equals(mode);
        vertical = "vertical".equals(mode);
        if (webtoon) setupWebtoon(prefs, "vertical-gaps".equals(mode) ? 8 : 0);
        else         setupPager(prefs);
        if (!pages.isEmpty()) updatePageIndicator(currentLogical + 1, pages.size());
        if (vm != null && vm.usedSource.getValue() != null)
            binding.readerChapterSubtitle.setText(vm.usedSource.getValue() + " · " + modeLabel());
    }

    /** Mihon-like bars: the theme surface colour at ~90% so the page shows faintly through. */
    private void makeBarsTranslucent() {
        int surface = com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorSurface);
        int tint = androidx.core.graphics.ColorUtils.setAlphaComponent(surface, 0xE6);
        binding.readerTopBar.setBackgroundColor(tint);
        binding.readerToolbar.setBackgroundColor(tint);
        android.graphics.drawable.Drawable d = requireContext().getDrawable(R.drawable.bg_reader_bar);
        if (d instanceof android.graphics.drawable.GradientDrawable) {
            android.graphics.drawable.GradientDrawable g = (android.graphics.drawable.GradientDrawable) d.mutate();
            g.setColor(tint);
            binding.readerPageBar.setBackground(g);
        }
    }

    // ── Paged modes ───────────────────────────────────────────────────────────

    private ViewPager2.OnPageChangeCallback pagerCb;
    private RecyclerView.OnScrollListener webtoonScroll;

    private void setupPager(AppPreferences prefs) {
        binding.readerPager.setVisibility(View.VISIBLE);
        binding.webtoonRecycler.setVisibility(View.GONE);

        pagerAdapter = new PageAdapter();
        pagerAdapter.setFilters(prefs.isGrayscale(), prefs.isInvert());
        pagerAdapter.setCrop(prefs.isCropBorders());
        pagerAdapter.setTapListener(this::onPageTap);

        binding.readerPager.setOrientation(vertical ? ViewPager2.ORIENTATION_VERTICAL : ViewPager2.ORIENTATION_HORIZONTAL);
        binding.readerPager.setOffscreenPageLimit(2);
        binding.readerPager.setAdapter(pagerAdapter);
        if (pagerCb != null) binding.readerPager.unregisterOnPageChangeCallback(pagerCb);
        pagerCb = new ViewPager2.OnPageChangeCallback() {
            @Override public void onPageSelected(int position) {
                if (pages.isEmpty()) return;
                onLogicalPageChanged(toLogical(position));
            }
            @Override public void onPageScrollStateChanged(int state) {
                if (state == ViewPager2.SCROLL_STATE_DRAGGING && barsVisible) hideBars();
            }
        };
        binding.readerPager.registerOnPageChangeCallback(pagerCb);
    }

    /** rtl lists pages reversed: adapter position 0 is the LAST page. */
    private int toLogical(int adapterPos) { return rtl ? pages.size() - 1 - adapterPos : adapterPos; }
    private int toAdapter(int logical)    { return rtl ? pages.size() - 1 - logical    : logical; }

    private void onPageTap(float x, float y) {
        float lo = 0.3f, hi = 0.7f;
        if (vertical) {
            if (y < lo) goPrevPage(); else if (y > hi) goNextPage(); else toggleBars();
        } else {
            boolean left = x < lo, right = x > hi;
            if (!left && !right) { toggleBars(); return; }
            // in right-to-left the left edge moves forward
            boolean forward = rtl ? left : right;
            if (prefs.isInvertTaps()) forward = !forward;
            if (forward) goNextPage(); else goPrevPage();
        }
    }

    private void goNextPage() {
        if (pages.isEmpty()) return;
        if (currentLogical >= pages.size() - 1) { openAdjacentChapter(+1); return; }
        goToLogical(currentLogical + 1, true);
    }

    private void goPrevPage() {
        if (pages.isEmpty()) return;
        if (currentLogical <= 0) { openAdjacentChapter(-1); return; }
        goToLogical(currentLogical - 1, true);
    }

    private void goToLogical(int logical, boolean smooth) {
        if (pages.isEmpty()) return;
        logical = Math.max(0, Math.min(pages.size() - 1, logical));
        if (webtoon) webtoonLayout.scrollToPositionWithOffset(logical, 0);
        else binding.readerPager.setCurrentItem(toAdapter(logical), smooth && animate);
    }

    // ── Webtoon ───────────────────────────────────────────────────────────────

    private void setupWebtoon(AppPreferences prefs, int gapDp) {
        binding.readerPager.setVisibility(View.GONE);
        binding.webtoonRecycler.setVisibility(View.VISIBLE);

        webtoonAdapter = new WebtoonAdapter();
        webtoonAdapter.setFilters(prefs.isGrayscale(), prefs.isInvert());
        webtoonAdapter.setCrop(prefs.isCropBorders());
        webtoonAdapter.setGapDp(gapDp);

        webtoonLayout = new LinearLayoutManager(requireContext());
        binding.webtoonRecycler.setLayoutManager(webtoonLayout);
        binding.webtoonRecycler.setAdapter(webtoonAdapter);
        binding.webtoonRecycler.setItemViewCacheSize(4);

        if (webtoonScroll != null) binding.webtoonRecycler.removeOnScrollListener(webtoonScroll);
        webtoonScroll = new RecyclerView.OnScrollListener() {
            @Override public void onScrolled(@NonNull RecyclerView rv, int dx, int dy) {
                if (pages.isEmpty()) return;
                int pos = webtoonLayout.findFirstVisibleItemPosition();
                int last = webtoonLayout.findLastVisibleItemPosition();
                if (last == pages.size() - 1) pos = last; // bottom of the strip counts as the last page
                if (pos >= 0) onLogicalPageChanged(pos);
                if (Math.abs(dy) > 8 && barsVisible) hideBars();
            }
        };
        binding.webtoonRecycler.addOnScrollListener(webtoonScroll);

        GestureDetector gd = new GestureDetector(requireContext(), new GestureDetector.SimpleOnGestureListener() {
            @Override public boolean onSingleTapConfirmed(MotionEvent e) { toggleBars(); return true; }
        });
        binding.webtoonRecycler.setOnTouchListener((v, e) -> { gd.onTouchEvent(e); return false; });
    }

    // ── Shared ────────────────────────────────────────────────────────────────

    /** Warms the disk cache with the next few pages so turning the page never waits on the network. */
    private void preloadAhead(int logical) {
        if (!isAdded()) return;
        for (int i = logical + 1; i <= logical + 3 && i < pages.size(); i++) {
            Page p = pages.get(i);
            Object target = com.fountainpdl.comifountain.network.GlideManager.target(p.getLoadPath(), p.referer);
            if (target == null || target instanceof java.io.File || target instanceof android.net.Uri) continue;   // already local
            com.bumptech.glide.Glide.with(this).downloadOnly().load(target).preload();
        }
    }

    private void onLogicalPageChanged(int logical) {
        currentLogical = logical;
        preloadAhead(logical);
        vm.updatePage(logical);
        updatePageIndicator(logical + 1, pages.size());
        if (!pages.isEmpty() && logical >= pages.size() - 1) offerNextChapter();
        if (!updatingUi) {
            updatingUi = true;
            binding.pageSlider.setValue(Math.min(logical, Math.max(1, pages.size() - 1)));
            updatingUi = false;
        }
    }

    private String offeredFor;

    /** Last page reached: once per chapter, offer a one-tap jump to the next chapter. */
    private void offerNextChapter() {
        String cid = vm.getChapterId();
        if (cid == null || cid.equals(offeredFor) || binding == null) return;
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null) return;
        int i = indexOfCurrent(list);
        if (i <= 0) return;                       // newest-first list: index 0 is the latest chapter
        offeredFor = cid;
        Chapter next = list.get(i - 1);
        com.google.android.material.snackbar.Snackbar.make(binding.getRoot(), "Finished. Next: " + next.displayName(),
            com.google.android.material.snackbar.Snackbar.LENGTH_LONG)
            .setAction("Next chapter", v -> switchChapter(next, 0)).show();
    }

    /** A setting changed: re-apply everything in place (page, rotation lock and the open settings sheet are untouched). */
    private void rebuild() {
        if (!isAdded() || binding == null) return;
        pendingPage = currentLogical;
        applyReaderPrefs();
        if (!pages.isEmpty()) showPages(new ArrayList<>(pages));
    }

    private void openReaderSettings() {
        ReaderSettingsSheet sheet = ReaderSettingsSheet.newInstance();
        // every change is applied immediately, in place
        sheet.setCb(this::rebuild);
        sheet.show(getChildFragmentManager(), "reader_settings");
    }

    private void setupControls() {
        binding.readerBackBtn.setOnClickListener(v -> requireActivity().onBackPressed());
        binding.readerChapterPill.setOnClickListener(v -> openChapterSheet());
        binding.readerSourceBtn.setOnClickListener(v -> showSourcePicker());
        binding.readerSettingsBtn.setOnClickListener(v -> openReaderSettings());
        binding.readerModeBtn.setOnClickListener(v -> openReaderSettings());
        binding.readerCropBtn.setOnClickListener(v -> {
            prefs.setCropBorders(!prefs.isCropBorders());
            com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext(),
                prefs.isCropBorders() ? "Crop borders: on" : "Crop borders: off");
            rebuild();
        });
        binding.readerRotateBtn.setOnClickListener(v -> {
            int cur = requireActivity().getRequestedOrientation();
            int next = cur == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED
                ? android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                : cur == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT
                    ? android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE
                    : android.content.pm.ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED;
            requireActivity().setRequestedOrientation(next);
            com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext(),
                next == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_PORTRAIT ? "Locked: portrait"
                : next == android.content.pm.ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE ? "Locked: landscape" : "Rotation: automatic");
        });
        binding.readerPrevChapter.setOnClickListener(v -> openAdjacentChapter(-1));
        binding.readerNextChapter.setOnClickListener(v -> openAdjacentChapter(+1));
        binding.pageSlider.addOnChangeListener((s, val, fromUser) -> {
            if (!fromUser || updatingUi) return;
            updatingUi = true;
            goToLogical((int) val, false);
            updatingUi = false;
            restartAutoHide();
        });
    }

    private void observeViewModel() {
        vm.pages.observe(getViewLifecycleOwner(), this::showPages);
        observeRest();
    }

    private void showPages(List<Page> list) {
        {
            if (list == null || list.isEmpty()) return;
            pages = new ArrayList<>(list);
            int total = pages.size();
            binding.pageSlider.setValue(0);      // must be inside the new range before it changes
            binding.pageSlider.setValueFrom(0);
            binding.pageSlider.setValueTo(Math.max(1, total - 1));

            if (webtoon) {
                webtoonAdapter.setPages(pages);
            } else {
                List<Page> shown = new ArrayList<>(pages);
                if (rtl) Collections.reverse(shown);
                pagerAdapter.setPages(shown);
            }
            int resume = vm.takeResume();
            int start = Math.max(0, Math.min(total - 1, pendingPage > 0 ? pendingPage : resume));
            pendingPage = 0;
            binding.getRoot().post(() -> {
                if (binding == null) return;
                updatingUi = true;
                goToLogical(start, false);
                binding.pageSlider.setValue(Math.min(start, Math.max(1, total - 1)));
                updatingUi = false;
                currentLogical = start;
                updatePageIndicator(start + 1, total);
            });
        }
    }

    private void observeRest() {
        vm.chapter.observe(getViewLifecycleOwner(), c -> {
            if (c != null) binding.readerChapterTitle.setText(c.displayName());
        });
        vm.usedSource.observe(getViewLifecycleOwner(), name -> {
            if (name != null) binding.readerChapterSubtitle.setText(name + " · " + modeLabel());
        });
        vm.loading.observe(getViewLifecycleOwner(), loading ->
            binding.readerProgress.setVisibility(Boolean.TRUE.equals(loading) ? View.VISIBLE : View.GONE));
        vm.error.observe(getViewLifecycleOwner(), err -> {
            if (err == null || err.isEmpty()) return;
            ToastManager.showLong(requireContext(), err);
            showBars();                 // keep the controls reachable so the user can pick another source
        });
    }

    private String modeLabel() {
        switch (prefs.getReadingMode()) {
            case "ltr": return "Left to right";
            case "vertical": return "Vertical";
            case "webtoon": return "Webtoon";
            case "vertical-gaps": return "Webtoon + gaps";
            default: return "Right to left";
        }
    }

    /** Called by MainActivity for the volume keys; true = handled. */
    public boolean onVolumeKey(boolean up) {
        if (prefs == null || !prefs.isVolumeKeys() || pages.isEmpty()) return false;
        if (webtoon) {
            int dy = (int) (binding.webtoonRecycler.getHeight() * 0.85f) * (up ? -1 : 1);
            binding.webtoonRecycler.smoothScrollBy(0, dy);
        } else if (up) goPrevPage(); else goNextPage();
        return true;
    }

    // ── Chapters ──────────────────────────────────────────────────────────────

    private void openChapterSheet() {
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null || list.isEmpty()) return;
        int cur = indexOfCurrent(list);
        ChapterListSheet sheet = ChapterListSheet.newInstance();
        sheet.setData(list, Math.max(0, cur), (c, i) -> switchChapter(c, 0));
        sheet.show(getChildFragmentManager(), "chapters");
    }

    private int indexOfCurrent(List<Chapter> list) {
        for (int i = 0; i < list.size(); i++) if (list.get(i).id.equals(vm.getChapterId())) return i;
        return -1;
    }

    /** direction +1 = next (newer) chapter. The list is newest-first. */
    private void openAdjacentChapter(int direction) {
        List<Chapter> list = vm.chapterList.getValue();
        if (list == null) return;
        int i = indexOfCurrent(list);
        if (i < 0) return;
        int target = i - direction;
        if (target < 0 || target >= list.size()) {
            ToastManager.show(requireContext(), direction > 0 ? "This is the latest chapter" : "This is the first chapter");
            return;
        }
        switchChapter(list.get(target), 0);
    }

    private void switchChapter(Chapter c, int startPage) {
        chapterId = c.id;
        pendingPage = startPage;
        pages = new ArrayList<>();
        if (webtoon) webtoonAdapter.setPages(new ArrayList<>()); else pagerAdapter.setPages(new ArrayList<>());
        binding.readerChapterTitle.setText(c.displayName());
        // keep the user's source choice only when they picked one explicitly
        vm.load(mangaId, c.id, forcedSource);
        showBars();
    }

    // ── Source switching ("servers") ──────────────────────────────────────────

    private void showSourcePicker() {
        vm.loadSourceOptions(mangaId, options -> {
            if (!isAdded()) return;
            if (options.isEmpty()) {
                ToastManager.show(requireContext(), "Only one source for this title");
                return;
            }
            String usedId = vm.usedSourceId.getValue();
            // "Auto" first, then every source carrying the title; sources without this chapter are greyed out
            List<ReaderViewModel.SourceOption> rows = new ArrayList<>(options);
            android.widget.ArrayAdapter<ReaderViewModel.SourceOption> ad =
                new android.widget.ArrayAdapter<ReaderViewModel.SourceOption>(requireContext(),
                    android.R.layout.simple_list_item_1, rows) {
                    @NonNull @Override public View getView(int pos, View cv, @NonNull ViewGroup parent) {
                        android.widget.TextView tv = (android.widget.TextView) super.getView(pos, cv, parent);
                        ReaderViewModel.SourceOption o = getItem(pos);
                        StringBuilder sb = new StringBuilder();
                        if (o.sourceId.equals(usedId)) sb.append("▶ ");
                        sb.append(o.name);
                        if (!o.lang.isEmpty()) sb.append("  [").append(o.lang).append("]");
                        if (!o.found) sb.append("  — title not found here");
                        else if (!o.availableForChapter) sb.append("  — not available for this chapter");
                        else if (o.failed) sb.append("  — was unavailable recently");
                        tv.setText(sb);
                        tv.setAlpha(o.availableForChapter ? 1f : 0.45f);
                        return tv;
                    }
                    @Override public boolean isEnabled(int pos) { return getItem(pos).availableForChapter; }
                    @Override public boolean areAllItemsEnabled() { return false; }
                };
            new AlertDialog.Builder(requireContext())
                .setTitle("Read this chapter from…")
                .setAdapter(ad, (d, which) -> {
                    ReaderViewModel.SourceOption o = rows.get(which);
                    forcedSource = o.sourceId;
                    pendingPage = currentLogical;        // stay on the same page after switching
                    pages = new ArrayList<>();
                    vm.load(mangaId, chapterId, forcedSource);
                })
                .setNeutralButton("Auto", (d, w) -> {
                    forcedSource = null;
                    pendingPage = currentLogical;
                    vm.load(mangaId, chapterId, null);
                })
                .setNegativeButton("Cancel", null)
                .show();
        });
    }

    // ── Bars ──────────────────────────────────────────────────────────────────

    private void updatePageIndicator(int current, int total) {
        if (binding == null) return;
        binding.pageIndicator.setVisibility(prefs == null || prefs.isShowPageNumber() ? View.VISIBLE : View.GONE);
        binding.pageIndicator.setText(current + " / " + total);
    }

    private void toggleBars() { if (barsVisible) hideBars(); else showBars(); }

    private void restartAutoHide() {
        handler.removeCallbacks(autoHide);
        handler.postDelayed(autoHide, AUTO_HIDE_MS);
    }

    private void showBars() {
        if (binding == null) return;
        barsVisible = true;
        restartAutoHide();
        binding.readerTopBar.animate().cancel();
        binding.readerBottomBar.animate().cancel();
        binding.readerTopBar.setVisibility(View.VISIBLE);
        binding.readerTopBar.animate().alpha(1).setDuration(180).start();
        binding.readerBottomBar.setVisibility(View.VISIBLE);
        binding.readerBottomBar.animate().alpha(1).setDuration(180).start();
    }

    private void hideBars() {
        if (binding == null) return;
        barsVisible = false;
        handler.removeCallbacks(autoHide);
        binding.readerTopBar.animate().cancel();
        binding.readerBottomBar.animate().cancel();
        binding.readerTopBar.animate().alpha(0).setDuration(180)
            .withEndAction(() -> { if (binding != null && !barsVisible) binding.readerTopBar.setVisibility(View.GONE); }).start();
        binding.readerBottomBar.animate().alpha(0).setDuration(180)
            .withEndAction(() -> { if (binding != null && !barsVisible) binding.readerBottomBar.setVisibility(View.GONE); }).start();
    }

    @Override
    public void onPause() {
        super.onPause();
        if (getActivity() instanceof MainActivity) ((MainActivity) getActivity()).showSystemBars();
        requireActivity().getWindow().clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        WindowManager.LayoutParams wp = requireActivity().getWindow().getAttributes();
        wp.screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE;
        requireActivity().getWindow().setAttributes(wp);
        requireActivity().setRequestedOrientation(android.content.pm.ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED);
    }

    @Override public void onResume() {
        super.onResume();
        if (prefs != null && prefs.isCustomBrightness()) {
            WindowManager.LayoutParams wp = requireActivity().getWindow().getAttributes();
            wp.screenBrightness = Math.max(0.01f, prefs.getBrightness() / 100f);
            requireActivity().getWindow().setAttributes(wp);
        }
        if (prefs != null && prefs.isFullscreen() && getActivity() instanceof MainActivity)
            ((MainActivity) getActivity()).hideSystemBars();
    }

    @Override public void onDestroyView() { handler.removeCallbacks(autoHide); super.onDestroyView(); binding = null; }
}
