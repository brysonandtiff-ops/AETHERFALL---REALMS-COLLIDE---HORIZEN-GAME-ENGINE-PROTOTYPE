# K.R.A.I.T.O.R. winged V3 model proposal

**Status** `PROPOSAL_PENDING_OWNER_REVIEW`

This third-person review model follows the exact owner-approved `42158.webp` from `f6c908c1d948eb544a17f0663c3df0cd8827c520`. The source measures 1384 × 1536 pixels and hashes to `733a3ebd364907662dd4d6b70ca6f721d3929cf447622828ce5a34dcbc84726e`. The builder uses the earlier optimized Meshy armor documented in [the import receipt](../../../docs/game-design/MESHY_PHONE_IMPORTS.json). The owner reference and earlier armor are available for direct comparison. [Exact winged reference](originals/42158.webp)

| Feature | What to compare |
| --- | --- |
| Helmet, shoulders and body | The original armor carries the swept horns, cyan visor, dragon-head shoulders, enlarged gauntlets and clawed boots. V3 adds an emissive mask for the reactor and cyan armor channels. |
| Wings | Six articulated blades per side alternate cyan and crimson and attach to mechanical hubs. In Blender at frame eight, the wing fan joints span 1.670 m at idle and 1.871 m during Vault Drive. |
| Cape and forearms | V3 adds a split, torn crimson cape with packed cloth pigment and cyan forearm thrusters. Compare their silhouette and placement across the four review angles. |
| Practice kit | The 20-joint rig drives idle, march, Rift Knuckles, Vault Drive, Guardian Intercept, Breakthrough and Not One Left Behind animations. The practice encounter uses the existing Tank kit and Syphra partner link. |

## Technical record

| Item | V3 |
| --- | --- |
| Source and builder | `art/blender/characters/CHR_KRAIT/Kraitor_V3.blend` and `tools/build_kraitor_v3.py` |
| Trial export | `game/assets/characters/heroes/CHR_KRAIT/Kraitor_V3.glb` |
| Geometry and skin | 33,047 source vertices, 66,076 triangles, 9 material surfaces, UVs and skin attributes on all GLB surfaces, and a maximum source weight error of 1.79 × 10⁻⁷ |
| Topology | Zero triangles under 10⁻¹² square metres. The inherited armor has 566 non-manifold edges for production cleanup. |
| Blender SHA-256 | `6af41e7a32b3b02ac6876eb2ff3bbe5fe4763b9526788f1df54bbe656340ac1d` |
| GLB SHA-256 | `470f5415be3ffdc65f676e3f91ad58285fa5a17fff0b7148ddcbf6b3f2e000db` |

The Blender 4.3.2 builder takes the earlier GLB, editable output, trial output and optional review render directory. The Godot 4.7.2 suite checks the gallery-to-Reach route, seven imported clips, wing motion, all five authored actions, Retry and pause. The review film uses the imported clips in the Reach viewport. [Trial and controls](../../../docs/game-design/KRAITOR_TRIAL.md)

Model likeness, progression stage, topology cleanup, first-person arms, LODs and physical device performance remain pending review. The gallery can return to the earlier Meshy model by reverting the V3 integration commit.
