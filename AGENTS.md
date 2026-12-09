# AETHERFALL — Agent and Contributor Work Order

## ART-STYLE HARD STOP — AF-ART-STYLE-20261126-V1 (no drift)

The **two exact owner-uploaded primary infographic sheets** are mandatory style references: Vellaris `39403.png` SHA-256 `4d100d50cf0769da47cbe1b782deeb842d15a11c1c46a08f8bd5bd090fa34939`, Korvex `39412.png` SHA-256 `ff352a079685864ced7bbc255a81f73060847156ac24f74edbc2883dd348621b`. Read `docs/art/MASTER_ART_STYLE_LOCK.md`, `docs/art/ART_STYLE_LOCK.json`, `docs/characters/VISUAL_CANON_LOCK.md` and character-specific original **before** any new character concept, model or key art. The supplied 39401.jpg roster screenshot is a **composition reference only**, never permission to rename the game to NEXUSFALL or approve its roster.

Full 4:3 Vellaris/Korvex-grade infographic sheets require all 11 layout panels; a cinematic portrait with a black background is **only key art, not a substitute**. Preserve unique faces, silhouettes, colours, materials, props and abilities rather than styling every hero as Vellaris. New images are proposals with locked style/source SHA-256 sidecars, human side-by-side review, and no self-approval. Run `python3 tools/verify_art_style_contract.py` in addition to existing source/native smoke tests. Never claim that static style metadata checks can recognize artistic fidelity or verify Godot/Blender runtime.

## CANON HARD STOP — run before ALL character artwork or model tasks

**Do not begin a canonical Vellaris, ThornDell or other approved character render unless the exact owner-approved reference image is supplied to that run and the lock file has been checked.** Read docs/characters/VISUAL_CANON_LOCK.md and CANON_LOCKS.json before generating, describing, converting, modelling or accepting output. New render = PROPOSAL_PENDING_OWNER_REVIEW until original-to-candidate evidence and explicit owner signoff. Never replace approved images, assume missing references, copy Vellaris character details to another hero, or silently resolve Korvex/Corvex or Razor/Raven variants.


**Project:** AETHERFALL: REALMS COLLIDE
**Goal:** Build the game in this repository without changing approved visual canon or making false completion claims.
**Authorised executor:** The owner and specifically authorised S.I.R.E. / GENESIS AI / HORIZON development tools with verified repository and runner access. This file does not grant a new agent or connection.
**Current status:** Scaffold only. Gameplay, assets, native Godot/Blender execution and device evidence are NOT VERIFIED.
**Acceptance for this work order:** Versioned folder layout; Godot 4 project and startup scene; accurate asset registry; offline validator; linkable commit. Native-engine/gameplay verification remains a separate gate.

## UNIVERSAL INFOGRAPHIC-FIRST DESIGN LOCK — ALL VISUAL ASSETS

**SIRE-ART-INFO-001:** Before planning/approving a new character, weapon, object, prop, creature, vehicle, building, level, realm, environment, VFX, UI/HUD or other visual feature, create the corresponding complete 4:3 AETHERFALL-branded infographic board in the owner-approved Vellaris presentation format. Read `docs/art/UNIVERSAL_INFOGRAPHIC_STANDARD.md`, `docs/art/INFOGRAPHIC_POLICY.json` and `docs/art/INFOGRAPHIC_PLAN_TEMPLATE.json`. The master reference is the owner's `39403.png` upload (actual WebP, SHA-256 pinned in `docs/characters/CANON_LOCKS.json`); reuse **layout only**. Honour each character's own approved source and do not make new concepts canonical without owner review. Non-visual source changes do not need decorative boards. Infographic = concept plan, **not** runtime evidence. The full S.I.R.E. law resides in the existing SIRE engineering-laws repository; this AETHERFALL adoption is pending review/merge.

## Working rules

1. Inspect current files, branch, canonical references and dependencies before modifying.
2. Follow FIND → PLAN → BUILD → TEST → REPAIR → RETEST → SHOW → HARDEN → PROVE → FINISH.
3. One source of truth for each asset: editable art in `art/`; exported engine imports in `game/assets/`.
4. Respect art locks, original artwork, ownership and licensing. Never replace approved art with a concept or placeholder.
5. Preserve existing files, drafts, Godot UIDs, saved games and history. Prefer small, reviewable source changes.
6. No invented agents, evidence, gameplay, external service connections, passing tests or deployment results.
7. Do not create new paid dependencies, merges, deploys or releases automatically.
8. Use `python3 tools/validate_structure.py` for structural checks; engine and device verification need a real runner.
9. For 3D assets, record native Blender four-angle renders, topology/UV/rig checks, genuine Godot import and animation tests, hashes and full-length video when applicable.
10. Capture real runtime screenshots/video only from a real engine or device, and tie them to the exact source commit.

## Evidence reporting

Report WHAT HAPPENED → WHY IT MATTERS → WHAT WAS FIXED → WHAT WAS VERIFIED → WHAT REMAINS. Include files/commit, actual tests and exit codes, risks and rollback, and never promote 'placeholder' to 'playable'.

For upstream governance consult the existing S.I.R.E. repository's canonical engineering laws and game-production pipeline; links here are guidance only and do not assert those external controls are connected.

## Source migration, truth and hardening

- Shadowspire is a legacy concept source; no owned standalone Shadowspire repository is currently verified. Do not delete third-party repositories or unreachable local original Unreal/Godot source.
- Vellaris Bloodshield, ThornDell and Dreadhull (Bonebrine Reaver #07, Ossuary Dredge) are AETHERFALL-approved concepts. Seven other reserved character IDs represent historical selected *Shadowspire* hero concepts, not playable models or automatic new AETHERFALL approvals.
- Protect original art, model versions, file paths, local saves and reference history. Do not fabricate assets or runtime media to fill missing source.
- `tools/validate_structure.py`, adversarial tests and actual Godot headless CI are mandatory source-level gates. Only genuine graphical/native engine and actual device captures can establish visual acceptance. Never claim a playable game from a headless placeholder.
- No new paid APIs, merges, deployments or destructive repository operations without the relevant independent evidence and owner authorisation.

## Character standard and non-negotiable review

Every future AETHERFALL character (including DPS, support, enemy, boss and NPC) requires a registered asset ID and matching plan under `docs/characters/plans/`. Follow `docs/characters/CHARACTER_WORKFLOW.md` (Vellaris completeness plus proof), preserve owner-locked visual identity and hero-unique kits, and never clone shields across tanks. A concept image is not a model or engine proof. New role/approval or Corvex/Korvex alias changes require owner review. CI and code-owner review must not be bypassed.

## HARD STOP: visual canon and drift protection

Before every approved character generation, illustration, blockout, model, import or update, inspect the exact owner-approved source image and read docs/characters/VISUAL_CANON_LOCK.md plus CANON_LOCKS.json. Never generate an alleged canonical image from memory or a paraphrase. New images are unapproved proposals until owner source-to-output comparison. Preserve original image bytes/hash, approved silhouettes, unique weapon/focus and hero role/kit. Use Vellaris board layout as the presentation style, not as a universal bloodshield or hero template. Never silently resolve Corvex/Korvex or conflicting Razor/Raven weapon variants. Source-level CI tests are not artistic similarity or engine proof.

## HARD STOP: one-of-one character originality (AF-CHAR-ORIGINALITY-001)

Every new or revised character, including all heroes, enemies, bosses, NPCs, summons and skins, must satisfy the originality gate in `docs/characters/CHARACTER_WORKFLOW.md`. Reuse only the approved AETHERFALL presentation language, not another character's identity. Do not copy a recognisable character from AETHERFALL or an external game, film or franchise, or submit a recolour, reskin, kitbash or renamed clone as a new character. Compare actual available roster references before promotion, document meaningful differences and missing references, reject unresolved visual collisions, and obtain owner review. Never alter locked character art to satisfy the new rule without explicit approval. No automated or AI assertion of originality substitutes for human visual comparison.

## BLENDER ART TEAM — owner-directed game-ready handoff law (AF-ART-BLENDER-001)

All raw AI sculpt → approved character conversions must follow [the detailed Blender 1P/3P production SOP](docs/art/BLENDER_RAW_SCULPT_TO_GAME_READY.md) and its [per-asset evidence checklist](docs/art/templates/BLENDER_HANDOFF_TEMPLATE.json). Source geometry, locked reference hashes, retopology, UV/PBR maps, weights/animation, separate viewmodels and authentic Godot imports are mandatory before a game-ready claim. The offline `tools/validate_blender_handoff.py` gate checks that manifest stage PASS, file hashes and GAME_READY claims are not unsupported; it **does not** validate meshes, art style, native render, runtime gameplay, licence legitimacy or human approvals. No automatic source overwrite, canon promotion or evidence fabrication.

**Handoff hardening:** Also follow `docs/art/BLENDER_EVIDENCE_HARDENING.md` before marking any Blender handoff stage `PASS`, `READY_FOR_OWNER_REVIEW` or `GAME_READY`. Original raw GLB files belong only in registered character `art/blender/characters/<CHR_ID>/raw/` archives, never mixed with finished runtime exports. These are source integrity gates, not evidence of engine execution.
