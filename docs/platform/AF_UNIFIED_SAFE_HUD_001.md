# AF-UNIFIED-SAFE-HUD-001 — unified Hero Hub Android/tablet safe touch areas

**Project:** AETHERFALL: REALMS COLLIDE — The Unbound Reach  
**Owner-directed goal:** Make the already playable unified Hub HUD usable on smartphone and tablet screens with notches and system-gesture areas.  
**Authorized executor:** Existing GitHub-connected Godot CI and connected Samsung Android Termux Godot.  
**Parent:** dependent draft PR #55 (the new real hologram tap-to-launch work), head `739da689cf5b428a708f3dbb7971e41b37a41cac`.  
**Status:** New dependent draft. No merge, Android app installation, device settings change, signed production release, or canonical art modification.

## FIND / PLAN

The unified Hub `_layout_touch_controls(view)` originally placed all eight action buttons and the analogue pad relative to the outer screen rectangle, ignoring Android display insets. Its AUTO switch also used screen-edge positions. Separate PRs #54/#56/#57 target the older mobile Practice Lab implementation and were not duplicated or silently merged.

## RED (actual Godot on Android CPU)

Added `game/tests/unified_mobile_safe_hud_test.gd`. On authorized Samsung SM-F976B, Android 17 ARM64, `Godot 4.7.stable.termux`, ran the new test at exact `47cba7a6a4aaf761b9868ac74d373f5e981fad21` before repairing layout. Each of five synthetic inset cases exposed action or analog-pad unsafe placement (test exit 1). Existing practice launch and AUTO toggle passed.

Synthetic viewport/safe examples are 844×390 with side cutout, 390×844 with portrait navigation insets, 1024×768 tablet, 1280×720 desktop-like landscape, and 420×915 portrait phone. They are **not** measured physical screen-safe rectangles from the connected Android UI.

## BUILD / FIX

- Use Godot's `DisplayServer.get_display_safe_area()` on native Android/iOS and proportionally translate display physical pixels to viewport logical dimensions. Linux/desktop fallback is the full viewport. This mapping assumes the game's fullscreen native mobile window; a real device GUI test remains required.
- Use one optional, viewport-local safe rectangle override in `_layout_touch_controls` and `_layout_auto_ui` for deterministic native tests. Do not change device settings or manufacture fake gameplay.
- Clamp existing eight action buttons, left analog pad, thumb, and AUTO ON/OFF switch inside safe rectangles with no overlap. Preserve touch target sizes and analogue behavior.
- Recompute on viewport/safe-zone change and when Xbox controller settings open/close. Hide the optional inspection progress over narrow modal panels; never hide the AUTO switch.
- Use the existing Godot 4.7.2 pinned Hub Vista CI to run the new native regression and capture genuine 844×390 and 390×844 software-rendered mobile HUD screenshots. Captures must be identified as Linux Godot/llvmpipe, not Android UI.

## TEST / RETEST

First repaired phone-native `AF_UNIFIED_SAFE_HUD_RESULT PASS` at `a9f1c57a6b58d4d10b3ea8310340888d1446aa07`. All six inherited native suites also passed on the same Samsung processor: `AF_HUB_TOUCH_RESULT`, `AF_VISTA_RESULT`, `XBOX_RANGE_NATIVE_PASS`, `AETHERFALL_UNIFIED_STARTUP_PASS`, `AETHERFALL_AUTO_TOUR_PASS`, `UNBOUND_REACH_NATIVE_PASS` (exit 0 each).

**Still required:** pinned CI checks against final head and real rendered viewport capture; exact source/commit and media checksums. Do not claim a visual pass before seeing genuine captures.

## HOLD / PROVE / FINISH

This is headless native input/layout logic on ARM64 and Linux software-rendered evidence, NOT an installed Android APK test. No physical fingertip input, actual Android notch/gesture inset, physical Bluetooth controller, phone/tablet GPU FPS, battery/thermal, production character assets, multiplayer or final game release is verified. Preserve draft until authorized phone/tablet acceptance and owner art review.
