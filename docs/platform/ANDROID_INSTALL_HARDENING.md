# AETHERFALL — Android installation package hardening

**Work order:** AF-ANDROID-INSTALL-001.  
**Project:** AETHERFALL: REALMS COLLIDE.  
**Executor:** Existing GitHub/Godot 4.7.2 CI and the connected authorized Android test environment.  
**Status:** Debug package security and installability under verification; real Android GUI and real-finger/gamepad acceptance remains separate.

## What the prior APK audit actually found

The 0.3 Auto Tour APK had a valid exported Android MAIN/LAUNCHER **activity alias** pointing to the Godot activity. The earlier Android terminal launch failure cannot be treated as proof that this launcher was faulty because installation was unconfirmed. However, the **actual binary Android manifest** had two providers with the same authority: FileProvider and AndroidX Startup's InitializationProvider both used the package's ".fileprovider" authority. AndroidX Startup should instead use the package-specific ".androidx-startup" authority. Source: Android's official App Startup manifest guidance.

Each earlier GitHub CI debug build also used a different temporary signing certificate. Android disallows in-place updates over an existing installed package signed by a different certificate. The first hardened evaluation APK is isolated as **com.sire.aetherfall.installcheck**, version **0.4.0-installcheck** to avoid older package conflicts. This deliberate package change does not delete existing app data or upgrade older builds.

## What the new export pipeline verifies

1. Native Godot game startup, Xbox remaps, range interaction, and Auto Tour regression tests must pass.
2. The official Godot 4.7.2 editor and Android templates are downloaded with pinned SHA-256 values.
3. The exported APK is treated as **unverified intermediate**, never distributed directly.
4. tools/android/harden_manifest.py validates Android's binary manifest, launcher alias, min/target SDK, disabled backup, debug flag and zero requested permissions. It repairs exactly the known AndroidX provider-authority collision and refuses unexpected or malformed manifests.
5. The unsigned intermediate is **16 KiB page-aligned** with Android zipalign, signed again with the isolated debug key, then independently verified using Android apksigner (including APK Signature Scheme v2), AAPT, ZIP CRC checks, manifest evidence and native ARM64 library inventory.
6. Archive only the final signed APK, package report, signing certificate digest, original-source identity, test logs and installation instructions. Unverified intermediates and private keys stay outside CI artifacts.

### Secure update signing (optional, never in source)

For repeated updates to the *same* install-check package, configure BOTH GitHub Actions encrypted secrets **AETHERFALL_EVAL_KEYSTORE_B64** and **AETHERFALL_EVAL_KEYSTORE_PASSWORD**. The keystore must contain alias **androiddebugkey** and use the same key and store password. The secret is decoded into the temporary runner, not uploaded or logged. When no secrets exist, the workflow creates a temporary debug key and explicitly reports **NO UPGRADE CONTINUITY**. Never publish a real release with a debug key.

## Easiest owner install — only with owner's decision

Download the **signed** file aetherfall-installcheck-arm64-debug.apk to the phone's normal shared **Downloads** folder. On Samsung, open **My Files → Downloads**, tap the APK, inspect Android's system installation approval, choose **Install** then **Open**. On phones that require it, grant *only the trusted file manager* installation from that source and turn it off afterwards if desired. Never disable device-wide security protection. The verified new package name is different from the old Auto Tour test; no uninstall or data deletion is necessary to try the new build.

Launch the game, select **AUTO TOUR** and verify the 15-stage guided walkthrough. Switch **AUTO: OFF** to retake manual controls. Capture real device screenshots or video only with Android's normal screen recorder/media-projection consent and record the exact package hash, device, OS and FPS.

## Proof limitations

Passing zipalign, apksigner, AAPT, source security and native Godot regression gates establishes a **properly packaged, signed Android evaluation artifact**. It does **not** prove successful installation, actual Android GUI rendering, physical finger input, paired Xbox controller, tablet performance, thermal stability or approved final artwork. None of those outcomes may be marked PASS until genuine runtime evidence exists.

No production app is overwritten, no app is uninstalled automatically, no main-branch code is merged, and canonical artwork remains protected.
