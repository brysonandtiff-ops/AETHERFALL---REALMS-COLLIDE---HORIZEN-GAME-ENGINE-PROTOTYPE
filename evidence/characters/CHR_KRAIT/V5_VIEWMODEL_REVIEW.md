# K.R.A.I.T.O.R. V5 first-person gauntlets

**Status** `PROPOSAL_PENDING_OWNER_REVIEW`

V5 adds a first-person view to K.R.A.I.T.O.R.’s Reach trial. The change uses the gauntlets from the winged V4 proposal, including its graphite plating, crimson accents and cyan emission. The original winged reference and third-person model provide the comparison sources. [Owner reference](originals/42158.webp) · [V4 model review](V4_REVIEW.md)

| Area | V5 implementation |
| --- | --- |
| Source and geometry | The viewmodel builder crops the forearm armor from the verified V4 Blender file and closes the cut cuffs. Both gauntlets retain the source PBR maps, including the normal and emissive maps. |
| Rig and motion | Each gauntlet has its own joint. Seven first-person clips match the body rig’s idle, march and action timing, so switching cameras during an ability keeps the current pose and cooldown. |
| Camera and controls | **V**, right-stick click or **First person** switches views. Mouse, right stick and right-side touch drag aim the first-person camera. The left-side touch drag and movement keys strafe relative to aim. The camera and attacks share an aiming origin. |
| Reach trial | The gauntlets render separately from the arena to keep nearby cover from clipping through them. The trial still opens in third person. The first-person checks exercise the existing five abilities, aim, strafe, pointer capture, view switching and picker pause. |

## Technical record

| Item | V5 |
| --- | --- |
| Editable source | `art/blender/characters/CHR_KRAIT/Kraitor_V5_Viewmodel.blend` |
| Runtime export | `game/assets/characters/heroes/CHR_KRAIT/Kraitor_V5_Viewmodel.glb` |
| Geometry | 4,954 source vertices, 9,976 triangles, 27,220 UV loops. Both meshes have zero non-manifold edges, loose vertices and triangles below 10⁻¹² square metres. |
| Skin | Two joints. Each vertex has one full-weight assignment. Both GLB surfaces have UV and skin attributes. |
| Blender SHA-256 | `4bbdd310879b55fde0071d8b7002802dd67c82f7a2da5b585e7632e3221ef956` |
| GLB SHA-256 | `1e8808f11e3a6bf4727c4206b62677b1f14d094ead5b316de7558c70d4ef77ea` |

Run `tools/build_kraitor_v5_viewmodel.py` in Blender 4.3.2 with the verified `Kraitor_V4.blend`, the editable output and the runtime output after `--`. The Godot 4.7.2 recording plays all seven first-person clips and checks that Rift Knuckles changes the rendered gauntlet pixels. The separate Guardian Intercept screenshot comes from an actual ability cast. [Trial and controls](../../../docs/game-design/KRAITOR_TRIAL.md)

Visual approval and physical-device testing remain pending. Reverting the integration restores the V4 trial entry point.
