# ThornDell trial

From the Aetherfall title screen, choose **ThornDell Trial**. The prototype uses the Unbound Reach arena in third person. Defeat the practice sentry and use **Retry** to practice the kit again.

| Action | Keyboard | Xbox layout | Effect |
|---|---|---|---|
| Move and face | WASD | Left stick | Face the sentry before casting or attacking. |
| Attack | R | X | Land a straight hit on the sentry for 25 damage. |
| Root Bulwark | Q | LB | Raise a wall that intercepts incoming and outgoing shots for 2.5 seconds. |
| Venom Field | E | RB | Place a field ahead of ThornDell that deals damage over time for 3.5 seconds. |
| Guard Aura | F | B | Reduce incoming damage by 60% for two seconds. |
| Retry | T | Y | Reset the trial and its cooldowns. |
| Title | Esc or F10 | View | Return to the title screen. |

On touch screens, drag on the left side of the arena to move and use the ability buttons. The countdown shows when the sentry will fire. Ability buttons display their cooldowns.

## Source and scope

The runtime GLB contains the original 26,156-triangle blockout extracted from `AF_ThornDell_GLB_candidate.zip` on `sire/official-ten-tank-roster-20261129`. Its SHA-256 is `89a8510215b9a187735afb12129a89a1880729057cca6460c6a30c973691a935`. The scene rotates the model to face the same direction as the player. The GLB has no skeleton or animation clips. The ability behaviours follow the earlier draft trial in PR #49, with provisional local tuning. Production and visual canon approval remain separate.

After importing `game/project.godot` in Godot 4.7.2, run `godot --headless --path game --fixed-fps 60 --script res://tests/thorndell_trial_test.gd` to verify the title route, imported model, movement and combat.
