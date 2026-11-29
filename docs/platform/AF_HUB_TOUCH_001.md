# AF-HUB-TOUCH-001 — Holographic pedestal fingertip selection

**Project:** AETHERFALL: REALMS COLLIDE / The Unbound Reach
**Goal:** Make the three actual world-space Hero Hub hologram panels selectable by a single touchscreen tap without interrupting existing movement/look, controller, mouse, or Auto Tour behavior.
**Executor:** Existing connected GitHub CI and the authorized Samsung ARM64 Termux native-Godot test runner.
**Base:** PR #51 `fix/unbound-hub-vista-holograms-controller-20261129` at `c74b8e3d40ecccc6f744df8483989962b0d9ca11`.
**Status:** Review-only draft; this does not approve new character artwork, merging, installation or release.

## FIND and test-first evidence

The existing `_unhandled_input` treated Android screen touches only as movement/look, while the world-space hologram mouse click and keyboard/controller interaction worked.
On the actual Samsung SM-F976B ARM64 processor using `Godot 4.7.stable.termux`, the new `hub_touch_cards_test.gd` initially failed exactly three single-finger real-raycast selection assertions (Practice Mode, Custom Drills, Quick Portals). The existing mouse click, swipe/non-tap, and focus safety assertions already passed. **This is a headless native-Godot test with software-injected touch events, not real-finger Android GUI proof.**

## PLAN / BUILD

- Reuse the existing Godot `Camera3D.project_ray_origin` and `project_ray_normal` for physics-ray selection; hit existing real panel colliders instead of inventing a decorative 2D launch button.
- A candidate touch is eligible only on the Hub, when Auto Tour and the controller menu are not active. Launch on release only within a 15px movement threshold.
- A swipe/drag beyond the threshold or a second finger cancels that tap; normal analog movement/look remains functional.
- Clear the pending candidate on focus loss and control reset; preserve existing mouse input behavior.
- Extend the repository's **existing** Hub Vista native workflow and its real rendered capture rather than adding a second Godot downloader/workflow.

## Acceptance and proof

- Exact source hash, all native test exit codes, CI Godot version, actual real rendered screenshot and video, and security checks must be recorded before claiming a pass.
- Verify the three cards, swipe cancellation, two-finger cancellation, focus-loss cancellation and pre-existing mouse click.
- Run existing Hub Vista, unified startup, Xbox, complete range, and Auto Tour suites to catch regressions.
- The graphical proof script includes a **synthetic screen-touch tap** in the genuine Godot 4.7.2 viewport; the capture is engine-rendered and is not a screen recording from the user's phone.

## HARD HOLD

The new behavior has not been tested with a physical fingertip in the installed Android APK; phone GUI launch, device GPU FPS, energy/thermal, tablet and real Xbox pad are separate acceptance gates.
Do not auto-install, alter Android permissions, deploy, merge to main or change any owner-approved hero artwork. Keep draft for independent owner and device acceptance.
