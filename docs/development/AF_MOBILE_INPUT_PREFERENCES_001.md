# AF-MOBILE-INPUT-001 — Persistent input-profile technical milestone

**Project:** AETHERFALL: REALMS COLLIDE
**Goal:** Make the existing practice-range movement/aiming code safely accept and persist adjustable look sensitivity, inverted vertical look and virtual-joystick travel radius. Preserve existing temporary HUD graphics and approved visual canon.
**Authorised executor:** GitHub-connected ChatGPT using existing S.I.R.E. review process and pinned native Godot CI; no new agent.
**Parent:** draft PR #56 at source `8d2471fce8538d93e2d1ccc08459259bfa6539bc` (dependent on #54/#50/#42/#36).
**Scope status:** TECHNICAL_BACKEND_PROPOSED / REAL_APK_UI_NOT_VERIFIED. This work does not claim owner-approved settings UI or mobile release readiness.

## Functional contract

- Keep Godot `user://` user-preferences storage separate from source art, engine exports, scene files, canonical assets and signing secrets. No external network/API or subscription is needed.
- Default look sensitivity 1.0, user-selectable backend range 0.5–2.5. Default vertical look normal; allow inverse. Default touch movement radius 90 logical pixels, range 65–140.
- Use versioned Godot ConfigFile values. Clamp out-of-bounds numerics; reject NaN/infinity and unknown field types; unknown settings version falls back to safe defaults without deleting future user data. Tests use unique temporary user:// file paths and must not overwrite real user preferences.
- Wire the existing mobile HUD's input path and the shared player camera movement path to the loaded profile on scene creation. The `update_control_preferences` method is a technical adapter for a **future separately approved final settings screen**, not proof that a current physical player can edit settings visually.
- Look preference affects mouse, gamepad right stick and mobile look drag through the common `apply_look` action. Touch movement uses the per-profile radius. Keep AUTO, focus loss, manual takeover, safe-area and existing gameplay paths intact.
- Existing HUD presentation/owner-approved artwork remain unchanged; no new designed UI or infographic claims.

## Acceptance and evidence

1. Existing repository Git preflight and structural/adversarial tests.
2. Official native Godot 4.7.2 import/boot and prior gameplay/AUTO/focus/safe-layout tests.
3. New `game/tests/mobile_input_preferences_smoke.gd` loads saved file in an independent instance and verifies settings bounds, malformed values, unknown schema, look yaw/pitch and virtual-joystick radius, restoring defaults in memory and removing only the unique temporary test file.
4. Run exact source on Android ARM64 Termux Godot when connected; this is device hardware execution of an engine test, **not** physical APK launch or actual touch gestures.
5. Produce valid Android ARM64 debug APK with ephemeral signing, checksum and CI source-identity. CI virtual-display captures can show existing test HUD, but cannot certify settings accessibility or phone rendering.
6. Require separately reviewed interactive settings GUI/canonical design, physical APK installation, real touch/gamepad tests and physical phone/tablet performance evidence before claiming complete mobile controls.

**Existing blocker:** Aetherfall debug APK saved in Samsung Downloads has not been verified as installed: ordinary Android launcher could not resolve the package. Do not bypass Android security prompts, modify installed packages or install/release without explicit owner approval through Android's normal UI.

**Rollback:** Close the dependent draft PR without merging. No existing profile files on the connected phone are intentionally changed by this review branch; test files are unique and transient.
