# Production documentation

- `architecture/REPO_LAYOUT.md`: where code and assets belong.
- `game-design/GAME_VISION.md`: design questions and current scope.
- `game-design/REALMS_AND_LEVELS.md`: planned level and world contracts.
- `characters/CHARACTER_REGISTRY.md`: verified character IDs and status.
- `art/ASSET_PIPELINE.md`: concept → Blender → GLB → Godot and evidence rules.
- `evidence/PROOF_REQUIREMENTS.md`: genuine capture requirements.

All unfinished or unconfirmed features remain proposed, not built. Changes to visual canon require owner approval.

- `characters/CHARACTER_WORKFLOW.md`: mandatory Vellaris-plus per-character sheet and real production gates.
- `characters/plans/<ID>.json`: exact recorded status/provenance for every registered character.
- `characters/CHARACTER_INTAKE.md`: unresolved hero briefs, spellings and approval decisions.
- `characters/PRODUCTION_TRACKER.md`: initial snapshot only; records are authoritative.

- `characters/CANON_LOCKS.json` and `characters/VISUAL_CANON_LOCK.md`: exact approved source/provenance, visual template, character locks and failure rules.
- `art/AETHERFALL_STYLE_CANON.md`, `art/AETHERFALL_STYLE_CANON.json`, and `art/STYLE_DESIGN_BRIEF_TEMPLATE.md`: **owner-locked third image 39403.png** determines new AETHERFALL visual design; source and owner review required.
- `characters/DRIFT_REVIEW_TEMPLATE.md`: source-to-output comparison required before a proposed visual variant becomes canon.
- `architecture/MAIN_BRANCH_LOCK_SETUP.md`: required GitHub admin ruleset and honest protection status.

- `art/BLENDER_RAW_SCULPT_TO_GAME_READY.md`: owner-directed, canon-safe five-stage Blender cleanup → retopo → UV/PBR → rig → Godot handoff standard for 1P/3P hero shooter characters; use `art/templates/BLENDER_HANDOFF_TEMPLATE.json` and `tools/validate_blender_handoff.py`.
