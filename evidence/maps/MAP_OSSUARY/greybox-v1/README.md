# The Ossuary Deep — The Titan’s Rest — Greybox V1

**Map ID:** `MAP_OSSUARY` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Fossil spine gallery, branching rib caverns, lower tunnel loop, north bone bridge and excavation ramp.

Proposed mode: Domination. Design boundary 128 × 124 m; landmark elevation target 38 m (above ground datum, not full vertical extent). Measured visual footprint 128 × 124 m; highest exported vertex 38 m. 112 placed visual nodes, 58 collider-intent nodes, 1760 placed visual triangles, 10 nominal ramps/sloped sections, maximum nominal slope 11.31°. 3 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Exact v0.3 locked master and written specification; local proposed geometry. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Remaining_8_Greybox_Blender_Handoff.zip` (10548865 bytes), SHA-256 `1592d02dd7ea0cb2207dcc3e2587bfd62efe606387a35b0a7414799685ee0ccc`. Member manifest `SHA256SUMS` SHA-256 `d4fa1aac1b44d16396496099e6ea8a65db11a52f7aa3a4fe99bc0e6a20cf52ba`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Ossuary_Deep/Greybox_V1.glb` | `e774a2c8ebc833d697ddec89c491dd72d2896c6a91ae48d2f72fc9cd3d11b6d3` |
| collision | `Ossuary_Deep/Collision_V1.glb` | `b842ad026d959c833c15e39b30c9ee6bc52146cc5ef8f00a25e6a9fcf2bd998b` |
| proxy | `Ossuary_Deep/Tank_Proxy.glb` | `212a29c137c3f6d7351eff6b128ae6a31bb1a16761ddc6c8a83b8046852ea41e` |
| geometry | `Ossuary_Deep/geometry.json` | `68445dc582474d0be674bb996f991654c58953b305535cdc79b58cdecacc0bd1` |
| test_receipt | `Ossuary_Deep/geometry_tests.json` | `e8aba7528d0cf6dd3703020e6f95ec8acc486fd3f529687aca87ddc8f16ab9c3` |
| preview | `Ossuary_Deep/Model_Isometric.png` | `057036ebb911b89c6c80e9a7acd9bb96c8100c50738443f8aa505dcdc7496fa6` |
| Shared eight-map orbit | `Remaining_8_Maps_Model_Orbit.mp4` | `d832bd13206568ddebed217b69d6938a5d944e0a54b3b5af2d6672ac21aa5a05` |

Original preview/video scope: VTK render of exported model (192 frames, 16 s, shared reel); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 15/15, exit 0. 9 sampled route/path checks; 604 sampled positions. Command: python test_remaining.py <extracted_archive_root> (shared 8-map suite).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Bone hinge and crystal lift inert; rising bone cover, actual collision and soul-well gameplay pending.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
