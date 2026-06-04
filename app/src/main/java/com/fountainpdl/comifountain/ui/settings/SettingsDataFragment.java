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
        addHeader(c, "BACKUP");
        addPicker(c, "Create backup",  "Save to JSON", v -> bkpPicker.launch(BackupManager.suggestFileName()));
        addPicker(c, "Restore backup", "Load from JSON",v -> rstPicker.launch(new String[]{"application/json","*/*"}));
        addHeader(c, "HISTORY");
        addPicker(c, "Clear history", "Remove all entries", v ->
            new androidx.appcompat.app.AlertDialog.Builder(requireContext())
                .setTitle("Clear History?")
                .setPositiveButton("Clear",(d,w) -> {
                    ((com.fountainpdl.comifountain.ComiFountainApp)requireActivity().getApplication())
                        .getRepository().clearHistory();
                    ToastManager.show(requireContext(),"History cleared");
                }).setNegativeButton("Cancel",null).show());
    }
}
