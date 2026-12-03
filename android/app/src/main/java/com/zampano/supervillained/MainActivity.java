package com.zampano.supervillained;

import android.content.Context;
import android.content.res.Configuration;
import android.os.Bundle;
import android.view.WindowManager;

import androidx.activity.OnBackPressedCallback;
import androidx.core.view.WindowCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.core.view.WindowInsetsControllerCompat;

import com.getcapacitor.BridgeActivity;

/**
 * Fullscreen (immersive) game activity, portrait, or turning with the phone (OPTIONS > LANDSCAPE,
 * while the phone's auto-rotate is on: QuitPlugin.setOrientation, remembered for the next launch).
 * Turning does not restart the activity (configChanges in AndroidManifest.xml): the page lays out again.
 * - Hides the status and navigation bars (they come back with a swipe, then hide again).
 * - Keeps the screen on while playing.
 * - The hardware back button opens/closes the in-game pause menu instead of quitting:
 *   it dispatches a "svback" event to the web page (see src/main.ts).
 * - QUIT on the title screen calls QuitPlugin (AppQuit.quit() in src/core/native.ts).
 */
public class MainActivity extends BridgeActivity {
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        // Our own plugin (QUIT on the title screen) must be registered before the bridge starts.
        registerPlugin(QuitPlugin.class);
        super.onCreate(savedInstanceState);
        // OPTIONS > LANDSCAPE as last chosen (on until turned off), before the page has loaded.
        QuitPlugin.applyOrientation(this,
            getSharedPreferences(QuitPlugin.PREFS, Context.MODE_PRIVATE).getBoolean(QuitPlugin.AUTO_ROTATE, true));
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
        hideSystemBars();
        getOnBackPressedDispatcher().addCallback(this, new OnBackPressedCallback(true) {
            @Override
            public void handleOnBackPressed() {
                if (getBridge() != null) getBridge().triggerWindowJSEvent("svback");
            }
        });
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) hideSystemBars();
    }

    @Override
    public void onConfigurationChanged(Configuration newConfig) {
        super.onConfigurationChanged(newConfig);
        // Turned: the bars stay hidden on the new side.
        hideSystemBars();
    }

    private void hideSystemBars() {
        WindowCompat.setDecorFitsSystemWindows(getWindow(), false);
        WindowInsetsControllerCompat controller =
            WindowCompat.getInsetsController(getWindow(), getWindow().getDecorView());
        controller.hide(WindowInsetsCompat.Type.systemBars());
        controller.setSystemBarsBehavior(WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE);
    }
}
