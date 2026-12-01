# AETHERFALL — Greybox V1 master register

**Work order:** AF-MAP-GREYBOX-V1-DOCS-001 · 1 December 2026 AWST
**Project:** AETHERFALL: REALMS COLLIDE
**Executor:** Owner-authorised connected GitHub session, using exact local handoff archives and fresh isolated geometry retests. BLENDRAX/HORIZON/KRAIT/Visual QA are existing handoff responsibilities, not independently authenticated running workers.

**Status: ALL 11 LOCAL MODEL CANDIDATES DOCUMENTED; NATIVE/RELEASE HOLD.** Owner approved the ten exact v0.3 concept identities, not the finished meshes. Lava Tubes is a separate proposal and is not added to or substituted into the canon roster. All entries below describe V1, not final art or playable verification.

Parent source: `c30325950243259fafdd29f8a20361cf61d35283` on existing draft PR #62; canon prerequisite draft PR #61 `a93c22068411b61f35c2847b7269b3d7a5bded43`. See [VISUAL_CANON.md](VISUAL_CANON.md), [CANON_LOCK.json](CANON_LOCK.json), and [Starfall existing Godot work order](STARFALL_GREYBOX_V1.md). No protected source, art, gameplay, workflow, asset-registry or approval flag changes in this documentation-only change.

## Map inventory

| Slot | Map (individual record) | Design footprint (m) | Landmark target (m) | Visual nodes | Colliders | Local checks | Native |
|---|---|---:|---:|---:|---:|---:|---|
| 01 | [Atlantis — The Sunken Citadel](../../evidence/maps/MAP_ATLANTIS/greybox-v1/README.md) | 128 × 96 | 28 | 140 | 101 | 27/27 | HOLD |
| 02 | [The Awakened Sphinx](../../evidence/maps/MAP_SPHINX/greybox-v1/README.md) | 156 × 104 | 26 | 72 | 56 | 15/15 | HOLD |
| 03 | [Veil Manor](../../evidence/maps/MAP_VEIL_MANOR/greybox-v1/README.md) | 104 × 88 | 22 | 73 | 61 | 15/15 | HOLD |
| 04 | [Rift Carnival](../../evidence/maps/MAP_RIFT_CARNIVAL/greybox-v1/README.md) | 124 × 120 | 30 | 88 | 52 | 15/15 | HOLD |
| 05 | [Verdant Maze](../../evidence/maps/MAP_VERDANT_MAZE/greybox-v1/README.md) | 140 × 108 | 32 | 84 | 59 | 15/15 | HOLD |
| 06 | [Gravefall — The Cursed Fleet](../../evidence/maps/MAP_GRAVEFALL/greybox-v1/README.md) | 168 × 100 | 28 | 84 | 60 | 15/15 | HOLD |
| 07 | [Starfall Arena](../../evidence/maps/MAP_STARFALL/greybox-v1/README.md) | 144 × 144 | 32 | 88 | 83 | 17/17 | HOLD |
| 08 | [The Ossuary Deep — The Titan’s Rest](../../evidence/maps/MAP_OSSUARY/greybox-v1/README.md) | 128 × 124 | 38 | 112 | 58 | 15/15 | HOLD |
| 09 | [The Gilded Colossus](../../evidence/maps/MAP_GILDED_COLOSSUS/greybox-v1/README.md) | 152 × 108 | 34 | 82 | 66 | 15/15 | HOLD |
| 10 | [The Forbidden Archive](../../evidence/maps/MAP_FORBIDDEN_ARCHIVE/greybox-v1/README.md) | 136 × 108 | 30 | 121 | 70 | 15/15 | HOLD |
| Proposal | [Lava Tubes — The Molten Core](../../evidence/maps/MAP_LAVA_TUBES_PROPOSAL/greybox-v1/README.md) | 144 × 108 | 26 | 131 | 110 | 30/30 | HOLD |

## What was rechecked

Four original ZIP archives were read without modification. ZIP CRC, exact manifest membership and all 140 listed file SHA-256s passed. All four archives contain byte-identical copies of the three v0.3 master references. Test suites reran from fresh extracted copies: Starfall 17/17, Atlantis 27/27, remaining eight 120/120 (15 each; 70 declared routes and 4,919 sampled positions), Lava Tubes 30/30. All four process exit codes were 0. The eight-map regenerated TEST_RESULTS.json matched its archived bytes exactly. Total: **194/194 local geometry checks** (164 for locked maps + 30 for proposal), 1,075 visual nodes and 776 separate collision nodes. These are placed objects, not reusable production kit counts. Route checks use provisional 3.2 × 4.5 × 3.2 m tank proxies and 4.2 m planar footprints; the eight-map suite samples center and corners at about 1 m intervals, allowing 0.85 m slope support variation. They do not establish continuous 3D collision, actual animated hero clearance or fair gameplay.

Environment: Linux, Python 3.13.5; NumPy 2.3.5, trimesh 4.11.1, Shapely 2.1.2 (local exports/retests); VTK 9.6.2 used for original model previews. Model preview and orbit media in the packages are actual exported-mesh renders, not native Blender or Godot gameplay. This retest verifies their archived bytes, not a new native capture.

## Exact archive handoff

The four packages remain conversation/local attachments, NOT committed ZIP/GLB/PNG/MP4 files. Their SHA-256 pins identify the exact deliverables; the individual records identify actual member paths, not invented repository paths. All member hashes are in their original SHA256SUMS. [Machine-readable inventory](GREYBOX_V1_MANIFEST.json).

| Package | Bytes | Verified manifest members | SHA-256 |
|---|---:|---:|---|
| AETHERFALL_Atlantis_Greybox_V1_Blender_Handoff.zip | 5533502 | 20 | `6916238172f5c2b462509df959e5b22816ae09450c9579a4f77c5a3279d18251` |
| AETHERFALL_Starfall_Greybox_V1_Blender_Handoff.zip | 5344848 | 20 | `098e627c8c0a6a6da435d4e271de5d1a691faf7ebe6ce747af2fb9cd7b28ee71` |
| AETHERFALL_Remaining_8_Greybox_Blender_Handoff.zip | 10548865 | 76 | `1592d02dd7ea0cb2207dcc3e2587bfd62efe606387a35b0a7414799685ee0ccc` |
| AETHERFALL_Lava_Tubes_Greybox_V1_Blender_Handoff.zip | 10540961 | 24 | `4d0dede71e41e4affd8b7384bb38d0e129c564d410bfcbdc9b4fee55b9b65b93` |

## Handoff and V2 gate

1. Keep every V1 export and its hashes unchanged. Restore the exact missing master PNG in PR #61 and reconcile the existing dependent PR #62; run the existing canon guard. Do not bypass it or change hash pins. The historical [native source check](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/46548738642) passed engine import/bootstrap but failed at that missing-artwork gate before Starfall's native physics test. A record in Git does not archive the binary.
2. BLENDRAX: on the approved off-phone host, verify all archive and member hashes; import the visual GLB into a new Blender scene at 1 unit = 1 m. Keep collider and proxy collections separate; use the existing included build_in_blender.py and save to a fresh versioned .blend path. Those scripts have not been executed natively. No final .blend file claimed. Verify save/reopen, actual scale, topology, same-angle reference comparison, and owner review before V2 changes.
3. HORIZON/KRAIT: integrate only after exact-source, claim, runner, cost and independent approval gates pass. Run pinned Godot 4.7.2 native movement, collision, objectives, both spawns, permanent alternatives, camera and recovery. Start with existing Starfall source, not a decorative replacement. Other maps have local GLB proposals, not verified integrated game scenes. Complete railings and edge protection, actual tank envelopes, ramp/level seams, sightlines, controls and accessibility before dynamics. No mechanics become working merely because their markers exist.
4. Capture native Blender and genuine Godot screenshots and uncut video; bind source SHA, engine/device, commands/exits, original media hashes, human independent review, owner acceptance, real 5v5 and real target-device performance. Never use VTK orbit or generated concept images as gameplay proof. Record next variants separately under versioned map IDs; do not update canonical originals. Lava Tubes needs separate explicit owner approval before canon inclusion.

## Blockers / rollback

Missing canonical PNG in the repository, original binary upload route, authenticated native executor and independent review remain HOLD. All 11 native gameplay gates and native .blend acceptance remain NOT_RUN for these exports. Existing startup, signed runner permissions, saves and art locks remain unchanged. This document neither dispatches a specialist nor grants execution. Revert only this documentation commit if needed. No new PR, branch, merge, deployment or manual job launch.
