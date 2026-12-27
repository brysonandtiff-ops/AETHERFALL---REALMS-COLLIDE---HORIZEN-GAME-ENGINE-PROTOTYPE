# Godot 4.8 migration — 27 December 2026

**Status:** review candidate. Not a release certificate. The owner chose Godot 4.8 as the engine target on 27 December 2026.

- Base: PR #72 head `1767b38b6c7b9c00d965e546726227fdba2c35ce`
- Tested engine-change commit: `43d2bed518b9ad777052ab6854c95bb1df1680e7`
- Engine: `4.8.stable.official.6b1d9928d`, Linux x86-64. The archive matches the official `SHA512-SUMS.txt`; its SHA-256 is `df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893`.

## What changed

The CI download and checksum, evidence tools, LAN checker, matching test fixtures, project feature tag and current instructions name 4.8. No gameplay, art or canon file changed. Dated 4.7.2 records are unchanged. The CI job ID `native-godot-4-7-2-smoke` keeps its old name because the branch-ruleset documents list it as a required check.

## Results on 4.8

| Check | Result |
| --- | --- |
| `tools/validate_structure.py` | PASS (static only) |
| Python unit tests | 238 OK |
| `tools/unbound_reach_evidence.sh` in `prepare` mode, tested commit | exit 0: import, boot, 31 native suites |
| All 37 `game/tests/*_test.gd` suites, base source | 37 pass, headless |
| Two-process loopback LAN, tested commit | both cases pass |
| `starfall_league.gd` probe, base source, 12 matches per arena | 24 of 24 finished, 0 timeouts |
| Imported GLB animation lengths and track counts, 4.8 against 4.7.2 | identical |
| Full rendered match, base source, Starfall, Solsera, Standard | finished 100–37 in 2:13; record saved |

The rendered match ran the normal main scene. A test-only script outside this repository sent window mouse and keyboard events and read game state to choose them. It is not human input. Rendering used Mesa llvmpipe at 854×480, so it gives no frame-rate evidence. The video is held outside the repository, SHA-256 `fdbbecb5b757b091b3b71fdcfdf5937ca2200e2c4f32579421989942de62fac9`.

## Findings, not changed

1. **One-sided matches.** 12 of the 24 probe matches ended with the losing side on 0 points: 4 of 12 in Starfall Crossing and 8 of 12 in Vesper Crown. This is a balance decision for the owner.
2. **Audio objects reported at exit.** Quitting shortly after a match can report leaked audio playback objects. 4.7.2 reports the same. The process still exits 0.

## Not run

- The graphical CI capture groups on 4.8. `kraitor-motion` and `syphra-motion` were started locally and stopped at a time limit, so they have no result.
- Physical controllers, touch, phones, GPU frame rate and LAN between two machines.

## Rollback

Revert the commits on this branch. The project returns to the 4.7.2 pins.
