package org.lineageos.grover.displayeffects;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Intent;
import android.os.Bundle;

/** Compatibility trampoline for old builds; both packages use the system UID. */
public final class DisplayEffectsActivity extends Activity {
    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        try {
            startActivity(new Intent().setClassName("com.android.settings",
                    "com.android.settings.Settings$GroverDisplayPerformanceActivity"));
        } catch (ActivityNotFoundException | SecurityException ignored) {
            // Upgrading Settings and the compatibility APK separately is supported.
        }
        finish();
    }
}
