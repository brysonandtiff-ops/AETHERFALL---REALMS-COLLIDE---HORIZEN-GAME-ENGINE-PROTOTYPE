# Level 01 — The Unbound Reach

Project: AETHERFALL: REALMS COLLIDE. Goal: test the game in the owner's practice range before building any competitive map. Work is under the existing HORIZON/Godot repository and its checks; no external agent or hero asset is asserted. Status: first training blockout, not final environment art. Owner's design source: the conversation's dark technical plate titled THE UNBOUND REACH / PRACTICE RANGE. Original file SHA-256: `a4d29cb7d569a93604127257cef3b3d1dc98f02d9c3e9518b95818d7b8a50109`. The Split Gate board is not a second level in this work order.

## Try it — unified Hero Hub / three modes
Open `game/project.godot` in the pinned Godot 4.7.2 stable editor and press F5. The observation deck is the **single** starting scene. The three cyan 3D pedestals open **Practice Mode** (target shooting and Q dash), **Custom Drills** (Warden crystal courier, 7 m proximity shield) and **Quick Portals** (Arena → Rescue → Hub). Walk near a pedestal and press E, or unlock the mouse with Escape to click a card. K returns to Hub without a scene reload; F1 toggles keyboard help; WASD moves, Shift runs, Space jumps, left click fires. At the four rescue pods, **hold E** to revive or heal rather than tapping. T resets the target and rescue counters. The Custom Drill courier advances only when an escort is within 7 m; hold E to guard against sentry shots. At RESCUE / 01, **reach the Rescue gate and keep holding E while close to the courier** until the gate bar reaches 100%; an unshielded courier can be lost and the drill restarted from the Hub. Existing R hub recovery remains on desktop.

Mobile/tablet interface includes independent move/look fingers and FIRE, DASH, USE and RETURN controls, but native Godot synthetic touch tests are **not physical Android certification**. Visual references remain targets, not approved final art.

## Verification distinction
Godot native acceptance checks cover drill start, escort shielding, successful hold-to-finish, courier defeat, clean replay, three-way E portal hopping, arena traversal, ally interactions and scripted touch. Graphical capture runs on X11/Mesa llvmpipe and must not be described as Android proof or 60 FPS gaming-hardware performance. Baseline 1280×720 software measurements from `014c9c0`: Hub 11.2 FPS, Arena 13.6, Rescue 12.5; FPS varies by device. A later commit must be independently checked before claiming its results. All visual changes still require genuine runtime comparisons to the owner design target.

## Blockout contract
| Zone | Board dimensions | What must read in play |
|---|---|---|
| Hub | 25 m wide, +28 m | Curved observation glass, spire beyond the central arena, consoles and quick port. Arrival is offset from the deck centre so the floor does not obscure the valley. |
| Arena | 30 m diameter, 0 m | Sandstone ring, four cardinal approaches, radial pillar cover and red drills. |
| Sniper A–D | +8 to +14 m | Violet perches at four corners; climb the ramps, check 45–80 m attack lines. |
| Rescue | 24 m across, +6 m | Emerald pads, four allies, partial cover. |
| Drone tracks | Two 60 m ovals, +10 to +22 m | Six targets on each rail, cyan flight rings. Prototype interprets 60 m as the major span shown in the drawing, not the lap distance. |
| Arch | 12 m span, 0 to +4 m zone | Sheltered western route with return portal. |

Coordinates between labelled features, scenery beyond the valley and the test body are implementation choices, not additional approved canon. Waterfall strips, crystals, architecture, drones and pods are blockout geometry. Native pixels, not this reference, are the evidence. No match rules, capture points, competitive spawn logic, or playable hero models have been added.

## Gate before the first match map
Run the repository validator and adversarial suite; then `GODOT=/path/to/Godot bash tools/unbound_reach_evidence.sh /tmp/new-unbound-evidence` on a Linux graphical test host with Xvfb, Mesa and FFmpeg. Output records both the tested checkout and PR head. Compare the native hub, arena, sniper and rescue captures against the original. Review actual ramp traversal, sightlines, mantle and melee mechanics, kit integration, performance, accessibility, controller/touch and real-device controls separately; an automated zone warp is not proof a player walked the route. No competitive level work or art acceptance until the owner approves these gates. Rollback is not merging the draft or reverting its integration through normal repository review.
