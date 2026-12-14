# K.R.A.I.T.O.R. winged V4 model proposal

**Status** `PROPOSAL_PENDING_OWNER_REVIEW`

V4 refines the rigged playtest model against the same owner-approved winged reference, SHA-256 `733a3ebd364907662dd4d6b70ca6f721d3929cf447622828ce5a34dcbc84726e`. The graphite and crimson dragon armor, cyan visor and reactor, alternating wing blades, gauntlets and torn cape provide the comparison points in the four review angles. The winged look’s progression stage remains open for owner review. [Owner reference](originals/42158.webp) · [V3 model record](V3_REVIEW.md)

| Area | V4 change |
| --- | --- |
| Armor topology | Removed 330 overlapping sliver faces, separated disconnected face fans and closed 99 short boundary loops. The remaining original armor vertices, UV coordinates and corner normals were carried forward. New patches extend UVs from neighboring faces. The cape cleanup removed unused vertices left by the tears. |
| Vault Drive | A wider, tilted wing sweep and stronger cape trail accompany the dash. At frame eight the wing fan joints span 1.880 m in Vault Drive, compared with 1.670 m at idle. |
| Guardian Intercept | Both gauntlets brace inward as the armature bends its knees. At frame eight the elbow span narrows from 0.850 m in idle to 0.679 m in the brace. |
| Engine behavior | Godot checks that the new brace occurs alongside the ally shield. The existing Tank kit, seven clips and Syphra partner route remain the basis of the Reach trial. |

## Technical record

| Item | V4 |
| --- | --- |
| Source and builder | `art/blender/characters/CHR_KRAIT/Kraitor_V4.blend` and `tools/build_kraitor_v4.py` |
| Trial export | `game/assets/characters/heroes/CHR_KRAIT/Kraitor_V4.glb` |
| Geometry | 33,191 Blender vertices and 66,154 triangles across 9 GLB material surfaces. The Blender mesh has zero non-manifold edges or vertices, zero inconsistently wound edges and zero triangles below 10⁻¹² square metres. |
| UVs and skin | 186,678 UV loops, UV and skin attributes on every GLB surface, 20 joints and a maximum Blender weight sum error of 1.79 × 10⁻⁷. |
| Blender SHA-256 | `d5b47dc0d6204027205919a837de30691a45412494e054dfe329c72dc6e6333c` |
| GLB SHA-256 | `9e4722957f5570b7830193da031fef00a7a8cb3e5361e007101da4c4e6c522c2` |

Run the builder in Blender 4.3.2 with the earlier roster armor GLB, editable `.blend` output, runtime `.glb` output and optional review render directory after `--`. Godot 4.7.2 exercises the gallery-to-Reach route, current abilities, rig, wing sweep, brace, retry and pause. The motion film uses the imported clips on the Reach deck. [Trial and controls](../../../docs/game-design/KRAITOR_TRIAL.md)

Visual approval, first-person arms, production LODs and physical-device performance are pending. The previous V3 files are available for comparison or rollback.
