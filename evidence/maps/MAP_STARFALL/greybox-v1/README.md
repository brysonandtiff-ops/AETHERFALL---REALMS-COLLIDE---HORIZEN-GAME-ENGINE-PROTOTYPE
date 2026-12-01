# Starfall Arena — Greybox V1

**Map ID:** `MAP_STARFALL` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Two orbital rings, four spokes, +3 m raised deck, centre/north/south objective positions and four permanent spawn approaches. Local geometric translation of the existing Godot scene source, not a native export.

Proposed mode: Control / rotating objectives. Design boundary 144 × 144 m; landmark elevation target 32 m (above ground datum, not full vertical extent). Measured visual footprint 144 × 120 m; highest exported vertex 32 m. 88 placed visual nodes, 83 collider-intent nodes, 1788 placed visual triangles, 4 nominal ramps/sloped sections, maximum nominal slope 12.53°. 3 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Source `c30325950243259fafdd29f8a20361cf61d35283`, `game/scripts/levels/starfall_greybox.gd` blob `bf466e1091383fb859385c6b73947f4a1876b3ea`. Geometric translation, not native engine export.

## Exact local archive members

Archive: `AETHERFALL_Starfall_Greybox_V1_Blender_Handoff.zip` (5344848 bytes), SHA-256 `098e627c8c0a6a6da435d4e271de5d1a691faf7ebe6ce747af2fb9cd7b28ee71`. Member manifest `Starfall_Greybox_V1/SHA256SUMS` SHA-256 `52b1830cae2bd84c21f5fa62ef350b981159b93a0028301c9400a80dbf156047`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Starfall_Greybox_V1/Starfall_Arena_Greybox_V1.glb` | `96d9584c621fe32e0bf21d976bd0f6a6e89f6ad2edec4eec9bf1e224de6986d7` |
| collision | `Starfall_Greybox_V1/Starfall_Arena_Collision_V1.glb` | `d6c069eb8c4c77da256c460fa32472176c1ce0fd2a902986621cdce2dbbce193` |
| proxy | `Starfall_Greybox_V1/Starfall_Tank_Clearance_Proxy.glb` | `046deaf1f28961cc77e51b18d2344e4d7d2b3c5991914de828db5c37a63b0044` |
| geometry | `Starfall_Greybox_V1/geometry.json` | `9ae4d2672d51b8e58bb0f3470faeeeab905f744a607877ab7de66c216b6e566b` |
| test_receipt | `Starfall_Greybox_V1/LOCAL_GEOMETRY_TESTS.txt` | `1637ef1b561045ea3f9284dfb82ca677922d793aa4b7060521d2636ad66a44d5` |
| preview | `Starfall_Greybox_V1/Starfall_Greybox_V1_Review.png` | `e7caddf8e9cc7f252176f068dd1df375b42eb0f419ba1296c9cda1a309c10776` |
| Model orbit | `Starfall_Greybox_V1/Starfall_Greybox_Model_Orbit.mp4` | `ffc6d45bea1b41d2f259c3267132e1a7c2e64a0b0e9cdc94471d74a827e82b40` |

Original preview/video scope: VTK render of exported model (96 frames, 4 s); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 17/17, exit 0. 5 sampled route/path checks. Command: python test_geometry.py (from extracted package root).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Full amphitheatre, edge protection and moving orbital bridges pending. Landmark envelopes noncollidable. The existing Godot source and smoke script remain on PR #62; native Starfall physics not reached.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
