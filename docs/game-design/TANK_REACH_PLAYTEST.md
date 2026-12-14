# Reach 0.5.11 tank playtest

Open **Heroes → Tank**, select a hero and choose **Play trial**. Start in third person, then press **V**, click the **right stick**, or tap **First person** to change views. The same kit and cooldowns carry across cameras. On desktop, click the arena to capture the mouse and press **Esc** to release it. Aim with the right stick or drag on the right side on touch. **Retry** returns both models to idle and keeps the selected view.

The Reach now uses a skinned world model and a separately skinned first-person model for each of the ten tanks. K.R.A.I.T.O.R. keeps the winged rig and animated gauntlets that established the camera and animation baseline. Nyxara keeps the V4 eclipse rig and has a separate first-person model fitted from that armor. The remaining first-person models use textured sections of their own archived sculpts or trial meshes. The saved Blender files contain the editable rigs.

| Tank | World source for the Reach rig | Actions to try |
| --- | --- | --- |
| K.R.A.I.T.O.R. | Winged V4 armor and V5 gauntlets | Rift Knuckles, Vault Drive, Guardian Intercept, Breakthrough and Not One Left Behind |
| ThornDell | Archived Rootwarden blockout | Attack, Root Bulwark, Venom Field and Guard Aura |
| Nyxara | Nyxara V4 with separate shield joint | Eclipse Crescent, Umbra Screen, Moonward, Total Eclipse and Void Grasp |
| Dreadhull | Optimized Ossuary Dredge phone export | Dredge Snare, Salvage Recall, Reforge Bulwark, Wreckline Drag and Graveyard Forge |
| Murkfin | Optimized Meshy shark sculpt | Fin Slash, Depth Veil, Drag Below, Terror Lunge and Blackwater Maw |
| Tidebreaker | Optimized Meshy reef sculpt | Claw Sweep, Breaker Shell, Riptide Pull, Harbor Crash and Maelstrom Bastion |
| MAWBROOD | Optimized Meshy plant-spider sculpt | Thorn Lash, Snap Bloom, Vine Snare and Thicket Surge |
| Kumbralo | Existing mushroom-backed toad prototype | Body Bash, Belly Barrier, Gulp Transport and Release |
| Jesterlock | Optimized Meshy jester sculpt | Baton Bash, Mirror Dummy, Prank Pull, Riot Waltz and Grand Masquerade |
| Zul’Kari | Optimized Meshy chitin sculpt | Carapace Lock, Burrow Surge, Rift Claw, Abyssal Ring and Regenerate |

Vellaris has a **Bloodshield Tank trial** button on her **Heroes → Damage → Vellaris** profile. It opens a separate Tank loadout based on her Bloodshield concept while her existing Damage trial remains accessible. Test Crimson Lance, Blood Barrier, Crimson Riposte, Sanguine Pact and Hemorrhage Veil. Royal Ichor restores a little health when her shield absorbs a hit.

The scripted Linux test enters through the Reach picker, exercises 52 action slots across both rigs, toggles views, checks movement and confirms that Retry and the picker reset or pause both rigs. The recording uses the running Godot viewport. Blender four-angle renders and asset audit data accompany the capture. [Tank integration test](../../game/tests/tank_reach_views_test.gd)

These are playtest assets. The new creature and armor rigs use broad joints for stance and gestures. Hand-authored deformation passes, owner visual review and physical-device testing are pending. The exact approved ThornDell, Dreadhull and Vellaris concept masters are still pending archive. The Reach builds use their existing trial or candidate geometry. [Visual canon record](../characters/VISUAL_CANON_LOCK.md)
