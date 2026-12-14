# Lockjaw Damage trial

Choose **Lockjaw Trial** from the Aetherfall title screen. Lockjaw has 75 HP and fights the practice sentry from melee range. Use a quick engage, follow up at close range and retreat when the sentry is about to fire.

| Action | Keyboard | Xbox layout | Effect |
|---|---|---|---|
| Move and face | WASD | Left stick | Face the sentry to connect a melee attack. |
| Bite | R | X | Hits for 25 damage at close range. |
| Pounce | Q | LB | Lunges and hits the sentry once for 24 damage. Arena cover stops the lunge. |
| Rend | E | RB | Lands 12 damage and applies up to 24 more over 2.4 seconds. |
| Backstep | F | B | Retreats without changing facing or blocking incoming damage. |
| Retry | T | Y | Resets the trial. |
| Title | Esc or F10 | View | Returns to the title screen. |

Touch controls follow the other hero trial. Drag on the left side to move and use the ability buttons.

## Source and scope

The Damage roster proposal at `113f2e5` lists Lockjaw as the skeletal melee predator and Razor as his historical alias. The trial export uses the editable hound parts of the Razor bone-rail collectible from `7dccc6a`. It preserves the source materials and fixed chain, removes the plinth from the export selection, and groups the four legs on rigid pivots for motion. The runtime GLB SHA-256 is `b1bde1dec83223e9bd08484f125ffd706227e10958b09e4a85bee31e2fcccedd`. Its Blender source and export instructions are recorded under `art/blender/characters/CHR_Lockjaw`.

The abilities and tuning are provisional. The model uses rigid articulated parts. Production skinning, final art approval and hardware performance remain open.

After importing `game/project.godot` in Godot 4.7.2, run `godot --headless --path game --fixed-fps 60 --script res://tests/lockjaw_trial_test.gd` to verify the menu, model and combat loop.
