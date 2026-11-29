# AF-MOBILE-AUTO-001 — Practice Lab guided auto-run

**Project:** AETHERFALL: REALMS COLLIDE
**Goal:** Add the owner-requested ON/OFF guided test-tour mode to the existing mobile/PC greybox Practice Range so progress can be inspected visually without holding controls.
**Executor:** Existing authorised GitHub-connected ChatGPT and pinned Godot CI tools. No new agent authorised.
**Source base:** `feature/android-debug-export-20261129` at `1afbcdee71e51e487cac80a887a82cad47ca0d54`. Depends on draft PR #42 and prior PR #36.
**Status at work order creation:** SOURCE_IMPLEMENTED / NATIVE_CI_PENDING / ACTUAL_APK_TOUCH_NOT_VERIFIED.
**Completion criteria for this scoped engineering work order:** Godot parses the controls, AUTO traverses *all currently implemented* mechanics, visibly labels its phase, cleanly stops and releases inputs, manually touched controls take over, authentic non-device engine screenshot/frame evidence is archived.

## Behaviour and limits

- Adds a greybox `AUTO: OFF` / `AUTO: ON` button alongside the existing `BACK` button, using the same stock Godot button styling. **No approved visual identity, character, environment, weapon or art assets are changed.** Final mobile HUD art/layout needs its own canon infographic and owner review.
- Cycles through TARGET FIRE, MOVE + FIRE, DASH, JUMP + AIM, and LOOK + FIRE, with phase name in the existing status text. It uses the exact temporary player input methods used by touch and controller, not fake character animation.
- Loops only while enabled; reset at the start of each demo cycle prevents uncontrolled running into arena walls. OFF clears movement, aim, fire, jump and dash immediately, never touching player saved data or changing production checkpoints.
- Touching manual controls while AUTO is enabled disables AUTO and restores manual control. The BACK control also stops AUTO before leaving. No autoplay in the game's main menu; the player opts in inside the training scene.
- The tour covers only mechanics *currently implemented in the greybox*. It does **not** falsely simulate missing heroes, abilities, matchmaking, multiplayer, support healing, drone AI, character selection or the final art direction.

## Test gates

1. Existing repository structural and adversarial safety checks.
2. Exact Godot 4.7.2 native import/startup and original Practice Range smoke.
3. New `game/tests/auto_practice_smoke.gd`: verifies opt-in state, all five phases, actual fire/hit, dash and jump via CharacterBody3D, full-cycle repeat, OFF cleanup and manual HUD button/touch takeover.
4. CI Godot virtual-display screenshot and 40 authentic rendered frames with AUTO ON. These are **desktop CI-native Godot proof**, not physical touchscreen or phone rendering.
5. Android debug APK export and archive for this source SHA if CI passes. Any packaging result is separate from installation and testing.
6. **Real phone/tablet acceptance remains blocked** until normal Android install permission and physical interactive launch/gesture testing are completed. No privilege bypass, forced sideload, automatic install, deletion of older apps, changes to protected art or merges.

**Device checkpoint:** Samsung SM-F976B (Android 17) remains connected; older PR #42 APK is hash-matched in Downloads but the system launcher could not resolve an installed `com.sire.aetherfall.practicelab` package. A Termux Godot headless test passing is not a native APK touch test.

**Risk and rollback:** AUTO temporarily overrides the pilot's `touch_move` and `touch_actions` only while explicitly ON; direct manual buttons or OFF release them. The implementation is isolated in `practice_auto_run.gd` and a narrow HUD adapter. Close this dependent draft PR without merge to leave existing builds and owner assets unchanged. Re-test the exact merged SHA after independent review.
