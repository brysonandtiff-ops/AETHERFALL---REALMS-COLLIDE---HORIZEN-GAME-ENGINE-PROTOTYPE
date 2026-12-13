# Starfall Crossing · Aetherfall 0.5.23

## Play a match

Open `game/project.godot` in Godot 4.6.3. Wait for the asset import, press **F5** and select **Bot Match** on Home. Pick a portrait, read the five abilities, set enemy difficulty and select **Start match**. Solsera on Relaxed is a good first match. Hold the primary attack on a visible opponent. Mark them with **F** and follow up with **E** when two enemies group up.

You play for **Azure** with two bots against three **Rose** bots. Each side has a tank, a damage hero and a support. The game runs locally. This version has no network session, matchmaking, accounts or ranking. It leaves the existing 32-hero practice roster and training routes available separately.

| Action | Keyboard and mouse | Standard gamepad | Touch |
| --- | --- | --- | --- |
| Move and sprint | WASD, hold Shift | Left stick, hold LS | Drag left side, extend to run |
| Look and focus | Mouse, hold right button | Right stick, hold LT | Drag right side to look |
| Primary | Hold left button or R | Hold RT | Hold the first skill and drag to aim |
| Skills | Q, E, F | LB, RB, B | Tap the three middle skills |
| Ultimate | G | D-pad up | Tap the last skill at 100% |
| Jump | Space | A | Jump |
| Change camera | V | Press RS | View |
| Pause and score | Esc | Start | II |

### Win the ward

A three-second countdown precedes play. Enter the gold floor seal and keep the other team out for 2.25 seconds to capture it. Your team then earns a point every 0.4 seconds, even if you leave the seal. One opponent can stop the scoring. With both teams present, capture and scoring pause. The colour of the seal, team name and two score bars show who holds the ward.

Reach 100 or lead at the end of 2 minutes 30 seconds. Overtime continues while tied, contested or while the trailing team is alone on the ward. The match ends when the leader has a clear result. Eliminations create opportunities to capture. Only control earns points.

Respawn takes three to five seconds. Teammates who fall close together can return together. Protection lasts up to 2.25 seconds and ends when you cast. Charge builds over time, on the objective, through damage and by healing teammates. It survives respawns. The results show kills, deaths, damage, healing and seconds on the ward. **Rematch** keeps your hero and difficulty. **Heroes** returns to selection. **Home** leaves the match. Results do not award training seals or write match data.

## The routes

The new scene is in `game/scenes/levels/realms/unbound_reach/starfall/`. The nine islands share the Reach's GLB library, sky, cloud layer, gilded crossings and surface shaders. Distances are in metres, with north along negative Z.

| Place | Coordinates and elevation | How to play it |
| --- | --- | --- |
| Azure and Rose sanctuaries | Z +26 and −26, level | The central bridge splits around cover. Stay on one side of the pillar to reach the ward quickly. |
| Gardens | X ±17, Z ±17, level | Approach the side ramps out of the main firing lane. |
| Western and eastern galleries | X −24 at 3.6 high, X +24 at 1.8 high | Peek around the parapets and take the matching ramp down to the centre. |
| Central court | Origin, 11.5 radius | Four pieces of diagonal cover surround the 5.5-radius ward. Break sight to avoid targeted abilities. |

The upper-left map on wide screens shows the lanes, teammates and enemies in sight. The ward marker reports distance and direction. The short red arc around the reticle points toward incoming damage. Avoid going over an open edge. A fall returns you to the sanctuary after the respawn timer.

## Match kits

The six match kits use the existing world models, arms and clips. Their values and action layouts are specific to this mode. Trial scripts and character canon remain unchanged. Support primaries heal injured teammates or attack opponents. Some skills automatically help a nearby wounded teammate. Cover blocks direct targeting.

| Hero | Role | Match emphasis |
| --- | --- | --- |
| K.R.A.I.T.O.R | Tank | Vault into close range, protect an ally and knock enemies off the ward. |
| Nyxara | Tank | Shield a teammate, pull an opponent close and slow a group. |
| Solsera | Damage | Use the galleries for longer shots and land a volley on a marked group. |
| Syphra | Damage | Silence, pull and close the gap with Glide before striking. |
| Symbion | Support | Combine regeneration, cleansing, shields and attack boosts. |
| Temporis | Support | Restore health, shorten cooldowns and slow enemies. |

The five bots follow routes, choose visible targets, react to low health and use the same ability and movement rules as the player. Enemy difficulty changes reaction delays and aim error. Bot routing uses authored waypoints and local recovery, so displacement and unusual positions can still expose navigation or balance issues. The desktop playtests cannot establish touch feel or thermal performance on a physical device.

## Test and rollback

From a disposable copy of `game/`, run the following.

```sh
godot --headless --editor --import --quit
godot --headless --fixed-fps 60 -s tests/starfall_match_test.gd
godot --headless --fixed-fps 60 -s tests/starfall_routes_test.gd
godot --headless --fixed-fps 60 -s tests/reach_hero_playtest_test.gd
godot --headless --fixed-fps 60 -s tests/reach_crossings.gd
```

The match regression sets up isolated combat and result states. The traversal test moves match capsules across all twelve spans in both directions. Separately test a continuous match from Home to results and select Rematch. Try a phone in portrait and landscape with two fingers, and verify controller focus on actual hardware.

For comparison, open the preceding 0.5.22 commit `3ad0eceb19d9e68ac5d4965226551162f803c0ec` in a separate checkout. No profile migration is required.
