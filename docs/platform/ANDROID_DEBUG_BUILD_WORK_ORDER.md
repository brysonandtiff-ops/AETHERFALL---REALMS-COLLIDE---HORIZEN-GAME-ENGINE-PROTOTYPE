# AF-MOBILE-APK-001 — Android smartphone/tablet evaluation package

**Project:** AETHERFALL: REALMS COLLIDE  
**Goal:** Export a genuine installable Android test package from the Godot 4.7.2 practice-range gameplay branch, then require real phone/tablet acceptance.  
**Authorised executor:** GitHub-connected ChatGPT using existing repository CI; no new S.I.R.E. agent, store submission or release authorised.  
**Parent work:** draft PR #36 (mechanics range) at `8b091bfabf70fd94a26e3f4257c2f9479d80ff0a`; requirements draft PR #35 remains under review.  
**Current status (before workflows are inspected):** ANDROID_EXPORT_PROPOSED / NOT_DEVICE_TESTED.  
**Scope:** debug-only ARM64 APK, not a finished game or public store package. Existing locked art, models and exact SHA records are untouched.

## Build contract

- Godot editor binary 4.7.2, Linux x86_64: official release and pinned SHA256 `cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4`.
- Matching Godot 4.7.2 export template pack: official release and pinned SHA256 `f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011` (large download); extract Android debug/release templates without trusting unverified third-party APKs.
- Android CI runner creates a disposable **debug** keystore outside Git; no real release key or credentials are stored or uploaded.
- Prebuilt Android templates choose their own SDK levels; Gradle-only min/target SDK overrides are intentionally not set. Verify the packaged values from the actual APK before compatibility claims.
- Unique temporary test package `com.sire.aetherfall.practicelab`; no overwrite of any existing production app. Only ARM64 CPU target for this first evaluation; add other architectures after compatibility evidence.
- A successful CI export and ZIP/hash check prove **packaging** only. They never prove launch or gameplay on Android or tablets.
- APK must not request unrelated permissions or be submitted to an app store; no automatic installation or device settings changes.
- Each CI run uses a fresh debug key, so packages from different runs cannot be upgraded over one another. Preserve user data before any uninstall; do not erase existing installs autonomously.

## Device test plan (separate from CI package pass)

1. Confirm actual install capability and verify package hash/model/OS/storage; do not bypass Android install permission prompts.
2. Launch in landscape; verify bootstrap and entry into the temporary Unbound Reach mechanics range.
3. Test **real simultaneous** move + look + fire using on-screen controls, hit feedback, jump, dash, aim, pause/back, return/relaunch, orientation/gesture behavior and full-screen safe areas.
4. Test a real supported Bluetooth Xbox controller after explicit pairing; validate sticks, triggers, jump/dash, back, disconnect/fallback. Never assume pairing is available.
5. Capture **unaltered Android screen video/screenshots** with model, OS, tested app SHA, date, audio and input results. Measure actual FPS, RAM, thermal behavior and crash logs. Repeat on at least one *tablet* before claiming tablet acceptance.
6. Mark test results PASS, FAIL or NOT_RUN individually. Validate other handset tiers, iPhone/iPad using a separate authorised Apple build environment, then full hero/map parity.

## Known limitations

- This work uses a temporary Godot greybox test pilot and training targets rather than approved character GLBs or fully art-directed level.
- Builds are evaluation-only. Internet/multiplayer, progression, final HUD and character selection are not implemented.
- Godot 4.7.2 CI build and phone/tablet acceptance are separate proof gates. A physical phone may be connected, but that is not evidence that this APK launched.
- Cross-platform capability is a release requirement, not a current claim.

**Validation commands:** existing `python3 tools/validate_structure.py`, `python3 -m unittest discover -s tests -v`, native Godot smoke workflow, and Android debug export workflow. Record exact commit and workflow URLs; do not merge draft PRs without required S.I.R.E. independent review.
