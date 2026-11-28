# AETHERFALL — Official tank roster V3

**AF-TANK-CANON-003 — 29 November 2026 — exact ten owner-selected tanks.**

![Original owner whiteboard](../../evidence/roster/2026-11-29/originals/image-1795895585521.webp)

Owner instruction: “Lock in repo docs and all chqr info about tank models and info”. The newest whiteboard sets the exact slot order, not a redesign. Its original WebP bytes are archived (SHA-256 `b4321c3ffc6ac224fcd05dfe440fe525efcfd98132330e1e49e1a119a2c04132`). Preserve established repo spellings ThornDell, Murkfin and Tidebreaker; the handwritten labels THORDELL, MERKFIN and TIDE BREAKER are source transcriptions, not a new rename. No reserve, extra, removed or replacement hero unless explicitly owner-authorised.

| Slot | Hero | Stable ID | Visual identity |
|---:|---|---|---|
| 1 | **K.R.A.I.T.O.R** | `CHR_KRAIT` | Black graphite and crimson dragon armour; Cyan reactor and dragon-head shoulder armour; Owner-approved poster dragon mask, crimson cape and gold detailing |
| 2 | **ThornDell** | `CHR_ThornDell` | Antlered ancient tree titan; Gnarled bark, moss and massive roots; Bright lime-green cores |
| 3 | **Nyxara** | `CHR_Nyxara` | Pale silver hair and dark violet armour; Eclipse-themed purple shield and violet magic |
| 4 | **Dreadhull** | `CHR_Dreadhull` | Hooded bone-brine shipwreck guardian; Cyan lanterns and soul energy; Ossuary Dredge, wreck rigging, chains and torn burgundy cloth |
| 5 | **Murkfin** | `CHR_Murkfin` | Low four-legged aquatic predator; Large tooth-lined maw; Dark scales with cyan and magenta fins |
| 6 | **Tidebreaker** | `CHR_Tidebreaker` | Crustacean reef titan; Large orange pincers, blue shell and cyan veins; Pink coral and barnacles |
| 7 | **MAWBROOD** | `CHR_Mawbriar` | Carnivorous plant-spider; Wooden articulated legs, red trap blooms and vines; Cyan eyes and red/cyan glowing veins |
| 8 | **Kumbralo** | `CHR_Kumbralo` | Broad blue toad, gold eyes and moss; Purple mushrooms and leather harness; Spiral-marked belly; poster emission distinct from raw model |
| 9 | **Jesterlock** | `CHR_Jesterlock` | Bulky stitched harlequin puppet; Magenta, purple and blue patchwork; Gold bells, X-eye grin mask and belt |
| 10 | **Zul’Kari** | `CHR_ZulKari` | Curved layered purple chitin; Cyan and teal bioluminescence; Mantis-like claws and insectoid body |

## Visual and production authority

![Earlier owner-approved visual poster](../../evidence/roster/2026-11-29/originals/42142.webp)

The poster remains the earlier exact visual master; it does not override the new order. [K.R.A.I.T.O.R winged V3](KRAITOR_WINGED_CANON_V3.md) remains protected, with stage assignment pending. No image, ability, numerical balance, role, existing ID or mesh overwritten. Vellaris is Damage, Korvex excluded/preserved, Maximus Support; Jesterlock is official.

Read [model and character dossiers](TANK_MODEL_DOSSIERS.md), [machine dossiers](TANK_MODEL_DOSSIERS.json), [original evidence manifest](../../evidence/roster/2026-11-29/EVIDENCE_MANIFEST.json) and [previous roster history](history/OFFICIAL_TANK_ROSTER_V2.json). Six verified image ZIPs and a ThornDell candidate GLB ZIP now reside in the repository. Original viewer videos and remaining mesh source files still need transfer/verification. Source captures and board labels do not prove native rig, gameplay or release readiness.

## Owner-only change procedure

No additional, missing or reserve tanks, changed order/name/role/appearance or duplicate aliases without explicit owner authorisation. Preserve historic source, create a new versioned decision and reference hash, update guard/tests, require owner review and passing CI before merge. Agents cannot self-approve. Read the existing character workflow and PR #38 Meshy/Forge/combat board requirements. Run `python3 tools/verify_tank_roster.py` plus existing source tests. Branch protection must enforce reviews/checks; no claim of server-side enforcement before inspection. No merge/deploy/spending authorised.
