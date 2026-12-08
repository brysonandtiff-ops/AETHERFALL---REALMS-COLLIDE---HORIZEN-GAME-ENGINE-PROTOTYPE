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
| Blender SHA-256 | `a5f41e0b379a154500300fbf181619ac4e5aff0aebbc9612f6626156c5989a58` |
| GLB SHA-256 | `2ffa22b881ed85b1bba3c2ce66146465481336827175f9efd33ae42e467eb7f0` |

Run `tools/build_kraitor_v5_viewmodel.py` in Blender 4.3.2 with the verified `Kraitor_V4.blend`, the editable output and the runtime output after `--`. The Godot 4.7.2 motion recording plays the seven first-person clips in the Reach viewport. The separate Guardian Intercept screenshot comes from an actual ability cast. [Trial and controls](../../../docs/game-design/KRAITOR_TRIAL.md)

Visual approval and physical-device testing remain pending. Reverting the integration restores the V4 trial entry point.
