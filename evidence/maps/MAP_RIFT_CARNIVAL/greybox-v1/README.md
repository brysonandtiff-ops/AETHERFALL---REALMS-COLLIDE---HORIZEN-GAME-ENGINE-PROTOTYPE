# Rift Carnival — Greybox V1

**Map ID:** `MAP_RIFT_CARNIVAL` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Three-lobed big top and attraction courts; permanent midway loop.

Proposed mode: Control / rotating objectives. Design boundary 124 × 120 m; landmark elevation target 30 m (above ground datum, not full vertical extent). Measured visual footprint 124 × 120 m; highest exported vertex 30 m. 88 placed visual nodes, 52 collider-intent nodes, 1632 placed visual triangles, 3 nominal ramps/sloped sections, maximum nominal slope 4.649°. 3 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Exact v0.3 locked master and written specification; local proposed geometry. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Remaining_8_Greybox_Blender_Handoff.zip` (10548865 bytes), SHA-256 `1592d02dd7ea0cb2207dcc3e2587bfd62efe606387a35b0a7414799685ee0ccc`. Member manifest `SHA256SUMS` SHA-256 `d4fa1aac1b44d16396496099e6ea8a65db11a52f7aa3a4fe99bc0e6a20cf52ba`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Rift_Carnival/Greybox_V1.glb` | `1f977abdebb875b4ab7d16f21c775c4b1598d570714daaac31b1b33f674e2aec` |
| collision | `Rift_Carnival/Collision_V1.glb` | `fdf6805500f784ae9d810fbbc6ceb717db46ae42f7d711ca167161b5092e0952` |
| proxy | `Rift_Carnival/Tank_Proxy.glb` | `b7927d50e5204c77fa15d8fa3b56b839c539be4347d52f6b9e3e2271e5aa7580` |
| geometry | `Rift_Carnival/geometry.json` | `7b84cc0b1149c88a4eb4f58064045bd08f831dad846cce48d64549843e680cf1` |
| test_receipt | `Rift_Carnival/geometry_tests.json` | `5cc8835cf43e183019fd5d343200f62719da0f25f4a931f3ce675c84a062fed8` |
| preview | `Rift_Carnival/Model_Isometric.png` | `62793ef52a4eef53fc6bee625b36cf45b087da4505da170fa984492da18e2c9c` |
| Shared eight-map orbit | `Remaining_8_Maps_Model_Orbit.mp4` | `d832bd13206568ddebed217b69d6938a5d944e0a54b3b5af2d6672ac21aa5a05` |

Original preview/video scope: VTK render of exported model (192 frames, 16 s, shared reel); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 15/15, exit 0. 9 sampled route/path checks; 518 sampled positions. Command: python test_remaining.py <extracted_archive_root> (shared 8-map suite).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Rotating stage, rides and cannon mechanics inert; moving-route safety and permanent landing protections pending.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
