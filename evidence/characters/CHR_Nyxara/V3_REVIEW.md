# Nyxara V3 model and Reach trial proposal

**Status** `PROPOSAL_PENDING_OWNER_REVIEW`

V3 rigs Nyxara’s earlier optimized Meshy armor against the exact archived viewer screenshot, `41863.webp`. The silver hair, dark violet plate, torn mantle and eclipse shield carry the visual identity across the four Blender views. The exact viewer screenshot hashes to `835dee7f68ee16f268cdc8ecbdaab2e494319475ca1726f9abdefb5ebda06535`. The original optimized GLB also stays available in the roster archive. [Owner’s viewer reference](originals/41863.webp) · [Meshy import receipt](../../../docs/game-design/MESHY_PHONE_IMPORTS.json)

| Area | V3 proposal |
| --- | --- |
| Armor and shield | The imported armor retains its original color, normal and roughness maps. An embedded violet emission map brings out the eclipse details. Hair, mantle and shield have dedicated joints. |
| Shield movement | The skinning selects the visible plate by outline and depth, with 1,423 vertices weighted above 85% to its joint. The shield tip moves about 0.42 m from Idle to Umbra Screen at Blender frame nine. |
| Reach kit | Eclipse Crescent strikes a visible sentry, Umbra Screen intercepts projectiles, Moonward wards one ally, Total Eclipse protects allies and slows fire in a zone, and the provisional Void Grasp pulls an exposed enemy. |
| Motion | Idle, Stride and five timed ability clips animate the same imported rig. The Reach film records actual casts from the trial’s action buttons. |

## Technical record

| Item | V3 |
| --- | --- |
| Editable model and builder | `art/blender/characters/CHR_Nyxara/Nyxara_V3.blend` and `tools/build_nyxara_v3.py` |
| Trial export | `game/assets/characters/heroes/CHR_Nyxara/Nyxara_V3.glb` |
| Geometry and skin | 28,161 vertices, 58,698 triangles, 176,094 UV loops, 20 joints, and a maximum source weight sum error of 4.53 × 10⁻⁸. The export contains UVs, skin weights and embedded textures. |
| Topology | Zero loose vertices and zero triangles below 10⁻¹² square metres. The inherited mesh still has 2,982 non-manifold edges for the production topology pass. |
| Blender SHA-256 | `eafe924d9c509442350c3c4c0ed2df3c882717b0c1802e314bac6dadec151ed2` |
| GLB SHA-256 | `146b86073c5b28f9295ab6b622396c768742cd832e86e6f13059b84950771844` |

Run the Blender 4.3.2 builder with `game/assets/ui/roster/models/CHR_Nyxara.glb`, editable output, runtime output and optional review directory after `--`. Godot 4.7.2 tests the Tank gallery route, shield movement, live interception and breakage, the ally ward, eclipse pulses, pull line of sight and Retry. Visual approval, production topology, first-person arms and physical-device performance are pending. [Reach controls](../../../docs/game-design/NYXARA_TRIAL.md)
