# Full roster practice

From Home, choose **Heroes**, pick a character and select **Play trial** or **Open ability drill**. **Practice Lab → Hero Trials** opens the same picker in the Reach. All 32 roster entries can train on the central deck. Nineteen show a 3D model. Entries with a missing model use a labelled practice avatar. The three Archive characters are available from their existing tab. **Practice Lab** also offers standalone trials for ThornDell, Lockjaw and Kumbralo.

Move with **WASD** or the **left stick**. Use **R / Q / E / F / G** for the ability slots. Xbox bindings are **X / LB / RB / B / D-pad up**. On touch, drag the left side of the screen to move and tap an ability. The roster shows action descriptions and passives. **Retry** (**T** or **Y**) restores the encounter. In the Reach, **Heroes** (**F2**, **Esc**, or **View**) pauses the round and opens the picker. **Back** resumes the same round. Use **LB / RB** to change role tabs in the picker. **Hub** (**K** or **Menu**) returns to the first-person stations.

## How to play the drills

- Tanks can catch shots with cover, displace sentries and control space with fields and traps. K.R.A.I.T.O.R tests the earlier rescue kit on the earlier Meshy armor.
- Damage heroes can use adjacent target echoes to test effects such as Voltex's chain attacks, then focus on the main sentry. Bombuckle's warning ring shows where his delayed blast will land.
- Support and rescue drills have practice allies. Their shots help defeat the sentry, and the sentry also targets them. Temporis can restore recent damage once, Symbion can share a bounded amount of incoming damage, and Cupcake's oven combines two different ingredients triggered by allied actions.
- Each trial ends when the main sentry or the player falls. Retry clears effects, allies, enemies and cooldowns.
- Turn **Sentry Fire** off to practice casts and movement without incoming shots. It stays off as you retry or switch heroes during that visit to the arena. Turn it on again to exercise blocks, counters and healing under fire.

## Scope

The 27 new practice kits use provisional timings and adapt the saved character concepts to a local training arena. Team effects run on scripted allies. The four earlier hero trials provide their authored encounters. Production balance, multiplayer, full skeletal animation, and the remaining character exports need separate work.

Syphra has a dedicated kit with a sixth action and its own keyboard and controller bindings. [Syphra trial and controls](SYPHRA_TRIAL.md)

The recorded phone imports include older armor and model candidates, labelled in the roster. K.R.A.I.T.O.R's winged sculpt still needs a positive source match. Kumbralo's textured Blender original still needs conversion. Raven's playable candidate trims the printable pedestal in Blender and needs a production cleanup around the feet. [Meshy import records](MESHY_PHONE_IMPORTS.json)

The Temporis and Symbion GLBs were recovered byte for byte from the phone's Downloads folder. Their SHA-256 values match the original support handoff, `a92b63d27d1e620852d13226347dbe4316976166fcb50ab4b0683653ac883b58` and `75ea9e31980f0aaccd61d268b7bfbed79febe29190b9175adc5737d284dfc809` respectively. [Original support handoff](../characters/SUPPORT_BLOCKOUTS_HANDOFF_V01.md)

Godot 4.7.2 verifies every configured action through its normal button, along with targeted tests for cover, movement, displacement, fields, chain hits, ally damage, rewind, links and recipes. Run the full verification with `tools/unbound_reach_evidence.sh` from the repository root.
