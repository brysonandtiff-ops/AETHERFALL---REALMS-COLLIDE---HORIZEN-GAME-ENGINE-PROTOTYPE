# Level 01 — The Unbound Reach

Project: AETHERFALL: REALMS COLLIDE. Goal: test the game in the owner's practice range before building any competitive map. Work is under the existing HORIZON/Godot repository and its checks; no external agent or hero asset is asserted. Status: first training blockout, not final environment art. Owner's design source: the conversation's dark technical plate titled THE UNBOUND REACH / PRACTICE RANGE. Original file SHA-256: `a4d29cb7d569a93604127257cef3b3d1dc98f02d9c3e9518b95818d7b8a50109`. The Split Gate board is not a second level in this work order.

## Unified Playtest — launch and use

Open `game/project.godot` with native Godot 4.7.2 and run F5. The standalone pre-alpha title screen offers **ENTER HERO HUB**, which opens **The Unbound Reach**, one continuous range with three foreground stations (target-and-dash, Warden escort, portal hops). `F6` on `game/scenes/levels/realms/unbound_reach/unbound_reach.tscn` loads the level directly.

Keyboard: WASD move, mouse look, click to fire, Shift run, Space jump, Q dash, E interact or hold to shield/revive, K hub, T reset drill, F1 hints, F10 returns to title, Escape releases the mouse. Xbox-style logical pad: LS move, RS look, LT precision aim, RT fire, A jump, B dash, X interact/hold, Y hub, View returns to title, Menu opens remappable controls; Save and Cancel use A/Menu and B. Default button actions, thresholds, deadzones, sensitivity and persistable layouts live in `range_pad.gd`. Actual USB/Bluetooth Xbox hardware and Xbox console publishing remain **NOT VERIFIED**.

Phone/tablet: left-side virtual stick or left finger controls movement; a separate right finger controls look; FIRE, AIM, JUMP, DASH and USE are touch buttons. RETURN goes to the hub and TITLE goes to the startup screen. Layouts are exercised at 844×390, 390×844 and 1024×768 with scripted screen events, not a complete physical-device visual or multitouch certification. Gameplay, support and movement use the same physics scene for keyboard, logical gamepad and touch. This is a playable **blockout**, not a finished competitive map, hero model or approved final HUD.

Quick Portals starts at Arena. Use the interact prompt near each arrival point to cycle through Arena, Rescue and Hub. The prompt displays the next stop and the active control. K, the controller Hub binding or touch RETURN exits the drill.

## Evidence and acceptance

`GODOT=/path/to/Godot bash tools/unbound_reach_evidence.sh /tmp/unique-folder` runs the native gamepad, startup/scene-route and original range tests from the committed source ZIP included in the evidence. It then films that same project in a GL Compatibility viewport through the range and title → hub → target → escort → portal → settings → title sequence. The runner uses temporary Godot user data. Each artifact records the tested commit and video metadata. Controller and touch inputs are scripted. Run physical Android multitouch and USB/Bluetooth controller sessions, battery/FPS, accessibility and source-to-approved-art comparison separately. Keep integration draft until reviewed and approved.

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
