# The Unbound Reach 0.5.20

Open `game/project.godot` in Godot 4.6.3, let the assets import and press F5. Choose **Display**, set **Graphics** and **Look speed**, then choose **Apply settings**. Enter the hub or select **Heroes → Play trial**. Press **V** or click the right stick to switch cameras on supported heroes.

## Find a comfortable setting

| Graphics | 3D render scale per axis | Anti-aliasing | Sun shadows in the Reach | Suggested use |
| --- | --- | --- | --- | --- |
| Quality | 100% | 2× MSAA | Two cascades to 46 m | Desktop default |
| Balanced | 86% | Off | Two cascades to 30 m | Mobile default |
| Performance | 72% | Off | One map to 18 m | Reduce rendering work |

Lower settings also choose coarser imported mesh detail sooner. Performance skips drifting pollen and banner shadows. Distant edges can look softer or show more stepping. The HUD, reticle and touch controls keep their own resolution. Bloom, UI scale, contrast and reduced motion remain independent.

Look speed runs from 50% to 200% of the previous mouse and touch speed. Try 75% for smaller adjustments. Controller sensitivity stays in the controller menu. Graphics and sensitivity use the existing local display preferences. Mastery saves and hero abilities keep their previous formats and values.

## Try the controls

- In **Aim & Dash**, click to capture the mouse. Hold the right mouse button, **Aim** on touch or the mapped controller aim control for a 58° precision view. Release to return to 78° with the default hold controls. Hero trials keep their own secondary actions.
- In the range, jump up to 120 ms before landing or within 90 ms of stepping off a ledge. One press launches one jump. A portal clears pending jumps and dashes.
- In a hero trial, press an action during its last 100 ms of cooldown. The last buffered action is checked once when ready. It still needs a legal cast. Retry, changing camera, opening the picker and losing focus clear it.
- In first person, walk, strafe, turn and stop against cover. The held model follows actual travel and the aim point stays fixed. **Reduced motion** disables the extra sway.

## Reproduce the checks

Run `python3 tools/validate_structure.py` and `python3 -m unittest discover -s tests -v`. Import using `godot --headless --path game --editor --import --quit`. From the game directory run each `tests/*_test.gd` and `tests/reach_crossings.gd` using `godot --headless --fixed-fps 60 -s` followed by the script path. Use a separate user data directory for testing. The response test uses default controls and changes preferences in memory.

For the graphical comparison, select a preset in a test profile and run the following in a graphical session. Optionally set `AF_REACH_HERO_CAPTURE_DIR` to a writable directory for PNG output.

```sh
godot --audio-driver Dummy --disable-vsync --resolution 960x540 --fixed-fps 60 -s tests/reach_render_benchmark.gd
```

Use the same runner as an external script with `--path` pointing to a separate imported checkout of `03a4a93` for the baseline. Each of five views gets three warm-up draws and nine samples. Each sample times a forced draw and synchronous image readback. Frame counts are fixed for reproducibility. Measurements exclude simulation, startup and PNG encoding. Compare draw calls and submitted primitives first. Wall times on a shared software renderer depend on host load. Do not infer hardware FPS or input latency from these numbers.

The AF-ENV-020 and AF-UI-020 design sheets are proposals pending owner review. The pass keeps the existing GLBs, arena routes, stations, collision and roster. For rollback use the previous playtest at `03a4a93` in a separate checkout and keep a copy of local preferences.
