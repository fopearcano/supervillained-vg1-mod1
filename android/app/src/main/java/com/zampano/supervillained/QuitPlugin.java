package com.zampano.supervillained;

import android.app.Activity;
import android.content.ActivityNotFoundException;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.net.Uri;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;

/**
 * The app's own native bits (src/core/native.ts): QUIT on the title screen closes the app
 * (AppQuit.quit()); links (SUPERVOID EDITIONS) open in the phone's browser (AppQuit.openUrl());
 * OPTIONS > LANDSCAPE lets the app turn with the phone (AppQuit.setOrientation()).
 */
@CapacitorPlugin(name = "AppQuit")
public class QuitPlugin extends Plugin {
    @PluginMethod
    public void quit(PluginCall call) {
        call.resolve();
        getActivity().runOnUiThread(() -> getActivity().finishAndRemoveTask());
    }

    /** Where OPTIONS > LANDSCAPE is kept for the next launch (MainActivity reads it before the page loads). */
    static final String PREFS = "supervillained";
    static final String AUTO_ROTATE = "autoRotate";

    /**
     * OPTIONS > LANDSCAPE: {auto: true} turns the app with the phone while its auto-rotate is on
     * (SCREEN_ORIENTATION_USER: with auto-rotate off it stays as the phone is locked); false keeps
     * it portrait. Remembered, so the next launch starts the same way.
     */
    @PluginMethod
    public void setOrientation(PluginCall call) {
        boolean auto = Boolean.TRUE.equals(call.getBoolean("auto", true));
        Activity activity = getActivity();
        activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putBoolean(AUTO_ROTATE, auto).apply();
        activity.runOnUiThread(() -> applyOrientation(activity, auto));
        call.resolve();
    }

    static void applyOrientation(Activity activity, boolean auto) {
        activity.setRequestedOrientation(
            auto ? ActivityInfo.SCREEN_ORIENTATION_USER : ActivityInfo.SCREEN_ORIENTATION_PORTRAIT);
    }

    @PluginMethod
    public void openUrl(PluginCall call) {
        String url = call.getString("url");
        if (url == null || !(url.startsWith("https://") || url.startsWith("http://"))) {
            call.reject("not a web link");
            return;
        }
        try {
            Intent intent = new Intent(Intent.ACTION_VIEW, Uri.parse(url));
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
            getActivity().startActivity(intent);
            call.resolve();
        } catch (ActivityNotFoundException e) {
            call.reject("no browser");
        }
    }
}
