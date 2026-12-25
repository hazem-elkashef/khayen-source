# مين الخاين — source snapshot (0.6)

Build-ready sources for the Godot 4.4 Android project, without the binary assets.

Included: all GDScript (main/flow/net/hud/sim/view/ui/...), project.godot, sanitized export_presets.cfg
(keystore fields blank on purpose — the CI workflow injects them from repository secrets),
android/ build template sources (manifest, gradle files, gradle wrapper, res, src, config.gradle with
compileSdk/targetSdk 35, minSdk 24), .github/workflows/android.yml, relay/ (Cloudflare Worker draft,
not deployed), docs/online.md.

NOT included (large binaries, kept in Drive under Khayen-project):
assets/map0-3.img and ripples.img (WebP, ~2.9 MB total), assets/*.ogg audio, assets/ship*.tscn + models,
assets/font.ttf, assets/walk.json, walk_p.bin, the .godot import cache and any build output.
Copy those from Drive into assets/ before building; the scripts load them by the same relative paths.

Secrets: never commit the keystore or its password. CI expects KEYSTORE_BASE64 and KEYSTORE_PASSWORD
repository secrets.
