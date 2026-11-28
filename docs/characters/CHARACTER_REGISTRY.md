# AETHERFALL character and weapon registry

Machine-readable asset locations and truthful source status live in `art/asset_registry.json`.

- **Existing AETHERFALL:** `CHR_Vellaris_Bloodshield`, `CHR_ThornDell`, `CHR_Dreadhull`, `WPN_Vellaris_Bloodshield` (IDs preserved; artwork not yet checked into the repository).
- **Legacy candidates:** `CHR_Korvex`, `CHR_Morrigan`, `CHR_Pixi`, `CHR_Noxis`, `CHR_Orion`, `CHR_Temporis`, `CHR_Symbion` (empty folders; no models).
- **Historic alias:** Thorndell corresponds to existing `CHR_ThornDell`; never rename the existing ID silently.

The ten character concepts reflect older owner roster selections, but the seven remaining legacy candidates need AETHERFALL-specific design approval before production. Every asset remains `reserved_no_source`; nothing is an imported rig, model or playable character. See `LEGACY_ROSTER.md` and `../legacy/README.md`.

## New required per-character contract

For every registered character, review `docs/characters/plans/<ID>.json` and `CHARACTER_WORKFLOW.md` before concept, Blender or gameplay work. The Vellaris, ThornDell and Dreadhull master references are supplied in conversation but not committed; all source/model/engine/gameplay gates remain pending. Additional proposed heroes go through `CHARACTER_INTAKE.md` and an explicit unique ID approval first.


## Active tank roster authority (29 November 2026)

The owner whiteboard is now the active selection authority: [OFFICIAL_TANK_ROSTER.md](OFFICIAL_TANK_ROSTER.md), [machine roster](OFFICIAL_TANK_ROSTER.json). This registry remains an asset-storage inventory, not a selection list. Preserve every historical ID and approval. Intake unregistered selected characters separately.

## Current owner authority — AF-TANK-CANON-002

The [official tank roster V2](OFFICIAL_TANK_ROSTER.md), [machine lock](OFFICIAL_TANK_ROSTER.json) and archived exact 42142.webp supersede all earlier membership lists. Ten tanks only; Jesterlock is official, Vellaris is [Damage (blood manipulation)](VELLARIS_CURRENT_DAMAGE_ROLE.md), Korvex excluded, Maximus Support. No additions, removals, names, role or appearance changes without explicit owner authorisation. Preserve old master art, kit history and stable IDs. Vellaris's earlier sheet remains a layout/visual reference, not an active tank kit. Run `python3 tools/verify_tank_roster.py` and the existing source tests. Native model and gameplay evidence gates remain separate.


## Latest canonical tank order and source evidence

AF-TANK-CANON-003: [official roster](OFFICIAL_TANK_ROSTER.md) and [all ten model dossiers](TANK_MODEL_DOSSIERS.md) supersede earlier ordering. Registry/intake state and actual production gates remain separate. Do not create duplicate character IDs or infer approved kits from proposals. Exact new whiteboard, six original-image ZIPs and ThornDell candidate GLB ZIP archived.
