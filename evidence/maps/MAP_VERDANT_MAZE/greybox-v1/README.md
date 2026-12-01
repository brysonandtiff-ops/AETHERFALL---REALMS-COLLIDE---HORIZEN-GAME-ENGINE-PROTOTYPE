# Verdant Maze — Greybox V1

**Map ID:** `MAP_VERDANT_MAZE` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Braided shrine approach, dry river crossing and canopy terrace; three control markers.

Proposed mode: Control / rotating objectives. Design boundary 140 × 108 m; landmark elevation target 32 m (above ground datum, not full vertical extent). Measured visual footprint 140 × 108 m; highest exported vertex 32 m. 84 placed visual nodes, 59 collider-intent nodes, 1672 placed visual triangles, 6 nominal ramps/sloped sections, maximum nominal slope 9.93°. 3 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Exact v0.3 locked master and written specification; local proposed geometry. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Remaining_8_Greybox_Blender_Handoff.zip` (10548865 bytes), SHA-256 `1592d02dd7ea0cb2207dcc3e2587bfd62efe606387a35b0a7414799685ee0ccc`. Member manifest `SHA256SUMS` SHA-256 `d4fa1aac1b44d16396496099e6ea8a65db11a52f7aa3a4fe99bc0e6a20cf52ba`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Verdant_Maze/Greybox_V1.glb` | `dd5542fd705f40443760703a88a022bd72101f7189eedb0be0b0bc0646c9ab2b` |
| collision | `Verdant_Maze/Collision_V1.glb` | `976e6a1cd6eabd395a8b56cbcd6f3362cca86e0fb6108c9d2907781ddcd2be95` |
| proxy | `Verdant_Maze/Tank_Proxy.glb` | `f6c048ed163908da213bc509d8026e28d9d7aae0b41e5aca0ca1be0d0e97e4b8` |
| geometry | `Verdant_Maze/geometry.json` | `f75a8deae1e8f90f77cbad6338d91451afd737b11d6b111630bde7ac8d61e782` |
| test_receipt | `Verdant_Maze/geometry_tests.json` | `104d8b6a3892d7c46dbfeb392b17566c3ea9016a3dcb784cd5e017d58c5cf701` |
| preview | `Verdant_Maze/Model_Isometric.png` | `8ea0c343275e0586c7fe9c2946f7f4ec628badbdb053dcd1e8b5583f2b44d52a` |
| Shared eight-map orbit | `Remaining_8_Maps_Model_Orbit.mp4` | `d832bd13206568ddebed217b69d6938a5d944e0a54b3b5af2d6672ac21aa5a05` |

Original preview/video scope: VTK render of exported model (192 frames, 16 s, shared reel); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 15/15, exit 0. 9 sampled route/path checks; 592 sampled positions. Command: python test_remaining.py <extracted_archive_root> (shared 8-map suite).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Bamboo gate and canopy lift are inert; actual vine/water traversal and vegetation-independent collision pending.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
