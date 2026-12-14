# The Unbound Reach 0.5.18

Open `game/project.godot` in Godot 4.7.2, allow the first import to finish and press F5. Select **Heroes** to inspect the roster or **Practice Lab** to start a specific drill. **Enter Hero Hub** opens the starting platform. Press **F2** to choose a hero in the Reach. **V** switches camera on supported rigs.

## Art direction

The pink moon and the spire at the north end of the valley give the player a bearing. Cooler fog separates distant bridges from the platforms in front of them. The arena uses darker marble and fine gold joints to leave the bright sentry cores visible. Wet cliff faces, shelf highlights and contact shading at the feet of supports complement the directional shadows.

The existing GLB scenery, characters, rigs, collision layout, hero kits and saved progress remain intact. This pass changes the way models are presented. See [0.5.17](REACH_0517.md) for geometry sources. The five new design boards in `docs/art/proposals/art_018` remain PROPOSAL_PENDING_OWNER_REVIEW.

- **Home and gallery** use the original models with a warmer key, a cool edge light and violet fill. The gallery keeps the model facing the player and pairs each ability name with a description. The home camera fits the featured wingspan on narrower windows.
- **Practice Lab** uses five Godot views across its cards, the command hall and the display page. The first card takes focus so small screens start at the top of the list.
- **Trials** display a brief orange trail for recent health loss. Blue segments show the current shield or armour points alongside health. The scale expands when the sum exceeds the normal health maximum. Timed guards and links retain their own text. Only kits that define an ultimate receive a gold readiness indicator. Cooldown completion briefly lights the action ring.
- **Victory and defeat** share focus and navigation behaviour with the prior version. The new colour treatments and large headings distinguish their outcomes.

## Display options

**Display → Bloom & colour grading** controls the screen pass and the short local lights from ability casts. The setting is on by default. Apply the options before entering a drill. Turning this off saves a screen copy, mipmap work and transient lights. World shading uses the GL Compatibility renderer. The colour pass runs on canvas layer −1, below the controls and text. It samples the world colour at three mip levels. It cannot recover highlights already clipped by exposure.

**Reduced motion** holds the gallery still, skips decorative cast particles and omits the hit flash and cooldown pulse. **High contrast** darkens the backdrop and increases border contrast. These options remain independent of bloom.

## Rebuild and check

From the repository root run `python3 tools/validate_structure.py`, `python3 -m unittest discover -s tests` and `godot --headless --path game --editor --import --quit`. Check the import log for script or resource errors. For a fresh import, start from a clean checkout. The shared display script loads fonts on first use so it can initialise before the editor imports TTF resources.

Run the following from the game directory.

1. Run each `tests/*_test.gd` and `tests/reach_crossings.gd` with `godot --headless --fixed-fps 60 -s` followed by its path. The presentation test exercises both lighting modes, reduced motion, damage feedback and reserve health in memory.
2. Set `AF_REACH_HERO_CAPTURE_DIR` to an existing writable absolute directory. Run `godot --resolution 1280x720 --fixed-fps 60 -s tests/reach_visual_review.gd` in a graphical session. It draws the active model viewports before saving the frame and checks for nonempty gallery and first-person models. The 390×844, 844×390 and 900×820 cases are desktop window resizes. Actual phones, foldable devices and sustained performance require separate checks.
3. After relocating supports, set `AF_CONTACT_OUTPUT` to an absolute PNG path outside the project. Run `godot --headless --fixed-fps 60 -s tests/workshop/bake_contact.gd`. Compare with `assets/textures/Reach/footings.png`. The red channel stores the strongest local contact and green stores its height. The shader rejects contacts from other floors. Closely stacked supports may share a texel, so review the affected decks in game.
4. To update the menu vistas, point `AF_REACH_HERO_CAPTURE_DIR` at a separate existing directory. Run `godot --resolution 928x522 --fixed-fps 60 -s tests/workshop/reach_cards.gd`. Review the WebP exports before replacing the matching files in `assets/ui/command/Realms`. Motion and driver differences can affect pixels.

## Credits and rollback

[Cinzel](https://github.com/google/fonts/tree/main/ofl/cinzel) and [Barlow Semi Condensed](https://github.com/google/fonts/tree/main/ofl/barlowsemicondensed) ship locally with the SIL Open Font License in their respective `game/assets/fonts` directories. The game needs no network access for these resources.

For comparison, open commit `110c1e4` in a separate checkout. Reverting the 0.5.18 commit as a unit restores that presentation. Earlier builds ignore the video preference.
