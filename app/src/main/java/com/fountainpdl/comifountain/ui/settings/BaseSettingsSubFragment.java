package com.fountainpdl.comifountain.ui.settings;

import android.os.Bundle;
import android.view.*;
import android.widget.LinearLayout;
import androidx.annotation.*;
import androidx.fragment.app.Fragment;
import com.fountainpdl.comifountain.databinding.FragmentSettingsSubBinding;

/** A settings sub-page: back bar + a column that subclasses fill with SettingsKit cards. */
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

    @Override public void onDestroyView() { super.onDestroyView(); binding = null; }
}
