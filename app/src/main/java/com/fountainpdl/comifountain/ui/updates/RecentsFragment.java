package com.fountainpdl.comifountain.ui.updates;

import android.os.Bundle;
import android.view.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.databinding.FragmentRecentsBinding;
import com.fountainpdl.comifountain.search.LibraryUpdater;
import com.fountainpdl.comifountain.ui.history.HistoryFragment;

/** Bottom-bar "Recents" tab: Updates | History switch above one shared list area. */
public class RecentsFragment extends Fragment {

    private FragmentRecentsBinding b;
    private boolean showHistory = false;

    /** One screen for each bottom-bar tab: Updates or History. */
    public static RecentsFragment of(boolean history) {
        RecentsFragment f = new RecentsFragment();
        Bundle a = new Bundle(); a.putBoolean("history", history); f.setArguments(a);
        return f;
    }

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        b = FragmentRecentsBinding.inflate(i, c, false);
        return b.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        showHistory = getArguments() != null && getArguments().getBoolean("history", false);
        b.recentsToggle.setVisibility(View.GONE);
        b.recentsCalendar.setVisibility(showHistory ? View.GONE : View.VISIBLE);
        b.recentsCalendar.setOnClickListener(x -> {
            if (getActivity() instanceof com.fountainpdl.comifountain.MainActivity)
                ((com.fountainpdl.comifountain.MainActivity) getActivity()).pushFragment(new UpcomingFragment(), "upcoming");
        });
        b.recentsTitle.setText(showHistory ? "History" : "Updates");
        b.recentsRefresh.setOnClickListener(x -> refresh());
        if (getChildFragmentManager().findFragmentById(R.id.recents_container) == null) show();
        updateStatus();
    }

    private void show() {
        if (b == null) return;
        b.recentsRefresh.setVisibility(showHistory ? View.INVISIBLE : View.VISIBLE);
        getChildFragmentManager().beginTransaction()
            .replace(R.id.recents_container, showHistory ? new HistoryFragment() : new UpdatesFragment())
            .commitAllowingStateLoss();
        updateStatus();
    }

    private void updateStatus() {
        if (b == null) return;
        if (showHistory) { b.recentsStatus.setText(""); return; }
        long last = requireContext().getSharedPreferences("cf_meta", android.content.Context.MODE_PRIVATE).getLong("library_updated_at", 0);
        b.recentsStatus.setText(last == 0 ? "Library not updated yet"
            : "Library last updated: " + android.text.format.DateUtils.getRelativeTimeSpanString(last, System.currentTimeMillis(), android.text.format.DateUtils.MINUTE_IN_MILLIS));
    }

    private void refresh() {
        b.recentsProgress.setVisibility(View.VISIBLE);
        b.recentsProgress.setIndeterminate(true);
        b.recentsRefresh.setEnabled(false);
        new LibraryUpdater(requireContext(), ComiFountainApp.getInstance().getRepository()).runWithProgress((done, total, finished, added) -> {
            if (b == null) return;
            if (!finished) {
                b.recentsProgress.setIndeterminate(false);
                b.recentsProgress.setProgressCompat(total == 0 ? 0 : done * 100 / total, true);
                b.recentsStatus.setText("Updating " + done + " / " + total + "…");
                return;
            }
            b.recentsProgress.setVisibility(View.GONE);
            b.recentsRefresh.setEnabled(true);
            updateStatus();
            com.fountainpdl.comifountain.ui.common.ToastManager.show(requireContext().getApplicationContext(),
                added > 0 ? added + " new chapter" + (added == 1 ? "" : "s") : "Library is up to date");
        });
    }

    @Override public void onDestroyView() { super.onDestroyView(); b = null; }
}
