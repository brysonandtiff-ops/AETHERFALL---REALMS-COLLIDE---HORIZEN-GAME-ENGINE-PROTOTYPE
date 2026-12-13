# Capture groups — current lifecycle follow-up

## Latest completed hosted result

[Run 49126520744](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49126520744) tested head **8d275f984abbc2d89d1269702ebfd2e615efff02** through PR merge **582de3a7dceca9eb4b2fdadca73fe73789cb22fd**. Both identify tree **967045a49690ecb660f3e91f3954a2abd307421f**. It completed on 13 December at 16:04:05 UTC, or **14 December 00:04:05 in Perth**, with **49 of 53 graphical groups passing**. Static validation and 202 Python tests passed; all 27 original full native preparation suites passed. There were 51 successful jobs and five failed jobs, including the final gate.

The four capture failures are preserved; none is promoted to complete evidence:

| Group | Native result | Concrete failure | Preserved media |
|---|---|---|---|
| unified-startup | Exit 0, full visual marker, 1245.863 seconds | Shutdown reported two leaked ObjectDB instances and one resource still in use. Strict log validation rejected the result before encoding. | All 240 numbered frames and 7 auxiliary PNGs; no completed movie. |
| thorndell-trial | Exit 0, full trial marker, 556.028 seconds | The same shutdown errors after returning to the title. | Both required PNGs. |
| command-gallery | Exit 0, phase=gallery marker, 131.396 seconds | The same shutdown errors after the gallery→Reach→Hub→title chain. | Both required PNGs. |
| damage-CHR_Syphra | Exit 124 after 620.511 seconds | Operation timeout. All six cast progress markers and 84 frames exist, but the final required checks and shard completion marker did not finish. | All 84 numbered frames and 3 required stills; no completed movie. |

The [final gate job](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49126520744/job/151135833755) received successful static/source results and a failed capture result. It exited 1, skipped collection and produced no final complete artifact. No job-level timeout or failed evidence upload was observed. The older run remains failed after a repair is proposed or published.

## Bounded repairs in this source

**Audio teardown.** The three title-ending tests now invoke a shared test-only cleanup after their assertions and saved frames. The exact title WAV and player pattern reproduce the two native leaks even with exit 0 under Godot 4.7.2 and Dummy audio. Verbose output identifies AudioStreamPlaybackWAV and AudioStreamWAV/Hall.wav. Stopping playback or advancing one/two process frames did not resolve it: fixed-FPS frames can finish before the real audio mixer advances. The helper stops active players, observes two real mixer intervals, permits the main-thread release update and uses a one-second mixer-stall deadline checked between process frames. This is not a strict total wall-time cap; the existing operation timeout remains the hard bound. It does not change production music or filter engine errors.

A new mandatory native regression starts actual Hall.wav playback in headless mode, checks the active WAV/player, drains it and requires clean shutdown. All 27 prior native preparation suites remain, making **28 required suites**. Ordinary headless title tests had skipped the graphical title's music branch; the new regression covers that missing lifecycle directly.

**Kraitor first-frame readiness.** Genuine hosted motion frame 0 showed the world and caption without the forearms; frame 1 and later samples showed the gauntlets. The motion-only test had just enabled a previously disabled arm SubViewport. Before recording frame 0, the test now holds the original Idle pose at manual time zero, waits for two genuine post-draw completions, checks rendered nonempty arm content and checks the pose stayed at zero. All seven original clips, 178 saved frames and the RiftKnuckles rendered-pixel assertion remain. Native tests do not prove the graphical first frame is repaired; a new genuine capture is still required.

**One measured budget exception.** Only damage-CHR_Syphra changes from a 620-second operation/14-minute job to **960 seconds/20 minutes**. The final saved frame appeared about 529 seconds after native startup. Source has 30 required waits after that final capture: 3 reset physics waits, 10 strafe waits, 16 live-effect physics waits and 1 picker process wait. The exact number still pending when timeout occurred is unknown. Using the earlier scheduling reference gives 529 + 30×(170/18) + 120 = about 932 seconds. This is a scene-dependent projection with setup margin, not a measured completion time or production FPS claim. The same hero's earlier e923 run completed in 557.454 seconds, demonstrating runner variation. Its assertions, six casts, 84 frames, resolution and fixed-FPS setting remain unchanged. Every other operation/job budget is unchanged.

## What was verified locally

Against the 8d275 baseline plus the exact candidate files recorded in [verification.json](../../evidence/capture_lifecycle_followup_20261214/verification.json):

- Structure validation and Bash syntax passed.
- **204 Python tests passed**, including 31 focused orchestration tests. A final 31-test run followed a comment-only clarification; executable Python and all native source were unchanged.
- **All 28 full native Godot suites passed** with their required completion markers and strict error scanning. The testbed used the existing imported asset cache; this was actual local headless execution, not a fresh hosted graphical import.
- The exact-WAV cleanup also passed separate real native runs at fixed FPS 24, 30 and 60. Failed baseline and intermediate cleanup attempts remain in the evidence record.
- The task-owned full source was temporarily overlaid with only the nine code allowlist paths, then restored byte-for-byte with original modes and prior file absence verified. The publication checkout, production gameplay/art, saved games and existing branches were untouched.

The candidate's native runtime source hashes match those actual runs. Independent review and a later source-bound hosted graphical run remain separate checks. No complete rendering, physical-device, human-input, performance, canon or release pass is claimed by these local results.

## Preserved media and orchestration contracts

The required graph remains **53 groups, 89 unique PNG paths, 29 raw group videos and 8 final videos**. Damage requires 53 casts/742 frames and Tank requires 52 casts/728 frames. Kraitor 178, Syphra 152, Nyxara 150, range 180, unified 240 and ThornDell 168 remain unchanged, giving 2538 final decoded frames. All existing gameplay and capture assertions remain. The current phase layout and original scheduling evidence are recorded in [Secondary capture phases](SECONDARY_CAPTURE_PHASES_2026-12-13.md).

One identified source ZIP and the native preparation logs are uploaded once. Each graphical group executes that source. Collection requires every successful phase, matching source/plan/contract identity, exact file manifests, clean native completion markers, PNG decoding and full H264 decoding/counts/resolution/duration. Missing phases, errors, mixed source, shortened or corrupted media still fail.

Only standard ubuntu-latest runners are selected, with max 12 concurrent capture jobs, one-day artifacts and a 50-minute per-job ceiling. Except Syphra's measured 20-minute exception, hero and menu jobs retain 14 minutes. The continuous 180/240-frame movies keep their existing 45/50-minute jobs. This follow-up adds no redraw suppression, frame replay, synthetic gameplay, reduced quality, paid runner, deployment or CI-log bypass. The hero scripts retain their pre-existing warm-up render-loop behavior unchanged.

## Local use and remaining acceptance

The full sequential mode remains available with every original capture and assertion. Its native preparation now additionally requires the audio shutdown regression:

    GODOT=/path/to/Godot bash tools/unbound_reach_evidence.sh /tmp/new-complete-evidence

For grouped execution, prepare a fresh source folder from a clean committed checkout using AF_EVIDENCE_MODE=prepare. The matrix command returns target/job_timeout rows for every mandatory group. Capture all targets and collect every separate package; old receipts cannot be reused as proof of a new source.

A genuine hosted run of this combined source must finish all 53 groups, all 28 native suites and the final complete collector. Inspect Kraitor frame 0 and clip boundaries, the three clean title shutdowns and Syphra's final checks. Full media inspection and owner visual review remain distinct from automated acceptance. Existing observations include test-only hero/action caption overlap with the controls helper and a world-space HEALTH NODE label clipped at the far-right viewport edge in one Syphra still.

Physical controllers/phones, two-machine Wi-Fi, same-device Together Mode, exports, human visual-canon approval and release acceptance remain separate gates.

## Historical evidence

The [e923 run 49118565452](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49118565452) passed all 23 hero groups but failed its eight combined secondary time limits. Its two validated role montages are partial-overall-run evidence for e923 only. The earlier [adb2b7d run 49113132708](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49113132708) was cancelled during monolithic rendering and retained six PNGs, no completed video. Neither establishes success of this later source.
