package com.fountainpdl.comifountain.ui.settings;
import android.net.Uri;
import android.widget.*;
import androidx.activity.result.*;
import androidx.activity.result.contract.ActivityResultContracts;
import com.fountainpdl.comifountain.backup.BackupManager;
import com.fountainpdl.comifountain.ui.common.ToastManager;

public class SettingsDataFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Data and Storage"; }

    private final ActivityResultLauncher<String> bkpPicker =
        registerForActivityResult(new ActivityResultContracts.CreateDocument("application/json"), uri -> {
            if (uri == null) return;
            new BackupManager(requireContext()).createBackup(uri, new BackupManager.BackupCallback() {
                @Override public void onSuccess(String m) { ToastManager.show(requireContext(),"✅ "+m); }
                @Override public void onError(String e)   { ToastManager.showLong(requireContext(),"❌ "+e); }
            });
        });

    private final ActivityResultLauncher<String[]> rstPicker =
        registerForActivityResult(new ActivityResultContracts.OpenDocument(), uri -> {
            if (uri == null) return;
            new BackupManager(requireContext()).restoreBackup(uri, new BackupManager.BackupCallback() {
                @Override public void onSuccess(String m) { ToastManager.show(requireContext(),"✅ "+m); }
                @Override public void onError(String e)   { ToastManager.showLong(requireContext(),"❌ "+e); }
            });
        });

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        LinearLayout backup = SettingsKit.section(ctx, c, "Backup");
        SettingsKit.action(ctx, backup, "Create backup", "Library, chapters, sources and categories to a JSON file",
            v -> bkpPicker.launch(BackupManager.suggestFileName()));
        SettingsKit.action(ctx, backup, "Restore backup", "Merges into what you already have",
            v -> rstPicker.launch(new String[]{"application/json", "*/*"}));
        LinearLayout hist = SettingsKit.section(ctx, c, "History");
        SettingsKit.action(ctx, hist, "Clear history", "Remove all reading history", v ->
            new androidx.appcompat.app.AlertDialog.Builder(ctx)
                .setTitle("Clear history?")
                .setPositiveButton("Clear", (d, w) -> {
                    ((com.fountainpdl.comifountain.ComiFountainApp) requireActivity().getApplication())
                        .getRepository().clearHistory();
                    ToastManager.show(ctx, "History cleared");
                }).setNegativeButton("Cancel", null).show());
        LinearLayout cache = SettingsKit.section(ctx, c, "Cache");
        SettingsKit.action(ctx, cache, "Clear image cache", "Frees space used by cached covers and pages", v ->
            new Thread(() -> {
                com.bumptech.glide.Glide.get(ctx).clearDiskCache();
                if (getActivity() != null) getActivity().runOnUiThread(() -> {
                    com.bumptech.glide.Glide.get(ctx).clearMemory();
                    ToastManager.show(ctx, "Image cache cleared");
                });
            }).start());
    }
}
