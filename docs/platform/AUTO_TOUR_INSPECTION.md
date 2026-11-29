# AF-AUTO-TOUR-001 — Owner-controlled visual inspection build

**Project:** AETHERFALL: REALMS COLLIDE · **Build:** pre-alpha Godot 4.7.2 Android ARM64 debug, dependent draft on the verified unified playtest.

## Using AUTO ON / OFF

From the startup screen, use **ENTER HERO HUB** to play manually (AUTO OFF), or **AUTO TOUR: OFF | TAP TO TURN ON** to open the same game with the tour already ON. Inside the game, the always-visible **AUTO: OFF / AUTO: ON** button switches the tour on or off. On a keyboard, **F9** toggles and **Escape** stops the tour. Turning it OFF immediately returns manual control at your current location rather than exiting the game. The tour never autostarts on its own on a later launch or changes stored controller profiles.

While ON, the button stays reachable above the Xbox settings panel, ordinary touch/keyboard/controller actions cannot override the guide, and a progress label shows **step number, name and seconds remaining**. The tour repeats until you switch it OFF; background/focus loss safely stops it. A single menu visit is read-only and closes without saving or overwriting the user's mappings.

## Inspection route (15 actual engine views)

| Stop | What is shown |
| --- | --- |
| 1 | Hero Hub and three in-world consoles (7 seconds) |
| 2 | Target lane, precision view, shot and dash (8 s) |
| 3 | Two moving drone tracks (6 s) |
| 4 | Warden escort and shield protection (8 s) |
| 5–6 | Portal arrival at arena and rescue (5 s each) |
| 7 | Ally revive/heal at rescue pad (7 s) |
| 8 | Actual phone/tablet touch HUD preview, input disabled only during preview (7 s) |
| 9–12 | Sniper perches A, B, C, D (5 s each) |
| 13 | Western Arch / flank route (5 s) |
| 14 | Actual Xbox button mapping/settings panel, read-only inspection (8 s) |
| 15 | Return to Hero Hub (5 s), then repeat |

**Total: 91 seconds per full loop.** The inspection automatically positions the *real test player* and turns its *real game camera*, using the existing actions where available. It is a scripted guided camera demo, **not** AI gameplay or actual human input evidence. Teleporting to named destinations for inspection is deliberate; it does not certify walking every route. The tour's stage duration is in the runtime script and isn't shortened by the owner-facing ON/OFF buttons.

## Evidence gate and limits

Native regression must prove title ON and OFF, every stage, repeat, manual handback, settings non-persistence, responsive touch preview and focus recovery. A separate software-rendered Godot video accelerates stages *only in the capture script* for a shorter inspectable recording; genuine engine pixels are retained and labelled as accelerated. Source/commit, all test logs, SHA256 and any APK export receipts must be recorded. A CI-signed ARM64 debug APK is a build artifact, **not** a physical Android application acceptance. Actual phone GUI, touch, controller hardware, FPS, thermal and tablet performance remain unverified until independently tested.

This new evaluation uses `com.sire.aetherfall.autotour` (version `0.3.0-auto-tour`) so older debug installations cannot be overwritten accidentally by a different temporary signing key. Do not install/uninstall on the user's phone, change permissions, publish, merge to main or alter locked character art without specific separate authorization. Reuse only the existing noncanonical debug icon.
