# Syphra V4 model proposal

**Status** `PROPOSAL_PENDING_OWNER_REVIEW`

V4 revises the third-person Syphra model using the concept board supplied in chat. The board’s original image file remains unarchived. Syphra keeps her tall gilded ears, violet hair, lapis and gold armor, twin khopesh blades, Damage kit and relationship with K.R.A.I.T.O.R. Compare the four review views and face detail with the concept before approving the visual identity. [V3 review](V3_REVIEW.md)

| Area | What changed in V4 |
| --- | --- |
| Wing materials | Violet-to-plum wing pigment and a tangent-space normal map show raised veins under moving light. Both textures are embedded at 512 × 512. |
| Wing motion | In Blender at frame eight, the wingtip span is 1.854 m in Idle, 3.423 m in Glide and 1.223 m in Perch. |
| Ceiling perch | The 20-joint rig rolls the body upside down and lifts the root. In the Reach, the boot soles hang below the ledge and the rig returns upright on landing. |
| Armor | Rebuilt sabatons, knee scarabs and back-harness enamel remove the 11 near-zero-area triangles found in V3. Collar bands and temple inlays carry the lapis and gold through the upper silhouette. |

## Technical record

| Item | V4 |
| --- | --- |
| Editable source and builder | `art/blender/characters/CHR_Syphra/Syphra_V4.blend` and `tools/build_syphra_v4.py` |
| Runtime export | `game/assets/characters/heroes/CHR_Syphra/Syphra_V4.glb` |
| Geometry | 16,559 source vertices and 31,978 triangles, 23 GLB primitive surfaces, zero non-manifold edges, and zero triangles below 10⁻¹² square metres |
| UVs and skin | 61,874 UV loops with finite coordinates. All GLB surfaces have UV and skin attributes. The largest Blender weight sum error is 4.77 × 10⁻⁷. |
| Blender SHA-256 | `44bf96540aac7eab316462b675377e4ba508110b96b526326127065fbbb1eb93` |
| GLB SHA-256 | `4eeb4ccf1ab0bdf928a270d29359241c94a21be3236653b62aa9693472f596f3` |

Run the builder with Blender 4.3.2 and pass the editable source, GLB output and render directory after `--`. Godot 4.7.2 checks that both textures and the five motion clips load. The ceiling fixture test checks the world-space difference between the ledge, ankle and head, then checks the upright rig after landing. The trial suite also covers both partner links and the full kit. [Trial and controls](../../../docs/game-design/SYPHRA_TRIAL.md)

Visual approval, first-person arms, production LODs and physical device testing remain pending. V3 remains in the repository for review and rollback.
