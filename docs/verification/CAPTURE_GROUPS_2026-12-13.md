# Capture groups — 13 December 2026

## Current status

The latest observed hosted run, [e9236e0 / 49118565452](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49118565452), **failed its complete graphical gate**. Static validation, 194 Python tests and all 27 native preparation suites passed. All 23 hero render groups passed, covering 53 Damage casts/742 frames and 52 Tank casts/728 frames. The eight combined secondary groups reached their per-operation time limits. The final check correctly rejected incomplete evidence.

This revision divides the secondary work into semantic phases, giving **53 mandatory groups**. It preserves the same 89 required screenshots, 29 raw group videos and 8 final video identities. This source has local native and orchestration checks; its hosted graphical execution remains pending until a later source-identified run. Earlier media remains labelled with e9236e0 and is not evidence that a later revision passed.

The detailed phase design, scheduling measurements, full budget table and current acceptance boundary are in [Secondary capture phases](SECONDARY_CAPTURE_PHASES_2026-12-13.md). Raw local receipts and payload identities are in [the verification record](../../evidence/secondary_capture_phases_20261213/verification.json).

## Preserved contracts

The 23 hero group contracts are unchanged. The final collector still requires 53 Damage casts and 52 Tank casts and verifies 742 and 728 decoded frames in their canonical-order clips. Native imported animation lengths establish 178 Kraitor frames and 152 Syphra frames; their existing native frame-count markers are also required. Nyxara 150, range 180, unified 240 and ThornDell 168 remain unchanged. Together these are 2538 frames in 8 final videos.

The source archive and 27 full native-suite logs are prepared and uploaded once. Every render phase executes that same identified source. The collector requires all 53 successful phase receipts, matching source/plan/contract identity, exact file manifests, error-free native completion markers, PNG decoding and complete video decoding/counts/resolution/duration. A complete source job or a partial role montage does not make the final native-godot-4-7-2-smoke gate green.

Only standard ubuntu-latest runners are selected, with at most 12 capture jobs concurrently and one-day artifact retention. Hero and menu jobs retain 14-minute limits. Projected phase budgets are bounded at 50 minutes; the intact 180/240-frame continuous recordings have dedicated 45/50-minute jobs. No renderer suppression, window replay, synthetic gameplay, reduced media quality, asset, production gameplay, save, engine or deployment change is included.

## Local use

The original full sequential shell is byte-for-byte unchanged:

```sh
GODOT=/path/to/Godot bash tools/unbound_reach_evidence.sh /tmp/new-complete-evidence
```

For grouped execution, prepare a fresh source folder from a clean committed checkout using AF_EVIDENCE_MODE=prepare. The matrix command now returns an include array with target and job_timeout for every mandatory group. Execute capture for every target; collect requires a parent folder containing every separate group and refuses partial, duplicate or mixed-source input.

## Historical evidence

The earlier [adb2b7d run 49113132708](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49113132708) was cancelled during the monolithic render sequence. It preserved six genuine PNGs and no completed video. Its native input repair, including 45 input assertions, was separate from the rendering time limit.

The [initial 31-group design record at e9236e0](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/blob/e9236e062c2fd7a3a05d4e370bb5e1b21a0714ce/docs/verification/CAPTURE_GROUPS_2026-12-13.md) and [initial verification JSON](../../evidence/capture_groups_20261213/verification.json) remain historical source-bound records. The later e923 run produced 23 genuine hero clips; two independently validated stream-copy role montages are partial-overall-run evidence. Their test-only hero/action label overlaps the top-left controls helper in sampled frames. Automated acceptance is not flawless visual or canon approval.

Physical controllers/phones, two-machine Wi-Fi, same-device Together Mode, exports, human visual-canon approval and release acceptance remain separate gates.
