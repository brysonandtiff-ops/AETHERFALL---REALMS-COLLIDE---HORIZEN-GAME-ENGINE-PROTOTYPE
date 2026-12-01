# Gravefall — The Cursed Fleet — Greybox V1

**Map ID:** `MAP_GRAVEFALL` · **Concept status:** LOCKED_CONCEPT_BASELINE_ONLY

**Status:** Local exported geometry and fresh geometry checks passed. Native Blender/Godot, independent visual acceptance and release HOLD. See [master register](../../../../docs/maps/GREYBOX_V1_INDEX.md) and [machine manifest](../../../../docs/maps/GREYBOX_V1_MANIFEST.json).

## Design and scope

Linked shipwreck decks, cursed-cargo escort markers, captain court bypass and permanent lower wharf.

Proposed mode: Escort. Design boundary 168 × 100 m; landmark elevation target 28 m (above ground datum, not full vertical extent). Measured visual footprint 168 × 100 m; highest exported vertex 28 m. 84 placed visual nodes, 60 collider-intent nodes, 1624 placed visual triangles, 6 nominal ramps/sloped sections, maximum nominal slope 11.634°. 3 objective/checkpoint markers. Unit metres, glTF/Godot Y-up; Blender import converts to Z-up. This is not an actual hero measurement or native collision configuration.

Exact v0.3 locked master and written specification; local proposed geometry. No claim of integrated Godot level.

## Exact local archive members

Archive: `AETHERFALL_Remaining_8_Greybox_Blender_Handoff.zip` (10548865 bytes), SHA-256 `1592d02dd7ea0cb2207dcc3e2587bfd62efe606387a35b0a7414799685ee0ccc`. Member manifest `SHA256SUMS` SHA-256 `d4fa1aac1b44d16396496099e6ea8a65db11a52f7aa3a4fe99bc0e6a20cf52ba`. These files exist inside the local handoff ZIP; this repository record does NOT upload them.

| Role | Archive member | SHA-256 |
|---|---|---|
| visual | `Gravefall/Greybox_V1.glb` | `61e7d719a5f8a9198219c32525e8737cecf84837160103fc60aca291c895d146` |
| collision | `Gravefall/Collision_V1.glb` | `17e22001a4bc4402ff7626c28f7f891967e90bc96b72c050d4245353a366b801` |
| proxy | `Gravefall/Tank_Proxy.glb` | `f7d5a4c64ac8e3e2f27ac6a9a7f0b853434281951d981e30098b1991e20f4c33` |
| geometry | `Gravefall/geometry.json` | `8ef3e927c58e6b5ff3a59a841144ad01294f667050a9a8d373764d4ed23c6f93` |
| test_receipt | `Gravefall/geometry_tests.json` | `0e2d8add6aa58b9ebf99f10ea5b08d3bde8c066ca770c4bda514c646f25b3f51` |
| preview | `Gravefall/Model_Isometric.png` | `b072b4c5f361332e3017f688913b1b3690eebce02402b08bba7b8c1b6a2c9f1b` |
| Shared eight-map orbit | `Remaining_8_Maps_Model_Orbit.mp4` | `d832bd13206568ddebed217b69d6938a5d944e0a54b3b5af2d6672ac21aa5a05` |

Original preview/video scope: VTK render of exported model (192 frames, 16 s, shared reel); not native gameplay. Local archive integrity verified, not new video capture. Original three map reference SHA-256 pins: see master manifest and unchanged CANON_LOCK.json. 

## Fresh verification — 1 December 2026 AWST

Local tests: 15/15, exit 0. 8 sampled route/path checks; 658 sampled positions. Command: python test_remaining.py <extracted_archive_root> (shared 8-map suite).

The tests use exported meshes and analytic/sampled clearance; they cannot prove native collisions, full 3D sweeps, safe edges, actual tank envelopes, human visual approval, multiplayer or performance. The provisional proxy is 3.2 × 4.5 × 3.2 m and the clearance footprint 4.2 m. No native .blend creation/save/reopen, native game playtest or real device capture ran for this record.

## Remaining gate / V2

Dock gangplank and cargo cart are inert; payload rules and safe docking pending. Correct locked name/dimensions; not Graveharbor or 128 × 100 m.

Preserve exact V1 bytes and approved art. Keep binary archive/restoration and native acceptance on the existing work orders. Before any new geometry variant: independent reference comparison, safe permanent routes, actual Blender import/save/reopen, Godot 4.7.2 actual movement/collision/objectives/recovery, largest animated hero clearance, genuine source-bound media and owner review. V2 is a separate version, not permission to replace V1 or alter canon. See master register for common blockers. 
