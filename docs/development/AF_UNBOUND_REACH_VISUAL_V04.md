# AF-RANGE-VIS-004 — Textured stone and architectural fidelity (proposal)

**Project:** AETHERFALL: REALMS COLLIDE
**Scope:** The Unbound Reach practice range, existing draft PR #34
**Owner direction:** Upgrade visual detail and quality in the real playable game, not a generated replacement screenshot.
**Status:** PROPOSAL_PENDING_OWNER_REVIEW — no canonical art or shipping claims.

## FIND
The previous authentic Godot screenshot has pastel, largely untextured blockout stone; it already provides a recognisable bridge, gate, four beacons and a working training encounter. The previous visual pass was source commit \`562b006c9548dc3c433006b9f8e55555e960c2c2\`. The approved game identities, gameplay corridors, phone controls, lore and original Meshy sculpts are out of scope.

## PLAN AND BUILD
1. Add \`game/scripts/levels/reach/surface_paint.gd\`, a small deterministic tileable procedural masonry generator. It makes one **real Godot ImageTexture** for stone albedo at 128 × 128 on the low tier and 256 × 256 on the high tier, with optional high-quality normal-map detail. No external images, paid APIs, random live network dependency, third-party textures or style imitation.
2. Apply the textured StandardMaterial3D to the existing bridge/stone/ruins in \`valley.gd\`. Triplanar UV coordinates follow the real mesh instead of a decorative overlay; existing StaticBody3D colliders and input are unchanged.
3. Extend \`visual_upgrade.gd\` with art-only \`ArchitecturalRelief\`: carved parapets, stained-glass tower windows, slim gold tracery, gemstone crowns, floor compass marks and optional distant sky ornaments. No physical collision, no script-based damage and no cloned AETHERFALL hero art.
4. Preserve low and high quality selection and all pre-existing named gate/beacon/bridge/cliff layers. Repeated geometry is instanced where possible.

## TEST / REPAIR / RETEST
- Test-first \`tests/range/visual_fidelity.gd\` checks actual runtime material ImageTexture pixels, triplanar UVs, high-tier normal maps, geometry, collision-free decorations and low/high art budgets.
- The new test **failed on the prior runtime** because it had flat materials and lacked the new architecture. A typo in the first test draft was fixed before confirming the expected RED failure.
- Real Termux native Godot 4.7.stable checks for both tiers passed after implementation: **low 138 visual details / 78 draw nodes / 0 additional lights**, **high 245 visual details / 117 draw nodes / 2 additional lights**. These are script-maintained visual counts, **not actual GPU draw-call/FPS measurements**.
- The original 15 gameplay checks, 17 synthetic touch checks and both previous art-pass checks remain passing on phone Termux. Repository structure validator passed; Python unit suite exited 0 but some fixture-based tests print documented HOLD messages about missing prior source screenshots. These are not visual release proof.
- Official Linux Godot 4.7.2 CI must independently verify the new asset import, texture generation, gameplay, WebGL/HORIZEN export and real software-rendered before/after screenshots/video.

## SHOW / HARDEN / PROVE
Archive genuine native Godot viewport frames and short video **from the exact new commit**. Compare real previous/updated frames at matched views, not generated concept art. Keep this as a source-linked draft until owner reviews the visual and hardware performance.

## Remaining limitations
No hero-specific original Meshy models or animations added; full photo-real PBR asset pipeline, landscape environment gameplay lighting review, full 4:3 final environment board, physical Android GPU FPS/battery testing, Xbox controller acceptance, PvP match map and owner signoff are not established. The texture is procedural and clearly not a licensed photogrammetry scan. Original Vellaris, ThornDell, Dreadhull and all canonical files remain untouched.
