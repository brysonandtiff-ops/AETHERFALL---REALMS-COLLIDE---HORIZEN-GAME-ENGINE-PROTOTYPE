# AF-MOBILE-LIFECYCLE-001 — Mobile touch and AUTO interruption recovery

**Project:** AETHERFALL: REALMS COLLIDE
**Goal:** Stop input from being held accidentally after Android/iOS focus loss, notification interruptions, canceled touch gestures, or moving away from the game scene.
**Authorised executor:** Existing GitHub-connected ChatGPT development tools and the approved Godot workflow; no new agent.
**Parent:** Draft PR #50, source `f180fb1b6e2302815dc6b9b95f394b92016da720`. PR #50 depends on PR #42 and earlier Practice Range branch.
**Status:** SOURCE_PROPOSED; Godot, Android CI and independent review results must be checked separately before promotion.
**Completion gate:** Existing structure and gameplay tests, exact-version Godot smoke, new injected touch cancellation/focus-loss smoke, Android package export and checksum evidence; no physical app acceptance claim.

## Technical changes only

- Preserve the approved art and all existing HUD layout, labels, colours and navigation. No new visual-design decision, character design or infographic is made by this technical-only recovery change.
- In the existing temporary touch HUD, acknowledge `InputEventScreenTouch.canceled` without treating it as a new press. Clear either the movement finger/axis or look-finger tracking when that pointer is canceled.
- On `NOTIFICATION_APPLICATION_FOCUS_OUT`, `NOTIFICATION_WM_WINDOW_FOCUS_OUT`, and `NOTIFICATION_APPLICATION_PAUSED`, synchronously clear tracked finger indices, movement input and held fire/jump/dash/aim controls; turn the opt-in AUTO demo OFF. A focus-resume event must never silently turn it back on.
- Use the same release routine for BACK/scene exit so cleanup has one implementation.
- Inject real Godot touchscreen events and explicitly send focus/pause notifications inside a headless test; distinguish these **simulated notifications** from true Android backgrounding or physical finger input.

## Acceptance boundaries

- **CI can prove:** GDScript parsing, source integrity, game-scene initialization, true Godot event routing for synthetic touches, input state cleanup and regression safety.
- **Physical phone can additionally prove:** running the exact source under Termux Godot if available; this is still NOT installed APK or physical multitouch validation.
- **Cannot yet prove without a valid Android installation:** actual app switching/background lifecycle, screen call/notification interruption, real touch digitiser, real FPS, app crash-free operation, on-device video capture, tablet behaviour.
- The prior Samsung SM-F976B Android 17 device remains a test target. The PR #50 APK hash is preserved separately in Downloads. Never silently install, uninstall, override Android security settings or overwrite package files.
- All release decisions remain under original S.I.R.E. review and mobile/tablet acceptance gates.

**Rollback:** close this dependent draft PR without merge, leaving parent and the user's Android files unchanged. Require a fresh source SHA/test rerun if merged into other branches.
