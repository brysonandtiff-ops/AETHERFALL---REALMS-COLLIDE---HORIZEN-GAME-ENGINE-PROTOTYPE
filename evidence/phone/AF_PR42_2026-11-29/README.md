# AF-MOBILE-APK-001 — actual Samsung phone processor verification (2026-11-29)

**Status:** `PACKAGING_PASS / ON_DEVICE_HEADLESS_PASS / INSTALLED_ANDROID_GUI_NOT_TESTED`  
**Owner project:** AETHERFALL: REALMS COLLIDE. **Executor:** authorised Remote Desktop Commander Android/Termux device and existing GitHub repository tools. **Release:** NOT authorised; no application installed or settings modified.

## Evidence and provenance

- Device: Samsung `SM-F976B`, Android `17`, `arm64-v8a`, observed from `getprop` on the connected Android device.
- On-device native command-line engine: `Godot 4.7.stable.termux` (distinct from the official `Godot 4.7.2` editor used for CI export).
- CI archive: `AETHERFALL-practice-lab-pr42-build-evidence.zip` already present in the phone Downloads directory. CI build evidence records export source `d2422da34ae5be9133838c22674315823349f65b` (PR merge/test ref, **not** an assertion that this revision equals the branch head).
- Debug APK: `AETHERFALL-practice-lab-pr42-android-arm64-debug.apk`, declared package `com.sire.aetherfall.practicelab`.
- Verified on-device APK SHA-256 matches the SHA recorded inside the CI archive: `fa9d2439a93c8ddffa0ae0e5e56c82afed0609514fd23fa1015adbda7d0cb3df`.
- `unzip -tq` found no compressed-archive errors.
- Extracted only the APK's `assets/*` resources to an isolated Termux test directory. No system installation, no app settings changes, no production app changes.

## Real executed test and result

On `2026-11-29T06:14:09Z`, ran the command-line Godot test against the **exported assets extracted from that hash-verified APK**:

```sh
godot --headless --path "<verified-APK-assets-extract>" --script res://tests/practice_lab_smoke.gd
```

Returned `TEST_EXIT_CODE=0`. Bundled test output:

```text
PASS: native Godot headless scene, simulated touch move/fire/hit/dash, HUD wiring
NOT_TESTED: physical touchscreen, Android/iOS export, FPS, controller hardware, visuals
```

The APK's Android export itself was verified in GitHub Actions; the above is **phone CPU running Termux Godot with compiled exported resources**, not a native installed APK launch. See [phone terminal log](./termux-packaged-resource-smoke.log). Local original phone-log SHA-256 (from the completed command): `58060f9016ca26e710bd54a93eaffb6d67e24eb1247e40645807b1747d865f98`. The repository log is a transcription of that runtime stdout/stderr, not a claim of independent photographic evidence.

## Remaining device acceptance — NO FALSE PASS

- **NOT_RUN:** install/launch Android package in the native Android runtime. `pm path com.sire.aetherfall.practicelab` did not return an installed package.
- **NOT_RUN:** real multitouch movement + look + fire, orientation, gesture insets, resume/focus handling in the installed app, Bluetooth Xbox controller, frame times, RAM, battery, thermal and crash checks.
- **NOT_RUN:** real physical tablet trial.
- **BLOCKED:** ordinary Termux `screencap -p` returned `Failed to take take screenshot. Capturing failed.` Do not substitute an AI illustration, desktop capture or simulated video as physical-phone proof.
- **NO AUTOMATIC INSTALL:** the Android build work order explicitly requires respecting install prompts and preserving user apps/data. The packaged APK uses an ephemeral debug signing key, so upgrading unrelated previous installs would be unsafe without checking the installed package first.

**Acceptance gate:** obtaining user-approved installation and a permitted genuine Android UI capture/input channel, then running the work order's real hands-on checks. Keep this PR in draft until those checks and owner review.
