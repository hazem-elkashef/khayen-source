package com.hazemelkashef.khayen;

import android.app.Activity;
import android.content.Intent;
import android.net.Uri;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;

import java.util.Collections;
import java.util.List;

/**
 * Hands the URL that launched (or re-focused) the app to GDScript.
 *
 * The lobby shows a QR with khayen://join?code=XXXXX. Scanning it opens this app with that URL as
 * the intent data; GDScript asks this plugin for it and joins the room directly.
 *
 * Written against the Godot 4.4 plugin API (org.godotengine.godot.plugin.GodotPlugin, v1):
 * there is no org.godotengine.plugin.v2 package in the 4.4 engine library. Method discovery is done
 * by the engine scanning for @UsedByGodot, so getPluginMethods() stays empty on purpose.
 */
public class DeeplinkPlugin extends GodotPlugin {
    // The URL we already handed to GDScript, so showing the menu again does not re-join the room.
    private String consumedUrl = "";

    public DeeplinkPlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "Deeplink";
    }

    @Override
    public List<String> getPluginMethods() {
        // The engine discovers @UsedByGodot methods by reflection.
        return Collections.emptyList();
    }

    /** The URL the activity was launched with, or "" when there is nothing new to handle. */
    @UsedByGodot
    public String getLaunchUrl() {
        String url = readIntent();
        if (url.isEmpty() || url.equals(consumedUrl)) {
            return "";
        }
        return url;
    }

    /** Marks the current URL as handled so the same link is not acted on twice. */
    @UsedByGodot
    public void clearLaunchUrl() {
        consumedUrl = readIntent();
    }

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
