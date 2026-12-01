# Atlantis — The Sunken Citadel — Greybox V1

**Map ID:** `MAP_ATLANTIS` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Broken trident/crescent: tidal dais +2 m, northern crescent +4 m, two dry pressure tunnels, two dry refuge/rescue approaches. Two spawns, two exits per team.

Proposed mode: Control. Design boundary 128 × 96 m; landmark elevation target 28 m (above ground datum, not full vertical extent). Measured visual footprint 128 × 91.75 m; highest exported vertex 28 m. 140 placed visual nodes, 101 collider-intent nodes, 2132 placed visual triangles, 6 nominal ramps/sloped sections, maximum nominal slope 10.326°. 1 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Exact v0.3 locked master and written specification; local proposed geometry. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Atlantis_Greybox_V1_Blender_Handoff.zip` (5533502 bytes), SHA-256 `6916238172f5c2b462509df959e5b22816ae09450c9579a4f77c5a3279d18251`. Member manifest `SHA256SUMS` SHA-256 `eb627b41901b391916accd80bd971ba1928033ffd1cb498460724a9f6c01e5df`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Atlantis_Arena_Greybox_V1.glb` | `b42883e86de39f6b1e825673beebd2b2ae965bf11cb64bb70be60d6b0d2c636b` |
| collision | `Atlantis_Arena_Collision_V1.glb` | `f7bbd497b0293ea228d74450f57e17214466919ebc558f052d3adeff4a99e96f` |
| proxy | `Atlantis_Tank_Clearance_Proxy.glb` | `0ed6d945046369f0557c9249c4d669d3f2b1b4b12c25b745c5f164151e8c5eea` |
| geometry | `geometry.json` | `ba59f4ddddc0351c406faba241b47941c76f11acc275163f1b9749d203f2934a` |
| test_receipt | `LOCAL_GEOMETRY_TESTS.txt` | `8cb8ff1e57411e4c4525add269b7f9eeca27beb39e663c481fd0b512098b61c0` |
| preview | `Atlantis_Greybox_V1_Review.png` | `055bd9b377cd3656232ca18fd04d0a9655abf2540044c019ad6e70e2af800d42` |
| Model orbit | `Atlantis_Greybox_Model_Orbit.mp4` | `85f2b61dfb9dc8bb1b59dab2459cb0b28f08bc845f3b423c55389a9b976e6373` |

Original preview/video scope: VTK render of exported model (96 frames, 4 s); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 27/27, exit 0. 10 sampled route/path checks. Command: python test_geometry.py (from extracted package root).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Tidal gates/current lifts are inert. Trident and dome ribs are noncollidable scale envelopes; full edge safety, waterline and hazard logic pending.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
