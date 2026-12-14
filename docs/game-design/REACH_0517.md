# The Unbound Reach 0.5.17

Open `game/project.godot` in Godot 4.7.2, wait for the initial import, and press F5. Choose **Enter Hero Hub** to walk the range. **Hero Trials** or **F2** opens the roster. In a trial, use **V** to change camera when the hero has a first-person rig. The action bar shows each binding and its cooldown.

## World

The terrain still owns the deck heights, sightlines, ramps and interaction targets. Their collision shapes stay invisible. The imported art uses the same centres and dimensions, with small differences around bevels, foliage and ornament. All rendered world meshes in the loaded Reach come from GLBs. Godot still draws text and the screen interface. Imported surfaces are tessellated into triangles for the GPU.

- `Realm.glb` contains 31 modules for the terrain, training props, foliage, silk, water and spell effects. The source is `art/blender/environments/Reach/Realm.blend`. The Blender file spaces the pieces apart for editing. The game instances the meshes by name.
- `Reliefs.glb` contains 11 fixed scenery groups and four attachments. `ReliefLayout.json` holds the positions, scale and yaw of animated details. The relief shader uses vertex pigments with external filigree colour, normal and packed occlusion, roughness and metallic maps. Decorative glass and spell visuals use emission or transparency.
- The Reach reuses the Citadel, Sentry, Bracer and roster models. This pass leaves character designs, kits and navigation intact. The game uses dynamic directional shadows, local pools of light and height fog. Desktop uses 2× MSAA. Mobile skips MSAA to reduce graphics load.
- The HUD uses illustrated cues for the stations, hit confirmation, player and sentry health, role emblems and an ultimate cooldown meter. The settings still control contrast and motion.

New artwork remains PROPOSAL_PENDING_OWNER_REVIEW. The six planning boards are registered under `docs/art/proposals/art_017`. Physical device performance and visual approval remain open.

## Rebuild and verify

Use a separate working copy for deliberate regeneration. The Blender script replaces the generated source and export. Commit the updated parts and relief layout together when changing their dimensions or locations.

1. Run `blender -b --python-exit-code 1 -P tools/artisan/realm.py` with Blender 4.3.2. The script uses the existing Reach texture maps.
2. Run `godot --headless --path game --editor --import --quit`. To regenerate the district art, set `AF_RELIEF_OUTPUT` to an absolute output directory and run `godot --headless --path game --fixed-fps 60 -s tests/workshop/bake_reliefs.gd`. Review both resulting files before copying them to `game/assets/worlds/realms` and reimporting.
3. Run `python3 tools/artisan/inspect_glb.py` with NumPy. For four Blender studio views per new library run `blender -b --python-exit-code 1 -P tools/artisan/review.py -- /absolute/output --environment`. These are geometry studies. Check materials in the engine.
4. From the game directory run each `tests/*_test.gd` and `tests/reach_crossings.gd` with `godot --headless --fixed-fps 60 -s` followed by the script path. The GLB test checks the map and each roster entry after requesting its primary action. The separate hero and UI suites cover kit behaviour and loadout variants.
5. Set `AF_REACH_HERO_CAPTURE_DIR` to an existing absolute output directory. Run `godot --resolution 1280x720 --fixed-fps 60 -s tests/reach_visual_review.gd` in a graphical session. It runs the native UI checks, renders the HUD and captures the environment without the HUD at key locations. It draws on request, so these captures cannot measure real-time performance.

For a baseline, compare with `9fc0c7b` in a separate checkout. Revert the 0.5.17 change as a unit to restore the prior artwork and its matching bindings.
