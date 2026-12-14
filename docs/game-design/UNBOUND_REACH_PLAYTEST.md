# Level 01 — The Unbound Reach

Project: AETHERFALL: REALMS COLLIDE. Goal: test the game in the owner's practice range before building any competitive map. Work is under the existing HORIZON/Godot repository and its checks; no external agent or hero asset is asserted. Status: first training blockout, not final environment art. Owner's design source: the conversation's dark technical plate titled THE UNBOUND REACH / PRACTICE RANGE. Original file SHA-256: `a4d29cb7d569a93604127257cef3b3d1dc98f02d9c3e9518b95818d7b8a50109`. The Split Gate board is not a second level in this work order.

## Playtest 0.5.15

**Environment design status** `PROPOSAL_PENDING_OWNER_REVIEW` for AF-RANGE-002. The [design board](../../art/concepts/worlds/AF-RANGE-002/proposals/Reach_0_5_15.png) and [brief](../art/proposals/REACH_0_5_15.json) describe the proposal. The Home background is a HUD-free Godot render from (13, 20, 41) looking toward (−6, 5, −28) with the normal 78° lens at 1920 × 1080.

Start in the obsidian Hub and use the dark glass plaques to enter the same four drills. Follow the brass bridge edges from the marble academy to the ivy arch in the west or the green recovery pools in the east. The sanctuary halo marks north. Lookout A has rose twin spires, B has a blue crystal crown, C has an amber bell and D has a jade fan. The sanctuary and its outer towers are scenery. The original eight travel stops and deck heights remain in place.

**Display** → **Reduce motion** freezes the new cloth, suspended crystals and waterfalls and omits the drifting motes. The settings apply when the Reach loads. Moving targets and drill timers continue to work.

For a geometry regression check, run `godot --headless --fixed-fps 60 -s tests/reach_environment_test.gd` from the imported game directory. The test compares 170 static shapes with the 0.5.14 layout at `e5ecdcd` and casts a ray from the arrival point to each plaque. The normal range tests cover the moving drones.

For a continuous camera tour, set `AF_REACH_TOUR_DIR` to an empty directory and run `godot --audio-driver Dummy --resolution 960x540 --fixed-fps 24 -s tests/reach_tour_capture.gd` with a graphical display. Play the 896 PNG frames at 24 fps. This is a scenery review flight with the player simulation paused. Use the normal practice drills to check movement and combat.

## Playtest 0.5.14

**UI design status** `PROPOSAL_PENDING_OWNER_REVIEW`

Use **Display** from Home to set UI size, increase contrast or reduce motion. Apply returns to Home and saves the choices in `user://reach_display.cfg`. The layout adapts to the available space and limits scaling to keep controls reachable. On narrow screens, choose a portrait to open the profile and use **All heroes** to return to the list. Hero names and roles stay the same. The gallery uses portraits from 26 existing preview models and role emblems for the other six profiles. Vellaris has a second playable loadout on her Damage profile.

The action icons show the binding or touch state. The ring and time count down together. Gold marks the five actions already identified as ultimates in this playtest.

| Hero | Ultimate shown | Separate information |
| --- | --- | --- |
| K.R.A.I.T.O.R. | Rescue | Vault charges and remaining second dash window |
| Dreadhull | Forge | Armor, wall integrity, salvage and Sunken Claim |
| Syphra | Dominion | Sentry shield, cloak and beacon phase |
| Temporis | Reset | Current protection and practice ally health |
| Symbion | Fusion | Current protection and practice ally health |

Ready means the cooldown has expired. Aim, distance and ally requirements still apply. The other kits show their regular actions. Health, timed protection, armor and ultimate cooldowns use their own gameplay values.

Hero trials and Warden Escort end with a result screen. Use **Retry** to restart. In the Reach, **Change Hero** opens the roster after a hero trial and **Hub** returns to the stations. A solo trial offers **Title**. Aim & Dash and Portal Hops remain open practice. Tap **Hints** in the Hub to see the touch controls.

Run `godot --headless --fixed-fps 60 -s tests/reach_ui_test.gd` from the imported game directory to check the HUD across the roster and both outcomes. For desktop layout checks, run the same script without `--headless` and optionally set `AF_REACH_HERO_CAPTURE_DIR` to an existing absolute output folder. The script changes window sizes, simulates input and forces end conditions for repeatable screenshots. These checks do not verify physical devices.

[First-person controls and playtest](FIRST_PERSON_PLAYTEST.md) covers the new camera framing, aim feedback and controller settings.

Open `game/project.godot` with native Godot 4.7.2 and press F5. **Home → Enter Hero Hub** starts at the hub. **Heroes** opens the roster, and **Play trial** or **Open ability drill** takes the selected hero straight to the Reach's central deck. **Practice Lab** launches any of the four stations directly and includes the standalone ThornDell, Lockjaw and Kumbralo trials. [Ability and control guide](ROSTER_PRACTICE.md)

Inside the hub, open **Hero Trials** from the fourth station on the right, the HUD button, or **F2**. **Heroes** opens the picker during a trial, **Retry** refreshes the encounter and **Hub** returns to the stations. The Reach stays loaded for the entire session.

Syphra’s V4 model is available in the Damage roster and on the Reach deck. Her profile links to her partner K.R.A.I.T.O.R., and her trial adds an inverted ceiling perch, a health node and a shielded sentry. [Syphra trial and controls](SYPHRA_TRIAL.md)

K.R.A.I.T.O.R. uses the winged model proposal in the command menu, Tank roster and Reach trial. The V5 trial adds a first-person camera and animated gauntlets. [K.R.A.I.T.O.R. trial](KRAITOR_TRIAL.md)

All ten roster tanks now have skinned world models, animated first-person models and camera switching. Vellaris also has a Bloodshield Tank trial on her existing profile. [Tank playtest and controls](TANK_REACH_PLAYTEST.md)

All twelve Damage heroes now have a dual-view Reach trial with their own abilities. The arena and hub use moonlit slate, warm brass, a violet cloud horizon and plated practice sentries. [Damage roster and twilight Reach](DAMAGE_REACH_PLAYTEST.md)

Nyxara V4 repairs the armored model, raises her shield brace and adds a Void Grasp trail that shows where an exposed enemy lands. All five actions are playable in the trial. [Nyxara trial](NYXARA_TRIAL.md)

The other stations offer target-and-dash, Warden escort and portal hops. `F6` on `game/scenes/levels/realms/unbound_reach/unbound_reach.tscn` loads the level directly. The menu backdrop uses a Godot capture of the Reach with title lighting.

Keyboard: WASD move, mouse look, click to fire, Shift run, Space jump, Q dash, E interact or hold to shield/revive, K hub, T reset drill, F1 hints, F10 returns to title, Escape releases the mouse. Xbox-style logical pad: LS move, RS look, LT precision aim, RT fire, A jump, B dash, X interact/hold, Y hub, View returns to title, Menu opens remappable controls; Save and Cancel use A/Menu and B. Default button actions, thresholds, deadzones, sensitivity and persistable layouts live in `range_pad.gd`. Actual USB/Bluetooth Xbox hardware and Xbox console publishing remain **NOT VERIFIED**.

Phone/tablet: left-side virtual stick or left finger controls movement; a separate right finger controls look; FIRE, AIM, JUMP, DASH and USE are touch buttons. RETURN goes to the hub and TITLE goes to the startup screen. Layouts are exercised at 844×390, 390×844 and 1024×768 with scripted screen events, not a complete physical-device visual or multitouch certification. Gameplay, support and movement use the same physics scene for keyboard, logical gamepad and touch. This is a playable **blockout**, not a finished competitive map, hero model or approved final HUD.

Quick Portals starts at Arena. Use the interact prompt near each arrival point to cycle through Arena, Rescue and Hub. The prompt displays the next stop and the active control. K, the controller Hub binding or touch RETURN exits the drill.

## Evidence and acceptance

`GODOT=/path/to/Godot bash tools/unbound_reach_evidence.sh /tmp/unique-folder` runs the native menu, gamepad, startup, range and roster tests from the committed source ZIP. The menu test checks the direct drill links and captures the desktop and compact layouts. The roster integration test launches all 32 heroes in the shared arena, casts all 121 catalog-defined actions and exercises switching, pausing, retrying, sentry fire and returning to the hub. Dedicated suites exercise the authored encounters, including Nyxara’s shot interception, ally ward and cover-limited pull. The runner captures the same build in a GL Compatibility viewport and records the tested commit. Controller and touch inputs are scripted. Physical Android and USB/Bluetooth controller sessions are pending.

## Blockout contract
| Zone | Board dimensions | What must read in play |
|---|---|---|
| Hub | 25 m wide, +28 m | Curved observation glass, spire beyond the central arena, consoles and quick port. Arrival is offset from the deck centre so the floor does not obscure the valley. |
| Arena | 30 m diameter, 0 m | Sandstone ring, four cardinal approaches, radial pillar cover and red drills. |
| Sniper A–D | +8 to +14 m | Violet perches at four corners; climb the ramps, check 45–80 m attack lines. |
| Rescue | 24 m across, +6 m | Emerald pads, four allies, partial cover. |
| Drone tracks | Two 60 m ovals, +10 to +22 m | Six targets on each rail, cyan flight rings. Prototype interprets 60 m as the major span shown in the drawing, not the lap distance. |
| Arch | 12 m span, 0 to +4 m zone | Sheltered western route with return portal. |

Coordinates between labelled features, scenery beyond the valley and the test body are implementation choices for the blockout. Waterfall strips, crystals, architecture, drones and pods are blockout geometry. The arena hosts offline trials using the roster's current models and practice avatars.

## Gate before the first match map
Run the repository validator and adversarial suite; then `GODOT=/path/to/Godot bash tools/unbound_reach_evidence.sh /tmp/new-unbound-evidence` on a Linux graphical test host with Xvfb, Mesa and FFmpeg. Output records both the tested checkout and PR head. Compare the native hub, arena, sniper and rescue captures against the original. Review actual ramp traversal, sightlines, mantle and melee mechanics, kit integration, performance, accessibility, controller/touch and real-device controls separately; an automated zone warp is not proof a player walked the route. No competitive level work or art acceptance until the owner approves these gates. Rollback is not merging the draft or reverting its integration through normal repository review.
