# Reach 0.5.14 first-person playtest

**Design status** `PROPOSAL_PENDING_OWNER_REVIEW`

First-person presentation uses a steady aiming camera and a separate model camera. The model camera adjusts its distance on narrow displays to keep hands and equipment clear of the reticle. Small changes in the model’s pose convey turns, movement and cast feedback. The active weapon stays below the center of the screen.

| State | Visual feedback |
| --- | --- |
| Ready | Four short white marks surround the aiming point. |
| Sentry or echo in the sightline | Gold marks and an outer ring indicate that the center ray reaches a live target. |
| Confirmed impact | Four diagonal marks appear when a cast reduces enemy health or shield. |
| Primary action on cooldown | The reticle’s center dims while the HUD shows the remaining time. |
| Portrait | A separate camera fits the models at their original proportions and leaves room for controls. |

Press **V**, click the **right stick**, or tap **First person** to switch views in a Hero Trial. Click the arena to capture the pointer and click again to use the primary action. **Esc** releases the pointer. Press **RT** once per primary action in first person. **X** still works. Trials read saved Reach stick dead zones, speed, aim curve, inversion, stick swap and trigger threshold when the hero loads. Right-side touch aims and left-side touch moves. Release either finger and the other stays active.

**Display → Reduced motion** removes extra sway and kick, menu rotation and the result fade. Ability animations and aim feedback stay active.

## Try it in the Reach

1. From the Hero Hub, press **F2**, choose K.R.A.I.T.O.R. and enter first person. Disable sentry fire to practice uninterrupted.
2. Aim at the sentry from spawn. Gold confirms line of sight. Walk closer for Rift Knuckles. A missed punch leaves the ability ready. A hit briefly shows diagonal marks.
3. Open Heroes and select Syphra. Twin Khopesh can confirm a hit against the shield before the sentry loses health. On a narrow phone, the six actions occupy two rows. The model camera lifts the hands clear of the controls.
4. Retry or switch views while moving. The previous drag should stop. Switching views keeps active abilities and cooldowns.

## Repeatable checks

From the game directory, run each of the scripts below with `godot --headless --fixed-fps 60 -s tests/<name>.gd` after importing the project.

- `kraitor_trial_test` checks input, camera, cooldown and hit feedback.
- `tank_reach_views_test` and `damage_reach_views_test` exercise all 105 slots across the 23 trial loadouts.

For scripted desktop footage, set `AF_REACH_HERO_CAPTURE_DIR` to an existing absolute directory and run `godot --resolution 960x540 --fixed-fps 24 -s tests/first_person_capture.gd` on a graphical display. The script checks portrait layout and records 192 landscape frames with K.R.A.I.T.O.R. and Syphra. Physical phone and controller testing remains separate.
