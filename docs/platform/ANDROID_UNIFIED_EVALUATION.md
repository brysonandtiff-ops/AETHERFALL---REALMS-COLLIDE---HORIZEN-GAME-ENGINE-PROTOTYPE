# AF-UNIFIED-ANDROID-001 — Android evaluation build for the unified Unbound Reach

**Project:** AETHERFALL: REALMS COLLIDE | **Goal:** Export the *single* Hero Hub (Target/Dash, Warden Escort, Portal Drill) with saved Xbox mappings and touchscreen controls as a genuine Android ARM64 debug APK. **Executor:** Existing GitHub Actions and approved Godot 4.7.2 workflow. **Current state:** review draft, pending independent CI evidence. Parent code PR #45 at `2e01b6e1c157753c8da87aa4827fc6ebec5a9fc7`.

## Evidence rules

- This exports the existing game scene, not the separate greybox Practice Lab from PR #42. Keep both builds distinct.
- Official Godot editor and Android templates are SHA-256 verified as in the previously passing PR #42 workflow; use ephemeral debug signing on the disposable runner only.
- Dedicated package: `com.sire.aetherfall.unifiedeval`, ARM64 only, no unrelated runtime permissions intentionally enabled, no store release.
- Before export, run **actual Godot native** title -> Hub -> drills -> title, Xbox input persistence regression, and full Unbound Reach traversal/touch tests. These inject input: they do not validate a human's controller or fingers.
- Validate that the APK is a healthy archive, the manifest identifies the expected package, and native libraries are ARM64. Store the actual package manifest data, SHA256 and source commit in the time-limited CI artifact.
- **No automated APK installation, uninstall, device settings changes or release deployment.** Every CI run uses a new debug key, so one build may not upgrade another without wiping installed app data. Never uninstall autonomously.

## Real-phone acceptance gate — NOT DONE by exporting an APK

1. Owner approves an isolated install; confirm APK SHA-256 and current installed packages before making any changes.
2. On the phone, launch the actual title, enter the Hero Hub, use Target/Dash, Warden Escort and Portal Drill, then return to title; repeat after relaunch.
3. Test two **real simultaneous fingers** (move+look) with FIRE / AIM / JUMP / DASH / USE, rotate landscape/portrait as supported, verify safe areas / back navigation.
4. Pair and use a real Xbox USB or Bluetooth controller **only if connected and authorized**; test fine stick motion, both triggers, precision ADS, remap/save/reload, detach and fallback.
5. Record authentic screen video/screenshots, model, OS, FPS/frame time, memory, heat/battery and any crash logs. Repeat on a tablet before tablet acceptance.

**Truth standard:** A successful APK export proves a package exists and native test code ran; the phone headless Godot success from the previous milestone does not prove Android app launch, graphics, touch or physical Xbox support. No canonical hero art or registered owner assets are replaced. Keep this branch in draft until independent approval.
