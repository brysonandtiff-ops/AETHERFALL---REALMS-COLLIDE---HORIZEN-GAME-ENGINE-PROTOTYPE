# AF-MAP-STARFALL-001 — Starfall Arena greybox V1

**Project:** AETHERFALL: REALMS COLLIDE
**Map:** MAP_STARFALL, selected as the first native greybox because its concentric routes and mirrored spawn approaches provide a useful initial tank/Control layout test.
**Executor:** ChatGPT using the connected repository and local source/plan checks. Existing HORIZON/World Art/Technical Art/Visual QA roles are handoff responsibilities, not independently authenticated running agents.
**Status** — At Starfall commit `442a415b2ef0b2f3ce261fb64f00c8302651e260`, Godot 4.7.2 passed the V1 and V2 fixed route checks. The run also passed the V2e import and V2 graphical capture steps. Independent visual review and physical-device acceptance remain open. [Native CI run](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/46622079290)

**Parent** — Map canon PR #61 archived the original master PNG in commit `5bcdcae369b09650127b6ef860a7dc0bfe452632`. The Starfall branch includes the same image. Run `python3 tools/verify_map_canon.py` to check the image, written specification, and blueprint against their pins.

**Scope:** Separate opt-in Godot scene, procedural collision geometry, two selectable spawn rooms, four permanent approach routes, 12 m outer and 10 m inner lanes, central dais and north/south rotating objective markers, 3.2 x 4.5 m adjustable proxy, manual movement, camera overview, team swap, score and fall reset. No final art, hero model changes, networking, paid services, main-scene replacement, merge, deployment or APK installation.
**Design choice:** 144 x 144 m maximum footprint, 32 m nonwalkable landmark envelope, 3 m elevated walkable decks, 13.5 m horizontal ramps with 12.53 degree slope. All are initial greybox dimensions, not measured hero dimensions or canonical revisions.
**Files:** game/scenes/levels/arenas/starfall_greybox.tscn, game/scripts/levels/starfall_greybox.gd, game/tests/starfall_greybox_smoke.gd. Existing project startup unchanged. Open the scene in the approved Godot editor and run the current scene only after the reference gate passes.
**Input:** WASD / on-screen buttons (actual phone input unverified), T switch team, R respawn, Tab overhead view. Stand on the highlighted point for 2 seconds to score and rotate objectives. No fighting AI or simultaneous teams.
**Local analytic checks:** 4/4 planar spawn-exit route tests with 4.2 m swept square, 115.38 m route lengths; north/centre/south path, slope, footprint and direct centre-spawn planar sight-screen tests pass. This is analytical geometry, not native physics, gameplay, spawn safety or actual tank verification. Geometry source SHA-256: 19638d4ea718f2c61eec227c363354c4dbef583cd867f8c85f0fc07b80fd8844.
**Native acceptance** — The scripted proxy traversed both exits from each spawn, ascended the ramps, scored and rotated the objective, hit the spawn screen, and recovered from an injected fall. The native run used the proxy dimensions above. Actual tank-envelope checks, full spawn sightlines and edge protection, camera accessibility, touch/controller input, dynamic bridges, real 5v5, and device performance remain open.

[Watch the complete scripted V2 route test and read the capture receipt](../../evidence/godot/starfall-v2-20261213-442a415/README.md).

**Rollback:** discard isolated feature branch/close PR. Preserve the canonical source files and all other branches, assets and saves.
