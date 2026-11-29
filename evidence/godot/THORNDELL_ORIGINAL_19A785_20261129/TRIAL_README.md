# AF-THORNDELL-PHYSICS-TRIAL-20261129 — genuine native functional stage

Project: AETHERFALL: REALMS COLLIDE. Owner-directed incremental development of approved ThornDell. Authorised executor: ChatGPT via connected Samsung phone Termux Godot and existing GitHub branch. Base: earlier isolated [ThornDell visual evidence](../README.md) on PR #46. This PR is **not a merger into the production game** or authority to change its approved assets.

## Owner source and scope

- Exact **owner-provided original Meshy GLB**: `export_Meshy_AI_2026-11-26_19a785.glb`, **176,165,288 bytes**, SHA-256 `bab6c14c3ec279c3ffd30d744fdf35e7248152fed0acea5fc69e9161d1d1091f`.
- Original source was inspected, copied unchanged into an **isolated Termux replay project**, and imported successfully into genuine Godot. No geometry or textures were reauthored or published in this PR.
- glTF source: **4,282,582 triangles**, **0 skins**, **0 imported animation clips**. Hero movement is an unrigged rigid-body transform. Do not represent this as a character animation.
- The owner-approved antlers, tree body, palette, Root Bulwark shape and previous source image remain unchanged. Function values in this stage are provisional test-only, **not an approved final hero kit**.

## What was actually implemented

A `CharacterBody3D` capsule controls the exact original source's rigid transform. A `StaticBody3D` arena floor provides collision. A separate target has real collision and a 100-HP counter. Player movement and jump use action input. Root Bulwark enables a real blocking `CollisionShape3D` against ray attacks; Venom Field applies time-based damage to an in-range target; Guard cuts scripted incoming damage by 60%; each has a cooldown. Touch-layout **buttons are connected to the gameplay methods**, and the test checks their signal callbacks. A scripted AUTO walkthrough turns the prototypes on for visual inspection.

**Limits:** No independent physical touch/Xbox input verification, actual enemy AI, netcode, 1P/3P rig animation, LOD, end-to-end original game integration, hero kit owner approval, hardware/GPU FPS certification or release readiness.

## Real native engine evidence

- Device: connected **Samsung SM-F976B Android 17** in Termux, **Godot 4.7.stable.termux**, X11 display, Mesa 26.0.6 **llvmpipe software renderer**. This is a native Android-hosted Termux engine test, **not** an installed game APK or accelerated Android UI.
- Godot headless functional test `replay/trial_test.gd`: **24 checks passed, exit 0**. Includes source scene loading, exact original model attachment, forward movement, real floor/jump physics, barrier collision and attack ray interception, unblocked attack and target HP, venom DoT, damage mitigation, cooldowns, connected button signals and AUTO toggle. [Actual phone log](native_functional_test.log).
- Root-cause repair: original synthetic jump edge could be missed between physics ticks; new input-state edge tracking passed the subsequent native test. The owner source remains untouched.
- Source used in **final post-repair screenshot/video**: `replay/training.gd`, Git blob `a9eaba7b26437502527431e4990b87b5c915b8be`. Godot native render: **36 frames at fixed 12 movie FPS**, **1152 × 648**, 3.0 second MP4. X11 llvmpipe render took **44 seconds wall time**, **not** real-time gameplay. Automated walkthrough triggers effects; no human input is shown.
- MP4 SHA-256 `8eaaf4fa96995ccaa27d0d4206f693b75ac0a8c7e41d8f633753366f08c9b530`, Git blob `2257d480d5ce96387be1c536ebf86938d0fe98e2`. It is genuine Godot-rendered video. FFmpeg recompressed the engine capture without generating missing frames.
- Captured screenshots are real frames from that MP4, not generated concept art.

![Native physical wall and target](trial_root_wall.png)

![Native venom/guard and declining target HP](trial_guard_and_venom.png)

[Watch **actual Godot MP4**](ThornDell_Trial_ExactSource.mp4)

## Replay instructions

1. Preserve and verify the original high-poly GLB SHA-256 above. Add a local copy as `replay/assets/ThornDell_Original_Meshy_19a785.glb`. Do **not** overwrite the owner original, republish it or mark it as a verified production runtime asset.
2. In the isolated `replay/` folder, use Godot 4.7 to import the GLB, then run `res://training.tscn` rather than the earlier static `res://main.tscn`.
3. On a graphical runner, **WASD** movement, **Space** jump, **Q** Root, **E** Venom, **F** Guard, **R** Attack and **0** AUTO on/off are implemented for this trial. On-screen ROOT / VENOM / GUARD / ATTACK / AUTO controls are actual buttons. Their mouse/touch operation on the owner phone has not been demonstrated.
4. To re-run the genuine native synthetic test: `godot --headless --path replay --script res://trial_test.gd`. Expected line begins `THORNDELL_FUNCTIONAL_GODOT_PASS`. This is not equivalent to controller, device touch or end-to-end production gameplay tests.

## S.I.R.E. closeout

WHAT HAPPENED: a real approved 4.28-million-triangle model now participates in a controlled Godot movement/ability prototype, rather than just a static 3D scene.

WHY IT MATTERS: we can verify real geometry loading, movement, collision and ability state in native Godot before investing in rigging.

WHAT WAS FIXED: jump edge handling; clear physics/UI status; actual collision and HP instead of visual-only claims.

WHAT WAS VERIFIED: native import, 24 passing headless functional checks, 36 real rendered frames and SHA-pinned source identity.

WHAT REMAINS: retopology/LOD, rigging, animation, full gameplay/ability approval, accelerated runtime/device FPS, controls on physical devices and guarded integration with current Unbound Reach branch. Preserve existing canon/visual identity. Main untouched; owner and independent review before any merge.
