# Veil Manor — Greybox V1

**Map ID:** `MAP_VEIL_MANOR` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Offset mansion, ballroom, upper gallery, cellar loop and garden approach.

Proposed mode: Control. Design boundary 104 × 88 m; landmark elevation target 22 m (above ground datum, not full vertical extent). Measured visual footprint 104 × 88 m; highest exported vertex 22 m. 73 placed visual nodes, 61 collider-intent nodes, 1052 placed visual triangles, 4 nominal ramps/sloped sections, maximum nominal slope 12.907°. 1 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Exact v0.3 locked master and written specification; local proposed geometry. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Remaining_8_Greybox_Blender_Handoff.zip` (10548865 bytes), SHA-256 `1592d02dd7ea0cb2207dcc3e2587bfd62efe606387a35b0a7414799685ee0ccc`. Member manifest `SHA256SUMS` SHA-256 `d4fa1aac1b44d16396496099e6ea8a65db11a52f7aa3a4fe99bc0e6a20cf52ba`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Veil_Manor/Greybox_V1.glb` | `786e1cd2f9ad5718ab4ec2dfccfbe3a9d5f79433691736821295010b4a4b6d34` |
| collision | `Veil_Manor/Collision_V1.glb` | `f61348c8c6db691ec3c90a5732774388312fa19677d847a487ad57a591f60ee4` |
| proxy | `Veil_Manor/Tank_Proxy.glb` | `6d9c6d937701209a57a8f960bdf6077907280df257692d04b3a28898c4d92b6d` |
| geometry | `Veil_Manor/geometry.json` | `30dd99f9d63ff946ed21af213bd20d46639d6d5493f9e3cee22c6ae0347d0aef` |
| test_receipt | `Veil_Manor/geometry_tests.json` | `4a8a672d35ce38798b52233b09a007506eeb80f3b944788f64ae350830137ce0` |
| preview | `Veil_Manor/Model_Isometric.png` | `12f0d3f3a39efdbb9ba9152976ebe36d4933c904dfd7c040e7b83e167940a617` |
| Shared eight-map orbit | `Remaining_8_Maps_Model_Orbit.mp4` | `d832bd13206568ddebed217b69d6938a5d944e0a54b3b5af2d6672ac21aa5a05` |

Original preview/video scope: VTK render of exported model (192 frames, 16 s, shared reel); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 15/15, exit 0. 9 sampled route/path checks; 554 sampled positions. Command: python test_remaining.py <extracted_archive_root> (shared 8-map suite).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Mirror gate and bookcase slider inert; third-storey clock tower is massing, not an additional verified walkable floor.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
