package com.fountainpdl.comifountain.ui.settings;

import android.widget.LinearLayout;
import com.fountainpdl.comifountain.R;
import com.fountainpdl.comifountain.security.PinDialog;
import com.fountainpdl.comifountain.security.PinManager;
import com.fountainpdl.comifountain.ui.common.ToastManager;

/** Security and privacy: PIN, hiding galleries behind it. */
public class SettingsSecurityFragment extends BaseSettingsSubFragment {
    private LinearLayout content;

    @Override protected String getTitle() { return "Security and privacy"; }

    @Override protected void buildContent(LinearLayout c) { content = c; render(); }

    private void render() {
        if (content == null) return;
        content.removeAllViews();
        android.content.Context ctx = requireContext();
        boolean hasPin = PinManager.hasPin(ctx);
        boolean hiding = PinManager.isHidingGalleries(ctx);

        LinearLayout pin = SettingsKit.section(ctx, content, "PIN");
        SettingsKit.action(ctx, pin, hasPin ? "Change PIN" : "Set a PIN", hasPin ? "4-digit PIN is set" : "Needed to unlock hidden galleries",
            R.drawable.ic_lock, v -> {
                if (hasPin) PinDialog.show(getParentFragmentManager(), PinDialog.Mode.CHANGE, null, ok("PIN changed"));
                else PinDialog.show(getParentFragmentManager(), PinDialog.Mode.SETUP, null, ok("PIN set"));
            });
        if (hasPin) {
            SettingsKit.action(ctx, pin, "Remove PIN", "Also stops hiding galleries", R.drawable.ic_close, v ->
                PinDialog.show(getParentFragmentManager(), PinDialog.Mode.VERIFY, "Enter PIN to remove it", new PinDialog.Callback() {
                    @Override public void onSuccess() { PinManager.clearPin(requireContext()); ToastManager.show(requireContext(), "PIN removed"); render(); }
                }));
        }

        LinearLayout priv = SettingsKit.section(ctx, content, "Hidden galleries");
        SettingsKit.action(ctx, priv, "Hide galleries behind PIN",
            hiding ? "On: galleries are hidden from the library, history, updates, downloads and search until you enter your PIN"
                   : hasPin ? "Off" : "Off (you will be asked to create a PIN first)",
            R.drawable.ic_incognito, v -> {
                if (PinManager.isHidingGalleries(requireContext())) {
                    PinDialog.show(getParentFragmentManager(), PinDialog.Mode.VERIFY, "Enter PIN to show galleries", new PinDialog.Callback() {
                        @Override public void onSuccess() { PinManager.setHidingGalleries(requireContext(), false); render(); }
                    });
                } else if (!PinManager.hasPin(requireContext())) {
                    PinDialog.show(getParentFragmentManager(), PinDialog.Mode.SETUP, null, new PinDialog.Callback() {
                        @Override public void onSuccess() { PinManager.setHidingGalleries(requireContext(), true); render(); }
                    });
                } else {
                    PinManager.setHidingGalleries(requireContext(), true); render();
                }
            });
        if (hiding) {
            boolean locked = PinManager.isLocked(ctx);
            SettingsKit.action(ctx, priv, locked ? "Unlock galleries now" : "Lock galleries now",
                locked ? "Enter your PIN to show them until the app is closed" : "They lock automatically when you leave the app",
                R.drawable.ic_lock, v -> {
                    if (PinManager.isLocked(requireContext()))
                        PinDialog.show(getParentFragmentManager(), PinDialog.Mode.VERIFY, "Unlock galleries", new PinDialog.Callback() {
                            @Override public void onSuccess() { PinManager.unlock(); render(); }
                        });
                    else { PinManager.lock(); render(); }
                });
        }
        SettingsKit.action(ctx, priv, "Reminder", "Galleries only appear at all when \"Show 18+ content\" is on in Library settings", 0, null);
    }

    private PinDialog.Callback ok(String msg) {
        return new PinDialog.Callback() {
            @Override public void onSuccess() { if (isAdded()) { ToastManager.show(requireContext(), msg); render(); } }
        };
    }
}
