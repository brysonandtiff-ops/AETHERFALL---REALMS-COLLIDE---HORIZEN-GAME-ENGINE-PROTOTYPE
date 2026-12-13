# Lava Tubes — The Molten Core — Greybox V1

**Map ID:** `MAP_LAVA_TUBES_PROPOSAL` · **Concept status:** ADDITIONAL_PROPOSAL_NOT_CANON

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Volcanic mining complex: lower tubes -2.5 m, main floor 0 m, central marker +2 m, drill gallery +5 m. Two dry enclosed tubes, main bridge and refuge branches; proposed dimensions, not canon.

Proposed mode: Control marker / proposed escort corridor. Design boundary 144 × 108 m; landmark elevation target 26 m (above ground datum, not full vertical extent). Measured visual footprint 144 × 108 m; highest exported vertex 25.75 m. 131 placed visual nodes, 110 collider-intent nodes, 1932 placed visual triangles, 8 nominal ramps/sloped sections, maximum nominal slope 14.8265°. 1 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Two earlier lava concept references plus exact v0.3 original roster; independent proposal. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Lava_Tubes_Greybox_V1_Blender_Handoff.zip` (10540961 bytes), SHA-256 `4d0dede71e41e4affd8b7384bb38d0e129c564d410bfcbdc9b4fee55b9b65b93`. Member manifest `SHA256SUMS` SHA-256 `395d71c3f1b3cba72c1e37c6f6bfd3a42632f0977d4a764fee41c5fd107f9063`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Lava_Tubes_Greybox_V1.glb` | `00bebd9e6c8f026c59f08b4b6b15650e417aabf3a885be819b5809acf5a6dc1a` |
| collision | `Lava_Tubes_Collision_V1.glb` | `336674d3783f3d80335db8bd904575fa1883c1b9fc7a8826f5205ade2dec03bd` |
| proxy | `Lava_Tubes_Tank_Proxy.glb` | `6c4197d9deaa14dae74bfc17514b236becc392a5fd63555a74860dbdf955e0db` |
| geometry | `geometry.json` | `a534001225f74bb4a31b3e7baf418d8c863bd2eb9db3f135cc0a33e5ea6cd022` |
| test_receipt | `LOCAL_GEOMETRY_TESTS.txt` | `ca86d2c314b05198605f6281f86af3d23024c9a135372565eda82cf006f69bd5` |
| preview | `Lava_Tubes_Greybox_V1_Review.png` | `63deb4984d73de418a21d1ba080218538791c90b1eb2025e888f228642d67c15` |
| Model orbit | `Lava_Tubes_Greybox_Model_Orbit.mp4` | `d9234ef8dc01c7cb7f0a425f32e843402e8415ac4490a7e17f6e9a404542e0c0` |

Original preview/video scope: VTK render of exported model (96 frames, 4 s); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. Additional exact earlier source images are pinned in the handoff geometry.json; the v0.3 canon order is unchanged.

## Fresh verification — 1 December 2026 AWST

Local tests: 30/30, exit 0. 11 sampled route/path checks. Command: python test_geometry.py (from extracted package root).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Lava, heat vents, lifts, moving platforms and payload are inert. Tallest landmark +25.75 m; foundation -7 m; total vertical extent 32.75 m. Ten named routes plus escort-corridor check. Separate proposal, no canon addition or replacement.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. Separate owner approval required for addition to the ten-map canon.
