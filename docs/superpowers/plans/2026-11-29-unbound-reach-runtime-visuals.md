# Unbound Reach Runtime Visual Upgrade Implementation Plan

> For agentic workers: follow code-work / test-driven-development, then independent existing GitHub CI. Keep the PR draft until owner review.

**Goal:** replace the bare bridge's appearance with a low-cost gothic arcane visual layer that preserves gameplay.
**Architecture:** One new Godot Node3D creates visual-only themed child layers after the existing valley builds. Repeated elements use MultiMesh; no edited collider, character canon or bootstrap scene.
**Stack:** GDScript on Godot 4.7; pinned official 4.7.2 Linux GitHub runner; native Termux secondary verification.
**Spec:** `docs/development/AF_UNBOUND_REACH_VISUAL_V01.md`

## Steps
- [x] FIND: inspect actual range scripts, source locks and previous runs.
- [x] RED: add a Godot scene test that fails because `ArcaneArtPass` is absent; observe nonzero exit.
- [x] BUILD: introduce the named art layers and high/low tiers; avoid new collision.
- [x] GREEN: verify both tiers and original bridge + simulated mobile tests on Termux.
- [ ] TEST: pin both visual tests into the official 4.7.2 GitHub native job; verify source safety and WebGL launch.
- [ ] SHOW: inspect native screenshot/video from the exact commit, with evidence hashes.
- [ ] HARDEN: fix any engine/WebGL errors without changing canonical art.
- [ ] PROVE/FINISH: record exact commit, test verdict and still-unverified device capture; keep draft.

**Highest risks:** obstructed aimline, accidentally colliding props, WebGL MultiMesh rendering, mobile shader/lighting budget, mistaken generated-image-as-runtime evidence.
