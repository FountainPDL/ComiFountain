package com.fountainpdl.comifountain.ui.reader;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import com.fountainpdl.comifountain.preference.AppPreferences;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.bottomsheet.BottomSheetDialogFragment;

/** In-reader settings. Every change is saved at once and the reader rebuilds itself via the callback. */
public class ReaderSettingsSheet extends BottomSheetDialogFragment {
    public interface Cb { void onChange(); }
    private Cb cb;
    public static ReaderSettingsSheet newInstance() { return new ReaderSettingsSheet(); }
    public void setCb(Cb c) { this.cb = c; }

    @Nullable @Override
    public View onCreateView(@NonNull LayoutInflater inf, @Nullable ViewGroup vg, @Nullable Bundle s) {
        android.content.Context c = requireContext();
        AppPreferences p = AppPreferences.getInstance(c);
        ScrollView sv = new ScrollView(c);
        LinearLayout root = new LinearLayout(c);
        root.setOrientation(LinearLayout.VERTICAL);
        int pad = Math.round(16 * c.getResources().getDisplayMetrics().density);
        root.setPadding(pad, pad / 2, pad, pad);
        sv.addView(root);

        TextView title = new TextView(c);
        title.setText("Reader settings"); title.setTextSize(18);
        title.setTypeface(title.getTypeface(), android.graphics.Typeface.BOLD);
        root.addView(title);

        Runnable fire = () -> { if (cb != null) cb.onChange(); };

        LinearLayout mode = SettingsKit.section(c, root, "Reading mode");
        SettingsKit.choice(c, mode, "Mode",
            new String[]{"Right to left", "Left to right", "Vertical pages", "Webtoon (continuous)", "Webtoon with gaps"},
            new String[]{"rtl", "ltr", "vertical", "webtoon", "vertical-gaps"},
            p::getReadingMode, p::setReadingMode, fire);

        LinearLayout disp = SettingsKit.section(c, root, "Display");
        SettingsKit.toggle(c, disp, "Crop borders", null, p.isCropBorders(), v -> { p.setCropBorders(v); fire.run(); });
        SettingsKit.toggle(c, disp, "Page animations", null, p.isPageAnim(), v -> { p.setPageAnim(v); fire.run(); });
        SettingsKit.toggle(c, disp, "Volume keys", "Up = previous, down = next page", p.isVolumeKeys(), p::setVolumeKeys);

        LinearLayout col = SettingsKit.section(c, root, "Color filter");
        SettingsKit.toggle(c, col, "Grayscale", null, p.isGrayscale(), v -> { p.setGrayscale(v); fire.run(); });
        SettingsKit.toggle(c, col, "Invert colors", null, p.isInvert(), v -> { p.setInvert(v); fire.run(); });
        return sv;
    }
}
