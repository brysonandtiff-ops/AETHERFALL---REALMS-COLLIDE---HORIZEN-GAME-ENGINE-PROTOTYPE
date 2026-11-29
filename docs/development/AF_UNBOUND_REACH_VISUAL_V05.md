# AF-RANGE-VIS-005 — Rift geology, distant foliage, atmosphere (development draft)

**Project:** AETHERFALL: REALMS COLLIDE
**Scope:** existing Godot 4.7 practice range The Unbound Reach, PR #34 only.
**Authorised executor:** connected GitHub and Remote Desktop Commander tools.
**Status:** PROPOSAL_PENDING_OWNER_REVIEW; original visual masters and Meshy models protected.

## WHY / DESIGN
V04 brought actual masonry textures, geometric trim and real shader/normal variation but its rift edges remained blocky. This small extension adds scene depth without reworking the playable level, moving spawns, interfering with any hero or using generated concept art as proof.

New runtime details:
- Real faceted, vertex-coloured 3D rock mesh on **both sides of the broken rift**, deterministic noise-sculpted profiles, below the walkable bridge and beyond its x-clearance.
- Distant instanced floating crags and rooted violet shrub clusters, separate from game obstacles.
- Adjusted dusk lighting, atmospheric perspective and ambient colour so stone relief is readable without extra point lights.
- Existing bridge, holograms, target gallery, three neutral rigs, touch input, game bootstrap and canonical hero art unchanged.

## QUALITY & PERFORMANCE LIMITS
LOW: 480 generated terrain triangles, 31 instanced distant props, 4 new draw nodes (script-level node count; not verified GPU draw calls), no extra lights. HIGH: 1,920 generated terrain triangles, 68 props, same 4 new draw nodes, no extra lights. This is **visual-only scenery**: no CollisionObject3D or CollisionShape3D. It is not a full physical sculpted landscape or a measured phone FPS claim. Follow existing GPU/mobile constraints.

## TESTING CONTRACT
- Failing native test first: TerrainDepth not present in V04; native engine reports FAIL and nonzero exit. Lighting contrast assertion also failed before update, then passed.
- Native test \`tests/range/terrain_depth.gd\` checks geometry on both sides, 24m longitudinal coverage, bounded triangle/instance counts, collision-free props, old practice arena still READY, stronger and bounded real Godot world environment settings.
- CI shall test LOW and HIGH modes on official Godot 4.7.2. Other existing smoke tests and genuine gameplay capture must remain passing.
- Updated recording \`tests/range/capture.gd\` shows an **actual Godot camera** turned toward the west cliff after the escort resets, saving \`terrain-west.png\`; the player control and win/loss verification remain real.
- Genuine native and browser captures should be linked to exact SHA and rendered visibly for owner evaluation, never substituted with AI-generated art.

## LIMITATIONS
SIRE and project canonical art + names remain pinned. Real phone GPU, thermal/battery, actual touch-screen capture, controller hardware, approved final 4:3 environment infographic, Meshy-ready characters, full range and full match map remain HOLD. Original scaffold and main branch are not promoted automatically.
