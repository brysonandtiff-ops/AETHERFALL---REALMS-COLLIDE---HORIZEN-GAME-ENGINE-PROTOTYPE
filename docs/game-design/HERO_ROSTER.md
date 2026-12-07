# Aetherfall hero roster

Open **Hero Roster** from the title screen to browse the ten official tanks, the Damage and Support entries under development, and three archived designs. The Tank tab preserves the owner's V3 order. The roster shows named abilities where they are recorded and identifies the kits still in design. Its Damage and Support entries include proposals from the Hero Codex and later owner records.

ThornDell, Lockjaw and Kumbralo have rotating previews of their imported GLBs and launch their existing arena trials. ThornDell's trial uses the archived blockout, Lockjaw uses the hound collectible conversion, and Kumbralo uses the reference-based prototype.

## Dreadhull ability drill

Open **Tank → Dreadhull → Open ability drill**. A practice avatar uses the selected Ossuary Dredge kit against a single moveable sentry. Balance values are provisional.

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

The original Meshy exports are pending transfer into the Cloud workspace. The phone audit in the official tank branch identifies these candidate file suffixes. The winged K.R.A.I.T.O.R sculpt still needs a matching file.

| Character | Candidate export suffix |
|---|---|
| K.R.A.I.T.O.R | `49c0e1` for the armor candidate. Winged source pending identification. |
| ThornDell | `19a785` high-poly. The archived trial GLB is already in the project. |
| Nyxara | `8d983b` |
| Dreadhull | `1515ec` |
| Murkfin | `b746f4` |
| Tidebreaker | `a56667` |
| MAWBROOD | `16f9df` |
| Kumbralo | `c18e7d` Blender or STL candidate. A textured Blender export is preferable for the original appearance. |
| Jesterlock | `42ac70` |
| Zul’Kari | `9c32e6` |

Keep each character's Meshy GLB or Blender file and its textures together. A separate file named for the character makes it possible to match Damage and Support exports to their roster entries.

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

The evidence runner verifies the roster entry point, role order, model preview imports, drill launch, combat effects and graphical captures in Godot 4.7.2.
