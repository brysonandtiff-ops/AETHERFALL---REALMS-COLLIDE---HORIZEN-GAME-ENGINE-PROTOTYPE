# Syphra V2 model proposal

**Status** PROPOSAL_PENDING_OWNER_REVIEW

The owner-supplied Syphra board in chat is the visual reference. V2 uses newly authored Blender geometry with a stylized finish. The master board remains unarchived and its file hash is pending. Syphra keeps her Damage role, kit and relationship to K.R.A.I.T.O.R.

## Model and source

| Item | V2 |
| --- | --- |
| Editable source | `art/blender/characters/CHR_Syphra/Syphra_V2.blend` |
| Runtime asset | `game/assets/characters/heroes/CHR_Syphra/Syphra_V2.glb` |
| Build tool | `tools/build_syphra_v2.py` with Blender 4.3.2 |
| Geometry | 24,778 indexed GLB triangles across 19 material surfaces |
| Rig | 20 joints, including independent wings, wing tips and both hands. Wing membranes blend across two joints. Armor and blades use rigid weights. |
| Materials | Lapis, membrane, gold, steel and emissive accents use glTF materials. All surfaces export UV coordinates and skin weights. |
| Motion | Idle, Stride, Glide, Perch and CrossSlash |
| Blender SHA-256 | `fb78461102746859d5a65d51c48c82dd54c069a90b63354aa4d133ba398c64f8` |
| GLB SHA-256 | `20ce7f82ecb628b347c8eb0b9d906ecafb883365593233749d5d253c224dec78` |

Run the Blender builder with source, export and render directory arguments to produce front, three-quarter, profile, back and face-detail renders. The editable model uses metre units with feet at the floor and Blender −Y forward. The Reach scales the hero to its existing third-person collision setup.

## Owner comparison

| Area | What to review |
| --- | --- |
| Head | The violet fringe, gold ears, cyan eyes, circlet and fangs follow the board. Review the stylized expression and ear proportions against the original. |
| Silhouette | Scalloped, jointed membranes and the two curved khopesh blades define the wings-open view. Review the wing roots and back silhouette in all four angles. |
| Armor | Lapis plates, gold borders and the scarab jewel carry the front design. The back uses a simplified bodysuit treatment. |
| Nearby roster references | Nyxara’s available image shows silver hair, black plate and a large shield. K.R.A.I.T.O.R.’s reference shows a heavier frame with mechanical wings. Syphra uses open membranes, bilateral curved blades and violet hair. Full roster comparison and owner review remain pending. |

## Native checks

The Linux Godot 4.7.2 Syphra trial test checks the gallery, the imported rig and five clips, a moving wing-tip joint, stride, glide, perch and both blades on the cross-slash. It also exercises the existing six actions and passive. The evidence runner captures the actual Godot viewport and each embedded clip at 24 fps.

Before production, review the stylized face and silhouette, refine joint transitions, finish texture and UV work, and verify first-person assets, LODs and device performance separately.
