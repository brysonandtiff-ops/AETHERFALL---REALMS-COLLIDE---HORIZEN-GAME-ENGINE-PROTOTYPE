# AETHERFALL — AF-MAP-CANON-001: owner-approved environment master

Owner decision: 2026-12-01 (Perth). Approval is for the exact corrected v0.3 master artwork and ten-map concept baseline. The historical "proposal" and "contender" labels in the original files remain byte-for-byte intact; the owner decision in CANON_LOCK.json supersedes their review status for concept selection only. Layout drawings remain schematic, numerical dimensions/budgets are initial targets, and no model, playtest or release is certified.

## Non-negotiable source rules

- Before any level, environment, modular kit, prop, collision, material, lighting, VFX, scene or gameplay route task, identify the map ID in CANON_LOCK.json. Read the exact v0.3 PNG and both specifications in canon/v0.3/. Run python3 tools/verify_map_canon.py. Missing, changed, substituted, re-encoded or extra canonical references stop the work; do not substitute AI reconstructions, thumbnails, later exploration sheets or memory.
- Preserve all ten selected environments, their individual silhouettes, landmarks, material palettes, routes, cover identity, scale and characteristic mechanics. Use the controlling written blueprint if generated labels conflict. Protect the official ten-tank roster source named in the lock, and retain its kit uncertainty. Do not invent new hero measurements or kit approval.
- The original reference directory is immutable. Put work-in-progress art and Blender sources in separate versioned map-ID directories. Keep optimized exports in the game asset tree, not in canon. Never rename, overwrite, crop, recompress, delete or replace original source bytes.
- Visual refinements that do not change identity still need comparisons against the exact reference. For any proposed change to locked architecture, silhouette, palette, route identity, hero clearance or landmark composition, create a separately versioned proposal with before/after, reason, effect on gameplay and exact source/output SHA-256; require explicit owner approval before any canonical revision. Never auto-update the hash pins to make a check green.
- Protect the reference archive, validator, review workflow and owner policy with existing S.I.R.E. visual direction, World Art Lead, Technical Art Director, Visual QA, Evidence Custodian and independent art reviewer responsibilities. These are roles, not evidence of connected workers.

## Required per-map production review

FIND exact references and source revision -> PLAN greybox with tank clearance and permanent alternatives -> BUILD modular source -> TEST routes, spawns, cover, collision and dynamic states -> REPAIR -> RETEST -> SHOW actual Blender and Godot views -> HARDEN accessibility, device performance and sync -> PROVE -> FINISH.

At greybox, art pass and native scene acceptance, retain a versioned record under evidence/maps/<MAP_ID>/ with the canonical PNG and blueprint SHA-256, source commit, actual output hashes, same-angle reference-to-output comparison (top-down, elevations and player-eye views), deviations, reviewer decision, and genuine Blender/Godot screenshots and video when applicable. Any missing reference, visible identity drift, missing review, unapproved change or invalid hash is HOLD. An owner-approved concept is not native/runtime proof. Test the largest actual animated tank envelopes, all ten tanks, and real 5v5 before release. Preserve approved artwork and existing saves.

## Enforcement and limits

The exact source guard checks all three originals, roster order, owner metadata and directory membership. CI invokes it in the existing static-source-security job, then runs adversarial tests. This is byte integrity, not automatic artistic similarity, collision testing or gameplay proof. Independent human review of real output is mandatory. Server-side mandatory independent code-owner review and up-to-date checks must be independently confirmed; no bypass claim without evidence. A missing PNG binary is a hard failure, not permission to use a replacement. No auto-merge or release.
