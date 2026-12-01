# The Gilded Colossus — Greybox V1

**Map ID:** `MAP_GILDED_COLOSSUS` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Offset stepped saddle, central command approach, two shoulder decks and belly gallery.

Proposed mode: Control / rotating objectives. Design boundary 152 × 108 m; landmark elevation target 34 m (above ground datum, not full vertical extent). Measured visual footprint 152 × 108 m; highest exported vertex 34 m. 82 placed visual nodes, 66 collider-intent nodes, 1544 placed visual triangles, 12 nominal ramps/sloped sections, maximum nominal slope 13.633°. 3 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Exact v0.3 locked master and written specification; local proposed geometry. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Remaining_8_Greybox_Blender_Handoff.zip` (10548865 bytes), SHA-256 `1592d02dd7ea0cb2207dcc3e2587bfd62efe606387a35b0a7414799685ee0ccc`. Member manifest `SHA256SUMS` SHA-256 `d4fa1aac1b44d16396496099e6ea8a65db11a52f7aa3a4fe99bc0e6a20cf52ba`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Gilded_Colossus/Greybox_V1.glb` | `f7ff0f31bde51104cbcdea4d6861cb45941ab794e101c00e34f100051c012dcd` |
| collision | `Gilded_Colossus/Collision_V1.glb` | `f5785d053df71fe0c833afa06f8faa83dad30cc14596e069b157be8ee43057e0` |
| proxy | `Gilded_Colossus/Tank_Proxy.glb` | `cfb3bade04cd3bb02e5b84fd0adb5622ae38c222458a3297b4120aaa040a8771` |
| geometry | `Gilded_Colossus/geometry.json` | `273acd2c55059cb705ec31b9b7343c5afd94ef0e3aefa0bcfc75ee895f2885b6` |
| test_receipt | `Gilded_Colossus/geometry_tests.json` | `8ff15a7116f4421025419b59b7917a2cf5769a4eb7d0d1bfaa74ad36c16fc5e6` |
| preview | `Gilded_Colossus/Model_Isometric.png` | `5a2ac383a052c161f3552a63c83afa0558559e3a0f60bbc7b77b38a55782ed87` |
| Shared eight-map orbit | `Remaining_8_Maps_Model_Orbit.mp4` | `d832bd13206568ddebed217b69d6938a5d944e0a54b3b5af2d6672ac21aa5a05` |

Original preview/video scope: VTK render of exported model (192 frames, 16 s, shared reel); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 15/15, exit 0. 9 sampled route/path checks; 747 sampled positions. Command: python test_remaining.py <extracted_archive_root> (shared 8-map suite).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Freight lift and dock armour bridge inert. Torso and pistons are massing, not a working moving fortress.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
