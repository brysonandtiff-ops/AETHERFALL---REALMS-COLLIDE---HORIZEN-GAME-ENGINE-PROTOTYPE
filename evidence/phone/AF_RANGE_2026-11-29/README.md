# AETHERFALL / UNBOUND REACH — Real Android hardware test receipt

**Work order:** AF-RANGE-002-PHONE-20261129  
**Project:** AETHERFALL: REALMS COLLIDE  
**Executor:** Authorised Remote Desktop Commander on the user's paired Android device, existing `godot` binary in Termux.  
**Source under test:** `2ab68a8e7ebfd5663fa51e96d38fe5a30d309f5b`, existing draft PR #34 (`build/unbound-reach-bridge-drill-v1`).  
**Date:** 2026-11-29, Australia/Perth.  
**Device platform:** Android 17, SM-F976B, ARM64 (actual phone; not a cloud emulator).  
**Runtime binary:** `Godot Engine v4.7.stable.termux`, **not** the separate pinned 4.7.2 Linux CI binary.  
**Scope:** Actual Android hardware CPU / Termux native headless gameplay test and local HTTP serving; **not** a graphical Android app or genuine finger input acceptance.

## FIND / PLAN / BUILD
- Found connected authorised Android device, required tools `git`, `python3`, `godot`.
- Cloned the existing PR #34 exact source into isolated `~/downloads/AETHERFALL_PHONE_VALIDATION_20261129/repo`; did not edit repository sources or owner master art.
- Successfully imported `game/project.godot` in the Termux native Godot editor's headless mode.
- Started isolated **HORIZEN** web runtime from the previously verified source-linked artifact on a loopback-only server, `http://127.0.0.1:8080`.

## TEST / REPAIR / RETEST
- Native scene test: `godot --headless --fixed-fps 60 --path game --script tests/range/bridge_drill.gd`, **15/15 PASS**, including sentry gallery, projectile-target knockdown and respawn, WASD collision, lose/reset, Warden protected win and checkpoint fall recovery. End state: courier rescued at 86 HP.
- Simulated mobile input test **on real Android hardware**: `AF_FORCE_TOUCH_UI=1 godot --headless --fixed-fps 60 --path game --script tests/range/mobile_controls.gd`, **17/17 PASS**. Includes viewport layout checks, synthetic dual-finger drag, fake button presses, start/reset and rig swap. The events were programmatically injected, not physical finger touches.
- Exact native source: `2ab68a8e7ebfd5663fa51e96d38fe5a30d309f5b`, archive retains original CI run `46144225093` and browser emulation run `46144225088` separate from this hardware run.
- Downloaded the **unchanged** HORIZEN browser artifact `15263196077` on the phone and checked SHA-256: `9419dd44bcdd359c0243e1fc13e2ab81212f12e48fae3ddfa6c381f5350eadd9`, matching the GitHub Actions artifact digest.
- The phone's local server returned HTTP 200 and expected content types for **7/7** resources: HORIZEN shell, game HTML, JS, PCK, WASM, CSS and bootstrap JS. The HORIZEN shell retained the strict global CSP; only exact Godot index route allowed `wasm-unsafe-eval`.

## PROVE
- Original phone native bridge log: `phone-native-bridge.log`, on-phone SHA-256 `c46d0447ea0fff42729ec0d2f2e8df0ce5c271ddaf3cd3ef66f1b8552fc5be92`.
- Original phone input log: `phone-native-touch.log`, on-phone SHA-256 `690ab6e125e63ce436c8d84de7a9a07d3dcf528497962901a3148b969cc8d3b3`.
- Readable logs are copied into this folder; authoritative phone originals remain in the isolated Termux test directory. Source commit, run IDs and version recorded above.
- No original character art or asset status changed.

## LIMITATIONS / HOLD
- Native gameplay and touch tests executed in headless Termux; this is valid phone-hardware computation, **not** native Android APK acceptance or real onscreen touchscreen interactions.
- Android `screencap` failed with “Capturing failed”; no authentic on-phone screenshot/video obtained.
- Android `am start` dispatched the URL intent; without a captured activity/rendered frame, successful phone browser playback and touch interaction remain **NOT VERIFIED**.
- The Termux Godot binary reports 4.7.stable.termux, not exact 4.7.2, so cross-version equivalence isn't claimed.
- No real frame-time, battery, thermals, memory, physical Xbox controller, source-to-model art, multiplayer or release proof.
- Keep PR #34 draft and retain main unchanged until owner acceptance and actual touch/render capture.

**Next acceptance:** Show a genuine Android on-screen video with touch movement/look/fire/guard, verify target FPS and memory, then test first approved hero import without canon drift.
