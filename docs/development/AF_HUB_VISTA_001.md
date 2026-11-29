# AETHERFALL // The Unbound Reach — Hub Vista Integration

**Work order:** AF-HUB-VISTA-001
**Status:** PROPOSAL_PENDING_OWNER_REVIEW
**Base:** PR #48 Auto Tour branch; already contains Controller PR #45 and associated Android PR #47.
**No further merge of earlier Controller PR #33:** it was already integrated; preserve history and existing functionality.

## Find / plan

Existing Hub cards used cyan opaque slabs and bright floating labels. The spawn pitch gave limited downward island sightline, and target/ally representations used generic blocks. The requested update requires a real Hub view with no horizontal blocking wall, separate readable holograms and accessible controller/mobile HUD. This proposal does not authorize replacing approved canonical hero art or altering map collisions.

## Build

- Spaced 3 physical pedestals at x=-2.4, 0, +2.4, with inward 13.5° panels, dark navy alpha 0.80, geometric icon, separate title and subtitle, cyan borders and scanlines. Three physical raycast hit targets use layer 2, not player-collision layer 1. Hovering changes border intensity and shows keyboard/controller interaction glyphs.
- Hub spawn at the existing elevation with pitch -0.35 for looking toward central arena/spire. Open canopy/side ribs, dark cyan floor rings, low glass parapet and playability preserved.
- Original dark status/notice HUD backings reused; runtime updates show drill/shots/hits/dash. New horizontal real Godot progress bar reflects hold-to-revive.
- Training targets have dark thin limbs and bright red/orange hitzones; slim downed ally silhouette and tall cyan locator; tapered dark viewmodel and short recoil/hit notification. Their original physics and gameplay stay intact.
- F2 toggles optional touch overlay (keyboard); existing full Xbox Controller Settings, 21 rows, remapping, Auto Tour 15-stop tour, touch, gameplay, bootstrap and startup kept.

## Test / proof

Before changes, new native Hub Vista regression test failed on card layout, pitch, UI progress and silhouette. After changes on the paired Termux Godot 4.7 native runner, the new test passed including three world-space actual card raycasts. Four inherited native regression suites passed: Xbox mapping, complete range, startup/drills, and Auto Tour.

Pinned Godot 4.7.2 Linux CI provides independent native checks, real graphical viewport screenshots and a scripted single-take Godot video. A fixed-rate video capture does not certify 60+ FPS on physical Android/tablet hardware. Review visually before owner promotion.

## Hard stop / limits

No main-branch merge, release, real on-device GPU/FPS proof, gamepad hardware signoff, final world art approval or finished hero meshes. Preserve exact Vellaris, ThornDell, Dreadhull and MIDNIGHT canonical artwork.

## Raised Hub overlook — repair after real rendered screenshot

The initial Godot 1280×720 screenshot proved the deck obstructed the island vista despite passing static card checks. The second test-first iteration adds a **real walkable overlook**: upper terrace at approximately Y=35, access ramp from the original Y=28 Hub island, supporting architecture for the hologram stations, and a corrected spawn at (0,35.1,62). The lower Hub remains at its original elevation and its terrain geometry is not deleted; the gameplay warp destination now refers to the actual upper viewing platform. The existing physics floor-height tests were updated to assert the new explicit Hub height. The two previous test-driven visual/layout and full Xbox/range/startup/Auto Tour suites passed on real Android ARM64 CPU with native Godot Termux. Exact-source graphical comparison is independently required before final acceptance; no actual physical-phone FPS claim.
