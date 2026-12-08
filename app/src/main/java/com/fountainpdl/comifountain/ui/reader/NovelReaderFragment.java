package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.text.Html;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.search.ChapterResolver;
import com.fountainpdl.comifountain.ui.common.ToastManager;
import java.util.concurrent.*;

/** Plain scrolling text reader for novels (UI built in code, no layout file). */
public class NovelReaderFragment extends Fragment {

    private static final String A_MANGA = "manga_id", A_CHAPTER = "chapter_id", A_SOURCE = "source_id";
    private final ExecutorService exec = Executors.newSingleThreadExecutor();
    private TextView body, status;
    private ProgressBar progress;
    private float textSize = 17f;
    private ScrollView scroll;
    private String chapterIdCur, mangaIdCur;
    private int lastSavedPct = -1;

    public static NovelReaderFragment newInstance(String mangaId, String chapterId, @Nullable String forcedSource) {
        NovelReaderFragment f = new NovelReaderFragment();
        Bundle b = new Bundle();
        b.putString(A_MANGA, mangaId); b.putString(A_CHAPTER, chapterId);
        if (forcedSource != null) b.putString(A_SOURCE, forcedSource);
        f.setArguments(b);
        return f;
    }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup c, @Nullable Bundle s) {
        LinearLayout root = new LinearLayout(requireContext());
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorSurface));

        LinearLayout bar = new LinearLayout(requireContext());
        bar.setGravity(Gravity.CENTER_VERTICAL);
        bar.setPadding(8, 8, 8, 8);
        ImageButton back = new ImageButton(requireContext());
        back.setImageResource(com.fountainpdl.comifountain.R.drawable.ic_back);
        back.setBackground(null);
        back.setOnClickListener(v -> requireActivity().onBackPressed());
        status = new TextView(requireContext());
        status.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorOnSurfaceVariant));
        status.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
        Button smaller = new Button(requireContext()); smaller.setText("A−");
        Button bigger = new Button(requireContext());  bigger.setText("A+");
        smaller.setOnClickListener(v -> { textSize = Math.max(12f, textSize - 1); body.setTextSize(textSize); });
        bigger.setOnClickListener(v -> { textSize = Math.min(32f, textSize + 1); body.setTextSize(textSize); });
        bar.addView(back); bar.addView(status); bar.addView(smaller); bar.addView(bigger);
        root.addView(bar);

        progress = new ProgressBar(requireContext(), null, android.R.attr.progressBarStyleHorizontal);
        progress.setIndeterminate(true);
        root.addView(progress, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 8));

        ScrollView sv = new ScrollView(requireContext());
        body = new TextView(requireContext());
        body.setTextColor(com.fountainpdl.comifountain.ui.common.ThemeHelper.attr(requireContext(), com.google.android.material.R.attr.colorOnSurface));
        body.setTextSize(textSize);
        body.setLineSpacing(0, 1.35f);
        body.setPadding(40, 24, 40, 80);
        sv.addView(body);
        scroll = sv;
        root.addView(sv, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f));
        return root;
    }

    @Override public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        Bundle a = requireArguments();
        String mangaId = a.getString(A_MANGA), chapterId = a.getString(A_CHAPTER), forced = a.getString(A_SOURCE);
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        ChapterResolver resolver = new ChapterResolver(requireContext(), repo);
        exec.execute(() -> {
            try {
                ChapterResolver.Text t = resolver.loadText(mangaId, chapterId, forced);
                boolean incognito = com.fountainpdl.comifountain.preference.AppPreferences.getInstance(requireContext()).isIncognito();
                if (!incognito) repo.recordHistory(mangaId, chapterId);
                com.fountainpdl.comifountain.data.model.Chapter ch = repo.getChapterBlocking(chapterId);
                final int resumePct = ch != null && !ch.isRead ? ch.lastPageRead : 0;
                chapterIdCur = chapterId; mangaIdCur = mangaId;
                post(() -> {
                    progress.setVisibility(View.GONE);
                    status.setText("via " + t.sourceName);
                    body.setText(Html.fromHtml(t.html == null ? "" : t.html, Html.FROM_HTML_MODE_COMPACT));
                    // progress is kept as a percentage of the text; the chapter counts as read only when you reach the end
                    scroll.post(() -> {
                        int range = Math.max(1, body.getHeight() - scroll.getHeight());
                        if (resumePct > 0) scroll.scrollTo(0, range * resumePct / 100);
                        scroll.setOnScrollChangeListener((v2, x, y, ox, oy) -> {
                            if (incognito || chapterIdCur == null) return;
                            int r = Math.max(1, body.getHeight() - scroll.getHeight());
                            int pct = Math.max(0, Math.min(100, y * 100 / r));
                            if (pct == lastSavedPct) return;
                            lastSavedPct = pct;
                            repo.updateProgress(chapterIdCur, pct, 100);
                            if (pct >= 98) repo.markChapterRead(chapterIdCur, mangaIdCur);
                        });
                    });
                });
            } catch (Exception e) {
                post(() -> {
                    progress.setVisibility(View.GONE);
                    ToastManager.showLong(requireContext(), "Failed to load chapter: " + e.getMessage());
                });
            }
        });
    }

    private void post(Runnable r) { if (isAdded() && getActivity() != null) requireActivity().runOnUiThread(r); }

    @Override public void onDestroyView() { super.onDestroyView(); body = null; status = null; progress = null; }
    @Override public void onDestroy() { super.onDestroy(); exec.shutdownNow(); }
}
