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
