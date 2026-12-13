# The Unbound Reach 0.5.16

Open `game/project.godot` in Godot 4.6. Allow the embedded GLB textures to finish importing and press F5. Choose Heroes and Play trial or use Enter Hero Hub and press F2. Pick a role and a portrait. V switches camera for heroes with dedicated first-person assets. Try the keys shown on the action bar. Use Retry to restart the drill and Heroes to change kits. The Display tab controls menu music, sound effects, contrast and motion.

## Scope and approval

This is a local playtest. All new art is PROPOSAL_PENDING_OWNER_REVIEW. The Archive remains separate. No character promotion or alias merge is implied. Korvex uses the Hollow Titan reference and the existing four Archive actions. The original is preserved under `evidence/characters/CHR_Korvex/originals`. Vellaris and ThornDell are archived at the pinned paths in CANON_LOCKS.json. Only the source archival gates changed. Dreadhull, Pipspark and Cupcake retain their designs. The latter two retain their single-camera practice presentation.

Fourteen Blender studies ship with world and first-person rigs, PBR shading, movement, action and outcome clips. They use rigid joint groups and procedural geometry. These studies have no production retopology, facial animation, custom skin painting or final art sign-off. The new viewmodels and practice effects leave the gameplay kit, cooldowns and collision definitions in place.

## Reproduction

- The character briefs and design boards live in `docs/art/proposals/REACH_ARTISANS.json` and `docs/art/proposals/art_016`. The editable Blender files live in `art/blender`. The exported GLBs are under `game/assets`.
- For an intentional rebuild in a working copy, run `python3 tools/artisan/materials.py` and `python3 tools/artisan/score.py`. They require NumPy, SciPy and Pillow. Run Blender 4.3 in background mode with `--python-exit-code 1 --python` and each of `tools/artisan/heroes.py`, `tools/artisan/kingdom.py` and `tools/artisan/implements.py`. The hero generator accepts a subset of names following `--`. The Blender outputs replace generated study files.
- Use `python3 tools/artisan/inspect_glb.py` to check geometry, mapped surfaces, animation channels and bone weights. Use `blender -b -P tools/artisan/review.py -- /absolute/output` for four Workbench views per GLB. These are shape checks. Inspect PBR appearance inside Godot.
- Run `godot --headless --path game --editor --import --quit` before running the Godot tests from the game directory with `godot --headless --fixed-fps 60 -s tests/<suite>_test.gd`. Run `tests/reach_crossings.gd` the same way for the 24 traversals. Run the UI test with the graphical engine for native resizes. Use `AF_ARTISAN_MOVIE_DIR` with `--fixed-fps 24 -s tests/artisan_capture.gd` to record playtest frames.
- For comparison, load commit `75e0f38` in a separate worktree. Do not overwrite owner assets or local saves.
