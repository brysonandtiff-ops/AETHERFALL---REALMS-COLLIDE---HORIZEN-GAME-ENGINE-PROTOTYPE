# AF-MOBILE-SAFE-HUD-001 — Responsive safe-area alignment

**Project:** AETHERFALL: REALMS COLLIDE
**Goal:** Keep the existing Practice Lab touch HUD usable on landscape phones, foldables and tablets with varied aspect ratios, camera cutouts and system gesture areas.
**Authorised executor:** ChatGPT using the existing connected GitHub development and native Godot CI tools. No new S.I.R.E. agents.
**Parent source:** draft PR #54 at exact SHA `fb97a58e88da2a2104f2f0cad68e0815032131a4` (dependent on PRs #50, #42 and #36).
**Work status:** Source implemented for review. Native engine, Android export and device checks must be reported separately; no mobile-playability promotion.
**Completion criterion for this scoped task:** In actual Godot, retain all six original buttons within simulated safe rectangles for five test viewport sizes; preserve actions, thumb input regions and AUTO; pass full source checks; produce genuine engine capture and a separately signed debug APK.

## Scope and implementation
- Do not redesign the approved AETHERFALL look or introduce new heroes, backgrounds, icons, models or visual assets. Reposition only *existing* temporary greybox HUD controls.
- `game/scripts/ui/mobile_safe_layout.gd`: calculate safe logical canvas from the OS physical safe-area rectangle and physical display size; handle missing/invalid cutout information. Proportional button positions and font sizing are technical adaptations of existing UI.
- `game/scripts/ui/mobile_lab_hud.gd`: call the reusable layout adapter on first load, viewport size change and foreground return; place original FIRE/JUMP/DASH/AIM/AUTO/BACK buttons, labels and gameplay stats within the logical safe rectangle; keep aiming crosshair on camera center; refuse new movement/look gestures that originate outside that safe area.
- `game/tests/mobile_safe_layout_smoke.gd`: five landscape viewport and safe-inset cases (16:9 phone, compact phone, compact aspect, 16:10 tablet, large tablet), button safe containment and non-overlap, synthetic two-finger movement/aim and direct FIRE touch-down/up. Test-generated safe rectangles are **not actual hardware cutout measurements**.
- CI changes are additive to the existing native Godot 4.7.2 import/startup, AUTO test, interruption recovery, source-integrity and graphical capture work. Do not weaken security or art gates.

## Acceptance limits and next steps
- **PASS only after actual CI logs:** source safety, native Godot canvas tests, Android debug APK export and checksums.
- **Still NOT_RUN:** exact native APK installation and graphical launch on physical Samsung, real finger touch layout near actual cutouts, actual tablet device, real Xbox gamepad, frame-rate/thermal profiling, iOS/iPadOS export, full approved hero/range content and multiplayer.
- Device screenshot/video must come from a real application running on the physical device. Virtual-display Godot frames are authentic engine proof only, not device proof.
- No standalone final HUD art/canon decision is made by this adaptive positioning. Any visual redesign still needs the approved infographic and owner review.
- Preserve the previously staged PR #54 APK; never overwrite an installed game or bypass Android installation permission.

**Rollback:** Close the dependent draft PR without merge; no main branch changes, paid dependencies, signing credentials or forced device changes.
