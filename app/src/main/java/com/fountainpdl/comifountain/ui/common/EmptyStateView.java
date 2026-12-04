package com.fountainpdl.comifountain.ui.common;

import android.content.Context;
import android.util.AttributeSet;
import android.view.Gravity;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.TextView;
import com.fountainpdl.comifountain.R;
import com.google.android.material.color.MaterialColors;

/**
 * Centered brand illustration + message. The two brand images alternate between screens:
 * android:tag="logo" uses the full logo, anything else the square icon. android:text is the message.
 */
public class EmptyStateView extends LinearLayout {
    private final TextView text;

    public EmptyStateView(Context c, AttributeSet a) {
        super(c, a);
        setOrientation(VERTICAL);
        setGravity(Gravity.CENTER);
        int pad = Math.round(32 * c.getResources().getDisplayMetrics().density);
        setPadding(pad, pad, pad, pad);
        ImageView img = new ImageView(c);
        boolean logo = "logo".equals(getTag());
        img.setImageResource(logo ? R.drawable.cf_logo : R.drawable.cf_icon);
        img.setAlpha(0.85f);
        if (!logo) { img.setClipToOutline(true); img.setOutlineProvider(new android.view.ViewOutlineProvider() {
            @Override public void getOutline(android.view.View v, android.graphics.Outline o) {
                o.setRoundRect(0, 0, v.getWidth(), v.getHeight(), v.getWidth() * 0.22f); } }); }
        int sz = Math.round(96 * c.getResources().getDisplayMetrics().density);
        addView(img, new LayoutParams(sz, sz));
        text = new TextView(c);
        text.setGravity(Gravity.CENTER);
        text.setTextSize(15);
        text.setTextColor(MaterialColors.getColor(c, com.google.android.material.R.attr.colorOnSurfaceVariant, 0));
        text.setPadding(0, Math.round(16 * c.getResources().getDisplayMetrics().density), 0, 0);
        addView(text, new LayoutParams(LayoutParams.MATCH_PARENT, LayoutParams.WRAP_CONTENT));
        if (a != null) {
            android.content.res.TypedArray t = c.obtainStyledAttributes(a, new int[]{android.R.attr.text});
            CharSequence s = t.getText(0);
            if (s != null) text.setText(s);
            t.recycle();
        }
    }

    public void setText(CharSequence s) { text.setText(s); }
}
