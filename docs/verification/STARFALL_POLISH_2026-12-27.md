# Starfall and Vesper combat polish — 27 December 2026

**Status:** Concept boards approved by the owner. The code is still in review. Not a release certificate and not a claim of parity with any commercial game.

- Base: `claude/godot-4.8-playtest-20261227` (Godot 4.8)
- Tested code commit: `403d848909754cafbc071b7b6128076a6fada517`

## What changed

- **Readability:** a thin red silhouette on opponents, drawn as a material overlay. Imported models and their materials are unedited. Distant opponents show a bar without a name. Health bars gain 25-point notches and a damage trail.
- **Feedback:** separate marks and original sounds for critical hits, eliminations and enemy ultimates. Elimination and assist banners. A four-line kill feed.
- **HUD:** both teams beside the score with health, respawn timers and ally ultimate readiness. A prompt when the player's ultimate is ready.
- **Visual clarity:** ultimate volumes thin out when the camera stands inside them.
- **Respawns:** 3.6 s instead of 5 s while the enemy holds the ward, then up to 1.6 s shorter when behind or longer when ahead. Health, damage and scoring are unchanged.

## Results on Godot 4.8

| Check | Result |
| --- | --- |
| `tools/unbound_reach_evidence.sh` in `prepare` mode, tested commit | exit 0, 32 native suites |
| Python unit tests | 238 OK |
| Two-process loopback LAN | both cases pass |
| 80 bot matches, same seeds, two difficulties | losing side on 0 points: 37 before, 14 after |

| Arena, difficulty | Shutouts before | Shutouts after |
| --- | --- | --- |
| Starfall, Standard | 4 of 20 | 1 of 20 |
| Starfall, Veteran | 6 of 20 | 1 of 20 |
| Vesper, Standard | 9 of 20 | 4 of 20 |
| Vesper, Veteran | 18 of 20 | 8 of 20 |

## Open

- Vesper Crown on Veteran is still one-sided too often.
- SIRE-ART-INFO-001: two boards and plans now exist for the HUD and effects (`docs/art/plans/`). They were made after the code. The owner approved both on 27 December 2026; see below.
- Not run: human playtest, GPU frame rate, phones, controllers, two-machine LAN and the graphical CI capture groups.

## Owner approval

On 27 December 2026 the owner was asked whether they approve both v0.1 boards and answered "I do", in the working chat. The approval covers these exact files as concept boards. It does not approve a merge, a release or runtime quality.

| Board | SHA-256 |
| --- | --- |
| `UI_StarfallMatchHud` v0.1 | `630a200a7adba5ee0bcc61da34207d1718a8f8bc537262c041b129dd479b9af4` |
| `VFX_StarfallReadability` v0.1 | `38829a8256c698ab4617e0b10fd9dcddbe2d9ce544c56969091281ccfc94dda9` |
