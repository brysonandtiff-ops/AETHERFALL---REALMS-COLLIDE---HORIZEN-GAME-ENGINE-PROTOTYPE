# Hero mastery in the Unbound Reach 0.5.19

Open `game/project.godot` in Godot 4.7.2. Wait for the import, press F5 and choose **Heroes**. Select a hero and press **Play trial**. The same records are available through **Hero Trials** in the hub. Press **V** to change camera on supported rigs.

## Earn the three seals

| Seal | How to earn it |
| --- | --- |
| Actions | Use each action in the kit at least once. Progress carries over across retries and defeats. |
| Victory | Defeat the sentry in either practice mode. |
| Sentry fire | Win with sentry fire enabled from the start of the attempt until the end. |

The action bar marks each learned action with a check. The objective panel suggests one you still need. An action counts when the kit accepts the cast. A cast can count even if the effect misses. Attempts blocked by a cooldown or rejected by the kit give no credit. Passive effects, hits over time and extra targets do not add actions. Multiple valid casts of the same skill increase the attempt's cast count while filling one slot.

There are 32 heroes and 33 loadouts. Vellaris has separate Damage and Bloodshield Tank records. The collection has 149 action slots and 99 mastery seals. Nothing in the collection changes hero stats or restricts which hero you can play.

## Improve a time

The trial clock starts on entry or **Retry**, counts active physics time, and pauses while the hero picker is open. The fastest qualifying win appears in the gallery. Turning off sentry fire switches the attempt to free practice. Re-enable it and press **Retry** to start a fresh timed run. A faster free-practice win leaves the personal best intact.

After a win in the Reach, **Next trial** opens the next incomplete loadout in gallery order and keeps the current sentry setting. It skips completed kits, wraps once, and disappears when the current kit is the only one left or the collection is complete. The separate standalone scenes retain their own return controls.

## Local storage and compatibility

The game keeps a single profile in `user://reach_mastery.json` in the Godot application data folder. It records action tokens, a win flag and a best time in milliseconds per loadout. Times display to hundredths. It writes a temporary file first, then replaces the previous file. An unreadable profile or an unknown version leaves the original in place. A session-only warning means progress may be lost when the game closes. Keep a backup of the profile before attempting any manual recovery. There is no account or cloud sync. Runs made before 0.5.19 have no saved mastery data.

For a visual baseline, use a separate checkout of `2c927cc`. Reverting this change leaves the new profile on disk for later use. The existing designs, rigs, ability definitions, world layout and display preferences are preserved. The AF-UI-019 concept board is pending owner review.

## Verification

Run the structure validator and Python tests from the repository root. Import with `godot --headless --path game --editor --import --quit`. Run the following from the game directory.

- `godot --headless --fixed-fps 60 -s tests/reach_mastery_test.gd` checks all 33 live action lists, separate records, retries, interrupted attempts, corrupted or newer profiles and an automated Syphra win. Scripted test runners use in-memory records and disposable files.
- For native captures set `AF_REACH_HERO_CAPTURE_DIR` to an existing writable absolute directory. Run `godot --resolution 1280x720 --fixed-fps 60 -s tests/reach_mastery_test.gd` in a graphical session. It uses the trial buttons, then checks the victory panel at four window sizes, selects the next loadout and returns to the gallery and home. Capture ticks and input timing can change the recorded time.
- Run each `tests/*_test.gd` and `tests/reach_crossings.gd` with `godot --headless --fixed-fps 60 -s` followed by the script path. Physical phone and controller verification is separate.
