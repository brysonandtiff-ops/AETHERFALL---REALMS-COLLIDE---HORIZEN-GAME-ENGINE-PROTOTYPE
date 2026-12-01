# The Awakened Sphinx — Greybox V1

**Map ID:** `MAP_SPHINX` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Curved winged-scarab temple stages, outer court, dry tomb route and relic ramps; three checkpoint markers.

Proposed mode: Escort. Design boundary 156 × 104 m; landmark elevation target 26 m (above ground datum, not full vertical extent). Measured visual footprint 156 × 104 m; highest exported vertex 26 m. 72 placed visual nodes, 56 collider-intent nodes, 1392 placed visual triangles, 8 nominal ramps/sloped sections, maximum nominal slope 7.352°. 3 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Exact v0.3 locked master and written specification; local proposed geometry. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Remaining_8_Greybox_Blender_Handoff.zip` (10548865 bytes), SHA-256 `1592d02dd7ea0cb2207dcc3e2587bfd62efe606387a35b0a7414799685ee0ccc`. Member manifest `SHA256SUMS` SHA-256 `d4fa1aac1b44d16396496099e6ea8a65db11a52f7aa3a4fe99bc0e6a20cf52ba`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Sphinx/Greybox_V1.glb` | `8fa75ec403631eacf963550e27bb3ec85ed7595dac9b838bb7722e92d7b42126` |
| collision | `Sphinx/Collision_V1.glb` | `35e30e1fd4a9b8165287c0ba6040c852e3bdb034fff5d6cfa2b2fbd58453a241` |
| proxy | `Sphinx/Tank_Proxy.glb` | `9da6d16c4300f429e846ddb9d3921bdc973147834ef26b469a1489bbf32e733d` |
| geometry | `Sphinx/geometry.json` | `c96dc70552b67e23059aa8eb7efb7ebac9785791ed53c391c929693d6a29bb12` |
| test_receipt | `Sphinx/geometry_tests.json` | `5c6848c04982b5900034d9887ba335c70a38eb9a923e1fadf3e35b562f33f6c4` |
| preview | `Sphinx/Model_Isometric.png` | `8edd73d6c5f2028ccd027bcd9de0070c43a58a8b417919ea3598afb114ef4699` |
| Shared eight-map orbit | `Remaining_8_Maps_Model_Orbit.mp4` | `d832bd13206568ddebed217b69d6938a5d944e0a54b3b5af2d6672ac21aa5a05` |

Original preview/video scope: VTK render of exported model (192 frames, 16 s, shared reel); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 15/15, exit 0. 8 sampled route/path checks; 618 sampled positions. Command: python test_remaining.py <extracted_archive_root> (shared 8-map suite).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Checkpoint doors and scarab payload are placeholders; no escort or checkpoint scripts.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
