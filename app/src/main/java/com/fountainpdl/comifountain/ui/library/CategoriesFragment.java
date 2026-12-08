package com.fountainpdl.comifountain.ui.library;

import android.view.*;
import android.widget.*;
import androidx.lifecycle.LiveData;
import com.fountainpdl.comifountain.ComiFountainApp;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.data.MangaRepository;
import com.fountainpdl.comifountain.data.model.Category;
import com.fountainpdl.comifountain.ui.settings.BaseSettingsSubFragment;
import com.fountainpdl.comifountain.ui.settings.SettingsKit;
import com.google.android.material.dialog.MaterialAlertDialogBuilder;
import java.util.List;

/** Mihon-style category manager: add, rename, reorder and delete library categories. */
public class CategoriesFragment extends BaseSettingsSubFragment {
    @Override protected String getTitle() { return "Categories"; }

    @Override protected void buildContent(LinearLayout c) {
        android.content.Context ctx = requireContext();
        MangaRepository repo = ComiFountainApp.getInstance().getRepository();
        LiveData<List<Category>> live = repo.getCategories();
        live.observe(getViewLifecycleOwner(), cats -> {
            c.removeAllViews();
            SettingsKit.action(ctx, c, "Add category", "Group titles, e.g. Reading, Favourites", R.drawable.ic_add, v -> nameDialog(null, repo));
            if (cats == null || cats.isEmpty()) {
                SettingsKit.action(ctx, c, "No categories yet", "Create one, then long-press a title in the library to file it", 0, null);
                return;
            }
            for (int i = 0; i < cats.size(); i++) {
                final int idx = i;
                Category cat = cats.get(i);
                LinearLayout row = new LinearLayout(ctx);
                row.setOrientation(LinearLayout.HORIZONTAL);
                row.setGravity(Gravity.CENTER_VERTICAL);
                LinearLayout holder = new LinearLayout(ctx);
                holder.setOrientation(LinearLayout.VERTICAL);
                SettingsKit.action(ctx, holder, cat.name, null, R.drawable.ic_label, v -> nameDialog(cat, repo));
                row.addView(holder, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f));
                row.addView(btn(ctx, R.drawable.ic_arrow_up, "Move up", () -> repo.moveCategory(cats, idx, -1)));
                row.addView(btn(ctx, R.drawable.ic_arrow_down, "Move down", () -> repo.moveCategory(cats, idx, +1)));
                row.addView(btn(ctx, R.drawable.ic_delete, "Delete", () ->
                    new MaterialAlertDialogBuilder(ctx).setTitle("Delete \"" + cat.name + "\"?")
                        .setMessage("Titles stay in your library; only the category goes away.")
                        .setPositiveButton("Delete", (d, w) -> repo.deleteCategory(cat))
                        .setNegativeButton("Cancel", null).show()));
                c.addView(row);
            }
        });
    }

    private ImageButton btn(android.content.Context ctx, int icon, String desc, Runnable r) {
        ImageButton b = new ImageButton(ctx);
        b.setImageResource(icon);
        b.setBackgroundResource(android.R.color.transparent);
        b.setContentDescription(desc);
        b.setTooltipText(desc);
        b.setLayoutParams(new LinearLayout.LayoutParams(SettingsKit.dp(ctx, 44), SettingsKit.dp(ctx, 44)));
        b.setOnClickListener(v -> r.run());
        return b;
    }

    private void nameDialog(Category existing, MangaRepository repo) {
        android.content.Context ctx = requireContext();
        EditText et = new EditText(ctx);
        et.setSingleLine(true);
        et.setHint("Category name");
        if (existing != null) { et.setText(existing.name); et.setSelection(existing.name.length()); }
        FrameLayout box = new FrameLayout(ctx);
        int p = SettingsKit.dp(ctx, 20);
        box.setPadding(p, SettingsKit.dp(ctx, 8), p, 0);
        box.addView(et);
        new MaterialAlertDialogBuilder(ctx)
            .setTitle(existing == null ? "New category" : "Rename category")
            .setView(box)
            .setPositiveButton("OK", (d, w) -> {
                String name = et.getText().toString().trim();
                if (name.isEmpty()) return;
                if (existing == null) repo.addCategory(name); else repo.renameCategory(existing, name);
            })
            .setNegativeButton("Cancel", null).show();
    }
}
