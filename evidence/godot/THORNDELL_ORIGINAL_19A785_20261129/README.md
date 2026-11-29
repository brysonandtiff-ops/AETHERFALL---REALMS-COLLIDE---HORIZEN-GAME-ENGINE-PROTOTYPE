# AETHERFALL / HORIZEN — Genuine ThornDell Original-Mesh Godot Video

**Work order:** AF-THORNDELL-REAL-ENGINE-20261129  
**Executed:** 29 November 2026, user-connected Samsung SM-F976B Android / Termux.  
**Execution scope:** Isolated native rendering test, **not a change to the production game**, hero gameplay, art canon, or an Android APK.

## Actual source model

- Model: `export_Meshy_AI_2026-11-26_19a785.glb` (exact owner's uploaded high-detail ThornDell model).
- Source size: **176,165,288 bytes**; SHA-256: `bab6c14c3ec279c3ffd30d744fdf35e7248152fed0acea5fc69e9161d1d1091f`.
- glTF data inspection: **4,282,582 indexed triangles**, 2,575,033 position vertices, one mesh/material, three image textures, **zero skins, zero animations**.
- Exact original loaded from owner phone `/sdcard/Meshy art/export_Meshy_AI_2026-11-26_19a785.glb`, copied unmodified to a separate Termux staging project. **Full original GLB is not published in this PR**, preserving art custody and avoiding 169 MB repository growth.
- User-supplied screenshots referenced in the task: `42173.jpg` SHA-256 `1555c2a6167d6117288f4a3c468f5f7b5fd3675ba23212c86f8018934d5d4d85`, `42169.jpg` SHA-256 `a4cb56abbea6ca3cef4175ef6a1a3e8f92e0bc43d2cc4f1ed2580da6d71179c0`, `42171.jpg` SHA-256 `2382a0844fbec06464a38febc1eafbbc6d520fea682ff5eb20daa739610e6f35`.

## Actual engine and capture

- Runtime: **Godot 4.7.stable.termux** on the connected Android handset via Termux-X11 `:9`, X11 OpenGL 4.5 Mesa 26.0.6 **llvmpipe software renderer**. **Not** proof of Godot 4.7.2 GPU/production compatibility.
- Native `godot --headless --editor --import --quit` successfully imported the exact original source. Import wall time **107 seconds**, exit **0**.
- Native X11 visual runtime successfully instantiated the original imported GLB and rendered source mesh, a rotating camera, a podium, lighting, and explicitly **illustrative** Root Bulwark, Venom Field, and Guard Aura geometries.
- Capture: Godot `--write-movie` native 32-frame **1152×648** AVI at **12 fixed movie FPS**. FFmpeg transcoded that genuine engine movie to the attached MP4, duration **2.666667 s**, 764,490 bytes.
- MP4 SHA-256 `56539c216ccccf488ee6a761cc01131fe8d418e776537e29f9e36c9de0fea7c8`. Git blob SHA `5deef24d4636d512a9a2266652c0b346d9dd7c3c`.
- Actual rendering took **43 seconds wall time**, average reported CPU software render cost **862.64 ms per frame**. This is **not** real-time mobile FPS or a playable combat benchmark. The video playback frame rate is a fixed movie-output setting, not measured performance.
- Godot shader source script was checked with `--check-only`, then actually run successfully. There is no certified animation, collision, combat, network, Android-installed GUI/touch or gamepad input demonstration.

## Four captured states (genuine engine frames)

1. ![Original source mesh](01_original_source.png) — original full-body model loaded.
2. ![Root Bulwark](02_root_bulwark_vfx.png) — scripted protective wall **visual only**.
3. ![Venom Field](03_venom_field_vfx.png) — scripted hazard ring **visual only**.
4. ![Guard Aura](04_guard_aura_vfx.png) — scripted protective glow **visual only**.

**[Watch native Godot MP4](ThornDell_Genuine_Godot_Showcase.mp4)**

![Animated preview of the same native capture](ThornDell_Native_Capture_640.gif)

The GIF is a 640×360, 6 FPS conversion of the genuine recorded Godot frames, not generated/simulated art. Full-resolution proof remains the original movie.

## Replay contract

The `replay/` files are an **isolated demonstration project**, not merged into `game/`. To replay, place the exact verified GLB under `replay/assets/ThornDell_Original_Meshy_19a785.glb` (do **not** commit the big source or overwrite canonical art), open `replay/project.godot` with compatible Godot and run the scene. In the prototype script, 1–4 select visual effect states and 0 resumes auto-cycle; key paths and touch were **not** independently exercised. No game-ready hero, retopology, rigging, animations or acceptable mobile frame rate is claimed.

**S.I.R.E. completion:** genuine visual source loading and native render observed. **Remaining:** optimised LOD/retopology, rig and real animations, verified in-game import and gameplay, hardware rendering and physical touch/controller tests, owner visual acceptance and independent code review. Production main remains untouched.
