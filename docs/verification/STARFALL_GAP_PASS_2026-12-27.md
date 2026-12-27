# Starfall gap pass — 27 December 2026

**Status:** in review. Not a release. New visuals and all hero lines await owner approval.

- Base: `claude/feel-pass-20261227` at `2444dd5`
- Tested code commit: `745221a`, Godot 4.8

## What changed

- **Motion:** every match hero has a 0.95 s weighted fall. Models lean into movement, settle on landing and recoil from hits. Five heroes also use their authored flinch, defeat and victory clips. No model or clip file changed.
- **Hero lines:** 36 temporary lines for 12 heroes, with captions. Eleven heroes use the open Kokoro v1.0 speech model (Apache-2.0); Lockjaw is synthesised noise. Text, casting and gendered voices are placeholders.
- **Lobby and settings:** the chosen hero stands in the lobby. New settings cover effects, music and voices volume, captions, and a red, yellow or white enemy outline.
- **Hero hub:** footsteps and landings.
- **Focus calls:** a touch button, and LAN support. The host checks every guest call. Opponents never see each other's calls. The LAN version is now 601, so both players need the same build.

## Results

| Check | Result |
| --- | --- |
| `tools/unbound_reach_evidence.sh` in `prepare` mode, tested commit | exit 0, 34 native suites and loopback LAN |
| Python unit tests | 238 OK |
| All 40 native suites, before the fall was added | 40 of 40 |
| Windows package run through its `.pck` on Linux | menu loads and a match runs for 22 s |
| Hero lines read back by a speech recogniser | 32 of 33 spoken lines have the right words, two of them with repeats |

## Open

- Final models and hand-made animation need artists and canon approval.
- Actor recordings. Replace a file in `game/audio/voice/heroes/` to recast a line.
- Murkfin's ultimate line may be hard to understand.
- The Windows package has not been run on Windows.
- Not run: human playtest, GPU frame rate, phones, physical controllers, two-machine LAN, graphical CI on this commit.
