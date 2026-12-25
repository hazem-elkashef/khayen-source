package com.hazemelkashef.khayen;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.UsedByGodot;
import org.godotengine.plugin.v2.GodotPlugin;

/**
 * Hands the URL that launched the app to GDScript.
 *
 * The lobby shows a QR with khayen://join?code=XXXXX. Scanning it opens this app with that URL as
 * the intent data; GDScript asks this plugin for it and joins the room directly.
 *
 * Godot itself does not surface Android intent data, which is why this exists.
 */
public class DeeplinkPlugin extends GodotPlugin {
    private String lastUrl = "";

    public DeeplinkPlugin(Godot godot) {
        super(godot);
    }

    @NonNull
    @Override
    public String getPluginName() {
        return "Deeplink";
    }

    /** The URL the activity was launched with, or "" when it was launched normally. */
    @UsedByGodot
    public String getLaunchUrl() {
        String url = readIntent();
        if (!url.isEmpty()) {
            lastUrl = url;
        }
        return lastUrl;
    }

    /** Clears the stored URL so the same link is not handled twice. */
    @UsedByGodot
    public void clearLaunchUrl() {
        lastUrl = "";
    }

    @Nullable
    private String readIntent() {
        Activity activity = getActivity();
        if (activity == null) {
            return "";
        }
        Intent intent = activity.getIntent();
        if (intent == null) {
            return "";
        }
        Uri data = intent.getData();
        if (data != null) {
            return data.toString();
        }
        // Some launchers hand the link over as an extra instead of as data.
        String extra = intent.getStringExtra(Intent.EXTRA_TEXT);
        if (extra != null && extra.startsWith("khayen://")) {
            return extra;
        }
        return "";
    }
}
