# The Unbound Reach • Private alpha playtest

## 0.5.25 • Combat
Select Bot Match from Home. Use V to compare the same aim point in both views. A shoulder shot now follows the reticle back to the hero's eye and checks cover there. A nearby teammate fades sooner. Your last attacker, their damage and the total damage this life appear as you respawn. Totals include shields. Falls have a separate message.

Controller settings in the Reach carry into a match for aim, sprint, fire, jump, stick response, toggles and focus speed. A skill displaced by an existing binding moves to the vacated button. The skill bar shows the resulting bindings. Reduced motion turns off landing and lean effects.

The 0.5.23 control guide and 0.5.24 lighting notes cover the original six match kits, map and graphics presets. Practice trials remain separate.

## 0.5.26 • Team play
The scoreboard tracks kills, deaths, assists, damage, healing and time on the ward. Absorbed damage goes to the hero who provided the active barrier. A teammate who damaged an opponent in the previous six seconds earns an assist on elimination. Captures credit living teammates on the seal when control changes.

Tanks defend threatened supports, damage heroes pursue weak targets and back off when injured, and supports move toward wounded teammates. Bots wait briefly for a wave near spawn, stagger ultimates outside emergencies and reacquire their route after displacement. Use the league runner with difficulty 0, 1 or 2 and a match count. It swaps the lineups each round, runs the real combat and movement code and reports timeouts at 360 simulated seconds.

## 0.5.27 • Nine match heroes
Murkfin pulls targets into his current and attacks with a lunge and a pulsing undertow. Tidebreaker uses shell protection, Riptide and a forceful charge before shielding nearby allies. Lockjaw pounces, inflicts a three-second wound, retreats and gains speed with Hunt. These provisional match adaptations use the heroes' original first-person and world GLBs. For four-action rigs the ultimate reuses a gesture with a separate release colour, duration and sound. Syphra uses her trial's dedicated Hijack, Tether and Dominion motions.

## 0.5.28 • Procession
A flyover runs during the existing three-second countdown. Enter, the controller accept button, a click or tap skips the shot. Reduced motion starts at the player's eye. Look for wind in the garden blossoms, gold-stitched banners at the sanctuary and a rosette above each court column. Lower detail settings omit the extra flowers. Vesper and March are original, synchronised music layers. The percussion rises during combat and overtime. The music switch controls both.

## 0.5.29 • Play with a partner

Use matching versions on two x86-64 desktops on the same trusted local network. Each player selects Bot Match from Home. Scroll the lobby down to the private room controls. A single player can still choose Start match without opening a connection.

1. The host selects K.R.A.I.T.O.R and Host Match. Share the displayed local IPv4 address with the guest. If there are several, use the address on the network you share.
2. The guest selects Syphra, enters that address and selects Join Match. Choose Teammate or Opponent. Team members must use different roles. A hero can only appear once.
3. The guest selects Ready. The host chooses the difficulty for all four bots and starts. Escape opens the local menu while the game continues. The guest requests a rematch before the host confirms it.
4. If the guest leaves, a bot takes over. If the host leaves, the guest returns to Home.

This is an experimental two-peer ENet session on UDP 25460. Use a trusted private network only. It has no authentication, internet relay, host migration or public server browser. The host resolves abilities, movement, health, scoring and bot decisions. The guest predicts local movement and interpolates remote poses. Expect corrections under packet loss and latency.

## 0.6.0 • Vesper Crown

Choose **Bot Match** from Home. The lobby opens on Starfall Crossing. Select **Map › Vesper Crown** to switch arenas while keeping your hero and difficulty. Pick any portrait and **Start match** to play alone with five bots. For two players, choose the same map on both machines before using **LAN**. That button scrolls straight to the room controls. The 0.5.29 and 0.6.0 clients use different protocols.

### First match

Start with Solsera on Relaxed. Sprint down the middle and pass either side of the gatehouse pillar. Move onto the gold seal beneath the suspended crown. Hold the ward to score. If opponents block the gatehouse, turn onto a side ramp and take a raised gallery back to the court. The first team to reach 100 wins. A contested finish can go to overtime.

| Action | Mouse and keyboard | Default controller |
| --- | --- | --- |
| Move, sprint, jump | WASD, Shift, Space | Left stick, press left stick, A |
| Look and focus | Mouse, hold right button | Right stick, hold LT |
| Primary | Hold left button or R | Hold RT |
| Three skills | Q, E, F | LB, RB, B |
| Ultimate at 100% | G | D-pad up |
| Switch view | V | Press right stick |
| Score and menu | Escape | Start |

### Match roster

| Role | Heroes |
| --- | --- |
| Tank | K.R.A.I.T.O.R, Nyxara, Murkfin, Tidebreaker |
| Damage | Solsera, Syphra, Lockjaw, Voltex |
| Support | Symbion, Temporis, Orion, Noxis |

Voltex chains an arc to a second opponent. Try slowing a group with Grid before Storm. Orion can place an attacking conduit, repair a teammate and give allies a barrier. Noxis can corrode a group with Hex or turn a contested ward into a healing pool with Brew. These are provisional match kits. Practice remains separate.

### Local progress

Finish a match for one mastery point. Win for another point and spend at least ten seconds on the ward for a third. Open the lobby and select a hero to see their mastery, wins, matches and seconds held. The local record also tracks kills, deaths, assists, damage, healing and damage blocked. It lives in Godot's user data at `user://starfall_matches_v1.cfg` and is separate from practice saves. A rematch resets the scoreboard and keeps completed results. There is no cloud sync or ranked ladder.

### Testing scope and rollback

Use Godot 4.8 for the current private desktop test. The [13 December input reliability record](../verification/STARFALL_INPUT_RELIABILITY_2026-12-13.md) documents the earlier Godot 4.7.2 native tests, including repaired late network actions and controller-disconnect state. Test each arena offline first. For LAN, check both team choices, a rematch and each player's departure. Two local processes exercise the network protocol but do not prove separate-machine Wi-Fi behavior. Physical controllers, real touchscreens and GPU frame times still need hardware testing. Same-device Together Mode is not implemented: keyboard, touch and one controller currently control one local player. For the earlier offline build use the 0.5.24 source at `40db13253951b226b17fc051636cdc01b27d2478` in a separate folder. Keep the new local record for the next 0.6.0 session.
