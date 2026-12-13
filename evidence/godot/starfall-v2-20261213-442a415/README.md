# Starfall V2 fixed-route recording, 13 December 2026 UTC

[Watch the complete route test](route.mp4) or [inspect the final overview](overview.png).

The capture used source `442a415b2ef0b2f3ce261fb64f00c8302651e260`, official Godot 4.7.2 `ed1daf0bf`, X11, and Mesa llvmpipe. The engine archive matched the workflow SHA-256 `cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4`. The map guard passed before recording.

The existing smoke test drove the proxy through four spawn exits, ascended the ramps, held and rotated the control point, tested the spawn barrier, and injected a fall to check recovery. The process exited 0. Movie Maker recorded the whole run, including the scripted resets between cases. The MP4 preserves the full sequence from the native AVI. Its 24 fps is the recording rate. Physical-device performance and independent visual acceptance remain open.

## Reproduction

With the pinned engine in `GODOT`, a working X11 display and an empty writable output folder in `AF_CAPTURE_DIR`, run from the repository root.

```sh
export AF_CAPTURE_DIR
python3 tools/verify_map_canon.py
"$GODOT" --headless --editor --path game --import
"$GODOT" --display-driver x11 --rendering-method gl_compatibility \
  --resolution 640x360 --write-movie "$AF_CAPTURE_DIR/starfall.avi" \
  --fixed-fps 24 --path game --script res://tests/starfall_v2_fixed_smoke.gd -- --capture
```

Godot recorded the project viewport at 1280 × 720. The source AVI SHA-256 is `f2d319d2a46dc95072a9a9f9fae7930727445fd93a95d19e006032a99de659e2`. Verify the playback copy, screenshot and logs with `sha256sum -c SHA256SUMS` from this folder.
