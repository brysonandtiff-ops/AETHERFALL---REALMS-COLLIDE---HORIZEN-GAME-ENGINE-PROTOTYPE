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
