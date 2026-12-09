# Production documentation

**Start the full build here:** [../BUILD_HERE.md](../BUILD_HERE.md). The ordered work is in [production/MASTER_BUILD_ROADMAP.md](production/MASTER_BUILD_ROADMAP.md), and actual task states/dependencies live in `production/WORK_QUEUE.json`.

- `architecture/REPO_LAYOUT.md`: where code and assets belong.
- `architecture/AAA_STUDIO_ARCHITECTURE.md`: real studio-scale ownership, Unreal-to-Godot responsibility mapping and generated-data boundaries.
- `../studio/layout_manifest.json` and `../config/toolchain.json`: machine-enforced structure and truthful toolchain inventory.
- `architecture/HERO_SHOOTER_TREE_RESEARCH.md`: evidence-based Overwatch 2 and Marvel Rivals file-tree comparison and AETHERFALL's Godot-safe adaptation.
- `game-design/GAME_VISION.md`: design questions and current scope.
- `game-design/REALMS_AND_LEVELS.md`: planned level and world contracts.
- `characters/CHARACTER_REGISTRY.md`: verified character IDs and status.
- `art/ASSET_PIPELINE.md`: concept → Blender → GLB → Godot and evidence rules.
- `evidence/PROOF_REQUIREMENTS.md`: genuine capture requirements.
- `production/DEFINITION_OF_DONE.md`: stage and feature proof gates.
- `production/HANDOFF_AND_RECOVERY.md`: repairs, blockers, safe parallel work, and future agent/team handoff.
- `production/TEST_MATRIX.md`: full functional, security, performance and device test path.
- `production/DECISIONS_AND_RISKS.md`: explicit owner decisions needed, risks and mitigations.
- `production/RELEASE_AND_OPERATIONS.md`: signed builds, rollback, and live-operations procedures.
- `production/CONTENT_HANDOFF.md`: complete concept → Blender → Godot → QA asset acceptance.
- `production/BUILD_TRAINS.md`: feature/integration/candidate/release handoffs and nonoperational boundaries.

All unfinished or unconfirmed features remain proposed, not built. Changes to visual canon require owner approval.

- `characters/CHARACTER_WORKFLOW.md`: mandatory Vellaris-plus per-character sheet and real production gates.
- `characters/plans/<ID>.json`: exact recorded status/provenance for every registered character.
- `characters/CHARACTER_INTAKE.md`: unresolved hero briefs, spellings and approval decisions.
- `characters/PRODUCTION_TRACKER.md`: initial snapshot only; records are authoritative.

- `characters/CANON_LOCKS.json` and `characters/VISUAL_CANON_LOCK.md`: exact approved source/provenance, visual template, character locks and failure rules.
- `characters/DRIFT_REVIEW_TEMPLATE.md`: source-to-output comparison required before a proposed visual variant becomes canon.
- `architecture/MAIN_BRANCH_LOCK_SETUP.md`: required GitHub admin ruleset and honest protection status.

- `art/BLENDER_RAW_SCULPT_TO_GAME_READY.md`: owner-directed, canon-safe five-stage Blender cleanup → retopo → UV/PBR → rig → Godot handoff standard for 1P/3P hero shooter characters; use `art/templates/BLENDER_HANDOFF_TEMPLATE.json` and `tools/validate_blender_handoff.py`.
