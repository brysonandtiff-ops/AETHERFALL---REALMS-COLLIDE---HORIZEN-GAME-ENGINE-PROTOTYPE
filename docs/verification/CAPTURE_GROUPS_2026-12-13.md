# Complete capture groups — 13 December 2026

## What happened

[PR67 run 49113132708](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49113132708) passed 173 Python tests, native import/startup and all nine Starfall suites, including 45/45 input assertions. Its first large Damage rendering sequence then exceeded the existing 14-minute job budget. The job was cancelled; its always-run upload preserved six genuine screenshots and no finished video.

That run used source head `adb2b7db97d5a54418be9ddcbbb135503cc361d2` through merge `884501cee29556fdc77059f2e6f27ecf46a3baca`. Both have tree `687474fe847ea9456e392722ec250b6cccb5488d`. The new native suites finished in about 25.5 seconds. The rendering timestamps show Lockjaw and then Syphra progress, so the failure is not evidence that those native suites hung.

## What this repair changes

The same capture workload is divided into 31 independently bounded groups: 12 Damage heroes, 11 Tank cases including the alternate Vellaris kit, and eight groups containing the existing secondary captures. A final collector requires every group from the same prepared source.

The original full-roster native checks still run first. Filtered graphical tests use separate `SHARD_PASS` markers, validate the selected hero against a checked contract, and require that hero's original action count. Unknown hero IDs fail. The collector then requires all 53 Damage casts and 52 Tank casts; it assembles their genuine captured clips in the original roster order and verifies 742 and 728 decoded video frames.

Every existing screenshot and video remains required: 89 screenshots and eight final videos. Each group retains the original rendering resolution, renderer, timing/sampling settings, per-command limits and test assertions. The default local shell command still performs the complete sequential capture. No gameplay, artwork, model, saved-game or engine-version change is included.

The source ZIP and all 27 headless-suite logs are uploaded once. Render groups read that immutable archive, verify its hash and commit comment, and upload only their own logs, media and source-bound receipt. Successful groups retain raw-frame hashes; failed groups retain their partial raw frames. The collector checks complete group membership, source and contract identity, file hashes, native PASS/error logs, real PNG decoding, video dimensions, duration, decoded frame counts and a full error-failing video decode. Missing, duplicate, changed, failed, corrupt or mixed-source groups cannot become a complete pass.

The existing `native-godot-4-7-2-smoke` check name is retained as the final complete-coverage gate. Source preparation and partial captures alone do not make that check green.

## Execution and storage boundaries

The workflow uses only standard `ubuntu-latest` runners, keeps 14-minute job caps and permits at most 12 capture jobs concurrently. GitHub may queue them under the account's own limits. All new workflow artifacts retain for one day. There are no paid runner, resource-purchase, deployment or cache changes. The original cancelled run and artifact remain preserved.

Each isolated render job must download the same source archive to execute it; the 270 MB archive is not republished in every group's output. The final media package references the single source artifact and contains no duplicate source ZIP.

## What was checked locally

Actual Godot 4.7.2 on Linux completed 23 filtered hero tests, both original full-role tests, and the 45-assertion input regression. Two unknown-ID tests returned the expected nonzero result. That is 28 accepted outcomes: 26 successful executions and two deliberate rejection cases. The full-role checks still account for 53 Damage and 52 Tank actions.

The full Python suite passed 194 tests, comprising the original 173 and 21 new adversarial orchestration tests. Structure validation passed. The workflow parsed, all 11 shell blocks passed Bash syntax checks, triggers stayed unchanged, and all newly uploaded artifacts use one-day retention.

A separate integration test used disposable, explicitly synthetic PNG/H.264 fixtures to exercise the real FFmpeg/ffprobe decoder and collector. It assembled all 31 groups into 89 fixture PNGs and eight fixture videos, including 742/728-frame concatenations, and rejected a re-sealed short video, a corrupted PNG and a corrupt video whose frame-count metadata still appeared complete. These fixtures are **not Godot, gameplay, graphical or device proof** and are not presented as game evidence.

Independent review identified two corrections before publication: the Thorndell screenshot operation must inherit the original forced touch UI, and metadata/frame counts alone do not guarantee video decoding succeeds. Explicit touch configuration and full decoder validation now cover those cases, with regressions. Final independent approval is recorded separately.

Exact candidate file hashes, native commands, raw native output and local verification scope are in [the verification record](../../evidence/capture_groups_20261213/verification.json). Candidate identity at this point is the published repair baseline plus the listed harness file hashes; this document does not invent a later commit.

## What remains

The complete 31-group graphical workflow has not run on this candidate at the time of this record. The new grouping's wall-clock completion must be observed in hosted CI. No full graphical pass is claimed from local headless or synthetic collector tests.

Physical controllers and devices, two-machine Wi-Fi, same-device Together Mode, exports, human visual-canon acceptance and release acceptance remain separate gates. The six genuine screenshots from the cancelled baseline run retain their original source identity and do not establish a pass for this new harness.

## Local use and recovery

The existing full command is unchanged:

```sh
GODOT=/path/to/Godot bash tools/unbound_reach_evidence.sh /tmp/new-complete-evidence
```

For the grouped path, prepare a new source directory from a clean committed checkout with `AF_EVIDENCE_MODE=prepare`, then use `unbound_reach_evidence_shards.py capture` for every ID returned by its `matrix` command. The `collect` command requires the source directory and a parent directory containing every separate group folder. It refuses partial input.

Revert this harness-only change to restore the previous sequential hosted workflow. The earlier input reliability repair is independent and remains intact.
