# Kumbralo tank trial

Choose **Kumbralo Trial** from the Aetherfall title screen. Kumbralo, the Bog Titan, has 125 HP. Carry practice allies to a solid landing, then close on the sentry to use Mushroom Mist and Body Bash.

| Action | Keyboard | Xbox layout | Effect |
|---|---|---|---|
| Move and face | WASD | Left stick | Face the sentry to connect Body Bash. |
| Body Bash | R | X | Deal 22 damage to an enemy in front of Kumbralo within 2.9 m. Cover blocks the hit. |
| Belly Barrier | Q | LB | Halve incoming damage for 2 seconds. |
| Gulp Transport | E | RB | Board one nearby practice ally who has opted in. Carry up to two. |
| Release | F | B | Set all passengers down together when each has clear, supported ground. |
| Mushroom Mist | Passive | Passive | Deal 7 damage per second to nearby enemies in sight within 3.35 m. |
| Retry | T | Y | Reset the player, sentry and practice allies. |
| Title | Esc or F10 | View | Return to the title screen. |

For touch, drag on the left side to move and use the ability buttons. The two practice allies supply simulated consent. The passenger counter and cargo markers track both seats. If ground fails the clearance check, move to a wider area and try Release again.

## Source and scope

The owner approved the model appearance at `cdee00f`. The archived viewer image has SHA-256 `3eee059988ac49f3a4ca11a4081832f6679cb5ec00451f03993cd89f27b242e0`. [Approved viewer image](../../art/concepts/characters/CHR_Kumbralo/Kumbralo_Viewer_41996.webp)

The trial mesh is a rigid-joint Blender prototype based on that reference. The playable GLB has SHA-256 `96b5f378a6f46a1249ea32fbb94cbc85350a176034ee62f98546f058d50e57fd`. Production art and the original Meshy sculpt transfer remain pending. [Blender source instructions](../../art/blender/characters/CHR_Kumbralo/README.md)

After importing `game/project.godot` in Godot 4.7.2, run `godot --headless --path game --fixed-fps 60 --script res://tests/kumbralo_trial_test.gd` to verify the model, consent and release rules, damage, mitigation and return to title.
