package com.fountainpdl.comifountain.ui.settings;

import android.os.Bundle;
import android.view.*;
import android.widget.*;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.databinding.FragmentSettingsSubBinding;

public abstract class BaseSettingsSubFragment extends Fragment {
    protected FragmentSettingsSubBinding binding;
    protected abstract String getTitle();
    protected abstract void buildContent(LinearLayout c);

    @Override
    public View onCreateView(@NonNull LayoutInflater i, ViewGroup c, Bundle s) {
        binding = FragmentSettingsSubBinding.inflate(i, c, false);
        return binding.getRoot();
    }

    @Override
    public void onViewCreated(@NonNull View v, @Nullable Bundle s) {
        super.onViewCreated(v, s);
        binding.subTitle.setText(getTitle());
        binding.subBack.setOnClickListener(x -> requireActivity().onBackPressed());
        buildContent(binding.subContent);
    }

    protected void addHeader(LinearLayout c, String text) {
        TextView tv = new TextView(requireContext());
        tv.setText(text); tv.setTextSize(11);
        tv.setTypeface(tv.getTypeface(), android.graphics.Typeface.BOLD);
        tv.setAlpha(0.6f); tv.setLetterSpacing(0.1f);
        tv.setPadding(0, 20, 0, 6);
        c.addView(tv);
    }

    protected com.google.android.material.switchmaterial.SwitchMaterial
    addSwitch(LinearLayout c, String title, String sub, boolean checked,
              CompoundButton.OnCheckedChangeListener l) {
        LinearLayout row = new LinearLayout(requireContext());
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(android.view.Gravity.CENTER_VERTICAL);
        row.setPadding(0, 10, 0, 10);
        LinearLayout text = new LinearLayout(requireContext());
        text.setOrientation(LinearLayout.VERTICAL);
        text.setLayoutParams(new LinearLayout.LayoutParams(0,
            LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        TextView tv = new TextView(requireContext()); tv.setText(title); tv.setTextSize(15);
        text.addView(tv);
        if (sub != null && !sub.isEmpty()) {
            TextView sv = new TextView(requireContext()); sv.setText(sub);
            sv.setTextSize(12); sv.setAlpha(0.6f); text.addView(sv);
        }
        row.addView(text);
        com.google.android.material.switchmaterial.SwitchMaterial sw =
            new com.google.android.material.switchmaterial.SwitchMaterial(requireContext());
        sw.setChecked(checked);
        if (l != null) sw.setOnCheckedChangeListener(l);
        row.addView(sw);
        c.addView(row);
        View div = new View(requireContext());
        div.setLayoutParams(new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, 1));
        div.setBackgroundColor(0x1AFFFFFF);
        c.addView(div);
        return sw;
    }

    protected void addPicker(LinearLayout c, String title, String value,
                              View.OnClickListener onClick) {
        LinearLayout row = new LinearLayout(requireContext());
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(android.view.Gravity.CENTER_VERTICAL);
        row.setPadding(0, 14, 0, 14);
        row.setClickable(true); row.setFocusable(true);
        if (onClick != null) row.setOnClickListener(onClick);
        LinearLayout text = new LinearLayout(requireContext());
        text.setOrientation(LinearLayout.VERTICAL);
        text.setLayoutParams(new LinearLayout.LayoutParams(0,
            LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
        TextView tv = new TextView(requireContext()); tv.setText(title); tv.setTextSize(15);
        text.addView(tv);
        TextView vv = new TextView(requireContext()); vv.setText(value);
        vv.setTextSize(12);
        vv.setTextColor(requireContext().getColor(com.fountainpdl.comifountain.R.color.cf_purple));
        text.addView(vv);
        row.addView(text);
        ImageView arr = new ImageView(requireContext());
        arr.setImageResource(com.fountainpdl.comifountain.R.drawable.ic_back);
        arr.setRotation(180); arr.setAlpha(0.4f);
        LinearLayout.LayoutParams alp = new LinearLayout.LayoutParams(18, 18);
        arr.setLayoutParams(alp);
        row.addView(arr);
        c.addView(row);
        View div = new View(requireContext());
        div.setLayoutParams(new LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT, 1));
        div.setBackgroundColor(0x1AFFFFFF);
        c.addView(div);
    }

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
