package com.hazemelkashef.khayen;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Collections;
import java.util.List;

/**
 * Hands the URL that launched the app to GDScript.
 *
 * The lobby shows a QR with khayen://join?code=XXXXX. Scanning it opens this app with that URL as
 * the intent data; GDScript asks this plugin for it and joins the room directly.
 *
 * Godot itself does not surface Android intent data, which is why this exists.
 *
 * Uses the v1 plugin API (org.godotengine.godot.plugin.GodotPlugin): the engine library shipped
 * with Godot 4.4 has no org.godotengine.plugin.v2 package, so the v2 base class does not compile here.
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

    /** Exposed through {@link UsedByGodot}; the v1 API still asks for this list. */
    @NonNull
    @Override
    public List<String> getPluginMethods() {
        return Collections.emptyList();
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
