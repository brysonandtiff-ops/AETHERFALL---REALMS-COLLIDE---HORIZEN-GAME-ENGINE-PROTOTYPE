# Aetherfall hero roster

Open **Heroes** from Home to browse the ten V3 tanks, the Damage and Support entries under development, and three archived designs. Every entry opens a trial on the Reach's shared deck. The roster labels provisional kits and shows 26 rotating 3D models. [Full roster practice guide](ROSTER_PRACTICE.md)

All ten tanks can switch between their animated world model and a separate first-person model in the Reach. Vellaris’s profile also has a Bloodshield Tank trial using her provisional alternate kit. [Tank playtest and controls](TANK_REACH_PLAYTEST.md)

Syphra is a Damage Infiltrator and K.R.A.I.T.O.R.’s partner. Their profiles link to one another. Her dedicated encounter uses her rigged V4 model proposal and tests sonar, stealth, her inverted ceiling perch, beacon movement, tethering and a blackout dome. [Syphra trial and controls](SYPHRA_TRIAL.md)

K.R.A.I.T.O.R.’s V5 trial lets players switch between the winged armor and a first-person view with animated gauntlets. [K.R.A.I.T.O.R. trial and controls](KRAITOR_TRIAL.md)

Nyxara V4 brings her repaired silver-haired armor, eclipse shield and five-action Tank kit to the shared arena. Void Grasp now marks where the target lands. [Nyxara trial and controls](NYXARA_TRIAL.md)

All twelve Damage entries have rigged world and first-person models. The six new original proposals share the same Reach controls and keep their individual kits. [Damage playtest and controls](DAMAGE_REACH_PLAYTEST.md)

Other drills use the recovered Meshy models, the exact Temporis and Symbion blockouts from their support handoff, or a labelled practice avatar. Cupcake and Bonewheel Rider's source triangle counts match their recorded viewer screenshots. Their exact master images are pending archive and comparison. [Phone import checksums and model status](MESHY_PHONE_IMPORTS.json)

## Dreadhull ability drill

Open **Tank → Dreadhull → Play trial**. Dreadhull uses the selected Ossuary Dredge kit against a single moveable sentry. In the Reach, the sculpt uses a skinned world rig and a separate first-person model. Balance values are provisional.

| Ability | Keyboard | Xbox | Practice behaviour |
|---|---|---|---|
| Dredge Snare | R | X | Pull and damage a visible sentry, or pull wreckage closer. |
| Salvage Recall | Q | LB | Gather visible nearby wreckage. Each piece grants salvage, armor and healing. |
| Reforge Bulwark | E | RB | Spend one salvage on solid cover that absorbs shots. Stay near it for protection. |
| Wreckline Drag | F | B | Pull a visible sentry, delay its next shot and pull nearby wreckage. |
| Graveyard Forge | G | D-pad up | Raise a temporary defended zone with wreckage cover and periodic reclaim. |
| Sunken Claim | Passive | Passive | Store absorbed damage as charge. Full charge empowers the next defense. |

Use WASD or the left stick to move. On touch, drag on the left side to move and tap the ability buttons. Retry restores the sentry and all wreckage. The arena tests Dreadhull's defenses against a practice sentry. Team effects require a team match.

## Source delivery

The phone's **Meshy art** folder supplied 14 optimized Meshy imports. The original files stay on the phone. The phone audit in the official tank branch identifies these additional and matched source suffixes. The winged K.R.A.I.T.O.R sculpt still needs a matching file, and the textured Kumbralo Blender source needs conversion.

| Character | Candidate export suffix |
|---|---|
| K.R.A.I.T.O.R | `49c0e1` for the armor candidate. Winged source pending identification. |
| ThornDell | `19a785` high-poly. The archived trial GLB is already in the project. |
| Nyxara | `8d983b` |
| Dreadhull | `1515ec`, used in the playable trial |
| Murkfin | `b746f4` |
| Tidebreaker | `a56667` |
| MAWBROOD | `16f9df` |
| Kumbralo | `c18e7d` Blender or STL candidate. A textured Blender export is preferable for the original appearance. |
| Jesterlock | `42ac70` |
| Zul’Kari | `9c32e6` |

Meshy export filenames, checksums and the imported triangle counts are recorded in the phone import manifest. Keep each original with its textures. [Phone import manifest](MESHY_PHONE_IMPORTS.json)

## Roster reference provenance

The runtime reference images preserve the original WebP bytes from the dossiers at commit `09760ca` of the official tank roster branch. The roster displays these files as Meshy references.

| Runtime reference | Original | SHA-256 |
|---|---|---|
| `CHR_KRAIT.webp` | 42158.jpg | `733a3ebd364907662dd4d6b70ca6f721d3929cf447622828ce5a34dcbc84726e` |
| `CHR_Nyxara.webp` | 41863.jpg | `835dee7f68ee16f268cdc8ecbdaab2e494319475ca1726f9abdefb5ebda06535` |
| `CHR_Dreadhull.webp` | 41516.jpg | `7fcd7159eac969355875358ea68c576038f2c8d9697c284702dace0ce7586bd4` |
| `CHR_Murkfin.webp` | 42007.jpg | `8a001aba28848133d99662d421e20d37c748eb227c0990efad046ceac9443da9` |
| `CHR_Tidebreaker.webp` | 42025.jpg | `db05604c5f28273ce65151237a5fe6794a76f0916619363d9da2b73fea8e0849` |
| `CHR_Mawbriar.webp` | 42023.jpg | `3278ea992b465842c3076578f69a00f5f7c8dda7d080c1a65f1e977c4460d062` |
| `CHR_Jesterlock.webp` | 42015.jpg | `37cda9268a68babefe1aea967d0af9cec392824348cedc79bdb4552dd98fff94` |
| `CHR_ZulKari.webp` | 41976.jpg | `5833f03f7752c621b0f9183158063e4219b3c9e78c383acb9c6ec69e52cf9d2f` |

Damage proposals come from `113f2e5` and Cupcake and Bonewheel Rider's records from `2b124da` and `28736c4`. Dreadhull follows the approved concept plan for `CHR_Dreadhull`. [Hero Codex](https://docs.google.com/document/d/13CwtJ1fQcgg9CNzsk_lMkGazleqFA7pVmj-vdxtwo4s/edit)

The evidence runner verifies the roster entry point, role order, model preview imports, drill launch, Dreadhull's standalone drill movement, combat effects and graphical captures in Godot 4.7.2.
