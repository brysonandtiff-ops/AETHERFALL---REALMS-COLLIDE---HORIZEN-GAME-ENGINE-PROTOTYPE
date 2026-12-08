# Nyxara V4 model and Reach trial proposal

**Status** `PROPOSAL_PENDING_OWNER_REVIEW`

V4 retains Nyxara’s silver hair, dark violet plate, torn mantle and eclipse shield from the rigged Meshy model. The repair gives each disconnected surface fan its own vertices and closes 667 small boundary loops using UVs from adjacent faces. Blender reports zero non-manifold edges, down from 2,982 in V3. [Owner’s viewer reference](originals/41863.webp) · [V3 model review](V3_REVIEW.md)

| Area | V4 proposal |
| --- | --- |
| Shield brace | Umbra Screen brings the shield higher in front of Nyxara. The shield tip travels about 0.44 m from Idle to the brace at frame nine. |
| Void Grasp | The casting arm turns and retracts during the pull. Two fading amethyst trails follow the sentry’s displacement and a ring marks where it lands. Solid cover still blocks the cast. |
| Reach trial | Eclipse Crescent strikes, Umbra Screen intercepts projectiles, Moonward shields an ally, Total Eclipse heals and wards allies in its area, and Void Grasp pulls exposed enemies. |

## Technical record

| Item | V4 |
| --- | --- |
| Geometry and skin | 29,486 vertices, 59,712 triangles, 179,136 UV loops, 20 joints and 7 clips. The maximum source skin-weight sum error is 4.53 × 10⁻⁸. |
| Topology | Zero non-manifold edges or vertices, inverted neighbors, loose vertices or triangles below 10⁻¹² square metres. |
| Materials | The runtime GLB embeds the armor’s base color, normal and eclipse emission maps. |
| Viewer reference SHA-256 | `835dee7f68ee16f268cdc8ecbdaab2e494319475ca1726f9abdefb5ebda06535` |
| Blender SHA-256 | `4a7b915b5459b9e90047f71952ed87ac309f4c2ce757d45174d625cf5da2249d` |
| GLB SHA-256 | `7cb3bd306ace2ff1f590f243b4807094a059c6c7e13db03bb31f3cdebe94934d` |

Run Blender 4.3.2 in background mode with the V4 builder. After `--`, supply `game/assets/ui/roster/models/CHR_Nyxara.glb`, paths for the editable and trial outputs, and an optional review directory. The archive retains the V3 model and builder for rollback. [V4 builder](../../../tools/build_nyxara_v4.py) · [Editable Blender model](../../../art/blender/characters/CHR_Nyxara/Nyxara_V4.blend) · [Trial GLB](../../../game/assets/characters/heroes/CHR_Nyxara/Nyxara_V4.glb)

Godot 4.7.2 exercises the Tank gallery route, the five casts, screen interception and breakage, ally warding, cover-limited displacement, the pull indicator and Retry. Owner visual approval, first-person arms and physical-device performance are pending. [Reach controls](../../../docs/game-design/NYXARA_TRIAL.md)
