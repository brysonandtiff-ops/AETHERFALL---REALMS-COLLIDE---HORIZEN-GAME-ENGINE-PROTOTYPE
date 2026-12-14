# The Unbound Reach 0.5.21

Open `game/project.godot` in Godot 4.7.2, allow the import to finish and press **F5**. Choose **Heroes → Play trial**. From the Reach hub, **F2** opens the same roster. **V** or a right-stick click switches between the full model and first-person arms where available.

## Three trials to try

- **K.R.A.I.T.O.R** — Start in first person with the sentry in the sights. The small distance under the reticle tells you how much closer you need to get for Rift Knuckles. Try the two charges of Vault Drive, then use Knuckles. Look for a pair of crossing arcs, impact sparks and movement on the sentry’s armor. The sentry’s collision body stays put during this reaction.
- **Symbion** — Cast Lash on an injured ally. Watch for rising mint sparks. Try Link and Bio-Forge, then Spore near both allies. The bright arc on the floor counts down the field’s lifetime, and the inner pulse follows the next tick. Damage and healing still use the original kit rules.
- **Syphra** — Hijack the sentry’s shield, pull it closer with Tether and use Glide to close the gap. Deploy Eclipse Dominion on the deck. Its edge shows time left. Attack with Twin Khopesh inside the dome. A successful attack there can refresh Glide once per target.

The primary distance cue applies to direct shots with a defined range and selected close-range kits. It measures the gap to the enemy center along the sight line. It does not predict reflections, alternate targets, deployables or area effects.

## Presentation

The trial camera sits closer to the actor. Walking animations scale to actual movement. The gallery, menu, world model and arms use instance-local materials. The extra fine normal detail is reserved for untextured metallic surfaces. Source meshes, authored maps, character designs and clip data are unchanged. The practice models still vary in detail.

On wide screens a victory or defeat frames the live actor in the Reach, beside the review. The camera settles over 2.35 seconds. Retry and hero selection are available immediately. Compact windows use the centered review. A first-person retry restores the arms and reticle. No time is added to the run during the review.

**Reduced motion** skips the camera travel, cast bursts, ripples and sentry recoil. Field timers remain available. **Performance** skips the depth blur, close-up metal relief and some impact sparks. Quality enables the same 2× antialiasing for the arm viewport as for the world. Waterfall streaks vary in speed down the cliff and between islands.

## Verification

Run these checks from a disposable project copy after importing assets. The Godot tests use the in-memory journal.

```sh
cd game
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 -s tests/reach_cinema_test.gd
godot --headless --fixed-fps 60 -s tests/reach_hero_playtest_test.gd
godot --headless --fixed-fps 60 -s tests/nyxara_trial_test.gd
godot --headless --fixed-fps 60 -s tests/reach_mastery_test.gd
```

The cinema test covers each roster slot on defeat, all six cast styles, real contact versus a miss, timer and camera pause, first-person restoration, reduced motion and hub cleanup. Inspect the presentation with the graphical renderer as well. Check the wide and compact layouts, including a resize after the run. The headless renderer skips imported surface overrides and the depth pass.

For rollback, revert the 0.5.21 commit. Existing profiles and mastery records require no conversion. The three design sheets under `docs/art/proposals/art_021` remain proposals for review.
