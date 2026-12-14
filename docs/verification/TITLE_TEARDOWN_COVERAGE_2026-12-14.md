# Complete test-only audio teardown coverage

## What happened

The graphical `kumbralo-trial` job in run `49135309018` completed its gameplay assertions, saved its three required images, printed the original full PASS marker and exited with code 0. Godot then reported two leaked ObjectDB instances and one resource still in use. The strict evidence gate correctly failed the job. The observed operation took 603.062 seconds, below its unchanged 620-second limit.

That run tests source `6233982aa18083aca3f2ef3c46f70a24df22d30d` through merge `5d3130b50ff3685718bdf6561370b503a3101bc7`, with equal tree `1d68bb787c9bd3c7b959d7cd5ef943fe8833c87f`. Kumbralo's test, title scene, startup script and `Hall.wav` bytes are identical to the earlier `8d275f9` run that passed. Its three PNG hashes also match that earlier run. This establishes an intermittent uncovered shutdown path, not a new art or gameplay change. The hosted nonverbose log identifies leak counts; concrete leaked classes come from the separate native reproduction below.

The published run is now terminal: 52 of 53 graphical groups passed, Kumbralo alone failed, the final gate failed and complete collection was skipped. Its preserved raw media remains genuine evidence of that source, not full acceptance of the run or this new repair.

## Why the earlier coverage was incomplete

The 53 graphical capture groups use 17 test drivers and 58 explicit exit sites. Twelve drivers, representing 48 groups, visit the musical title. Only `command_menu_test`, `thorndell_trial_test` and `unified_playtest_capture` drained audio at their normal endings; their early exits remained uncovered.

Fourteen drivers had no audio drain at their normal ending: `damage_reach_views_test`, `dreadhull_drill_test`, `hero_roster_test`, `kraitor_trial_test`, `kumbralo_trial_test`, `lockjaw_trial_test`, `nyxara_trial_test`, `reach_hero_playtest_test`, `roster_practice_test`, `syphra_motion_capture`, `syphra_trial_test`, `tank_reach_views_test`, `thorndell_motion_capture` and `unbound_reach_capture`.

The five groups that do not visit the title still run with the real `ReachDisplay` autoload. In graphical mode it creates six `AudioStreamPlayer` cue voices, and button or trial actions can play them. This is why the repair covers all 17 capture drivers. Ordinary entry to the Reach does not itself start the optional tour music. The title, optional tour and global cue voices use the base `AudioStreamPlayer` class; the separate Starfall battle's `AudioStreamPlayer3D` constructor is outside these capture routes.

## What changed

The existing test-only `capture_audio_shutdown.gd` gains an awaited `finish(tree, exit_code)` entry point. It calls the unchanged real-mixer drain, then quits with the requested code. A requested nonzero code is preserved even if cleanup fails; failed cleanup promotes a requested code 0 to code 1.

All 58 exits in the 17 capture drivers now await that finalizer. The asynchronous call chain is explicit, including the Tank shard selector inherited by Damage, Reach's failed picker route, and every inline Unified/ThornDell failure helper call. The three existing normal-tail audio-drain assertions remain intact. Their finalizer consequently performs another safe teardown check after those assertions.

Two Python contract regressions follow the actual capture plan and GDScript inheritance. They reject bare or unawaited capture exits and unawaited asynchronous failure/shard callers. The existing 31 orchestration tests are unchanged.

The complete original driver bodies match after normalizing only the declared finalizer/preload/await changes. All gameplay assertions, original exit expressions, phase selection, PASS markers, captures, input sequences and frame loops are preserved. Production scenes, audio, art, saved-state code, workflows, strict error matching and scheduling budgets are unchanged.

## What was verified

The native engine was Godot `4.7.2.stable.official.ed1daf0bf`, with the real Dummy audio mixer. These are headless checks, not graphical captures or physical-device tests.

| Evidence | Source and result |
|---|---|
| Published Kumbralo native reproduction | Exact published game bytes plus an explicitly labelled fixture that adds the real title WAV/player pattern on each actual title transition. The inherited gameplay test visits the title twice, prints its original PASS and exits 0, then leaks `AudioStreamWAV`, `AudioStreamPlaybackWAV` and `Hall.wav`. |
| Final Kumbralo native fixture | Same inherited gameplay/return route and same real-WAV fixture. Original assertions pass; the helper stops one player, observes the real mixer interval and exits 0 without the leak. |
| Final requested-exit fixtures | Active real Hall WAV playback is drained before requested exits 0 and 7. The actual child-process exit codes remain 0 and 7; neither leaks. |
| Final rejection paths | Four capture-only drivers correctly reject headless/missing capture prerequisites; Tank and Damage reject an unknown capture shard. All six exit 1 with the expected diagnostics, without script errors or shutdown leaks. These are passing negative checks, not successful graphical captures. |
| Final Python/static gates | 206 Python tests pass, including all 33 orchestration tests; structure validation and shell syntax pass. |
| Preliminary full native matrix | All 28 existing native suites pass, plus the eight exit/rejection cases. This batch used helper SHA-256 `040c08c3ec93565da30d962938a8b4f969e27c9d97aac60363399b89ffce3896`, before the final one-expression nonzero-exit correction. It is not claimed as a fresh full 28-suite run of the final helper. |
| Source preservation | Full checks bound 823 tracked base paths before candidate overlays. Every temporary source byte, mode and prior absence was restored. The published checkout stayed at `6233982` with its original clean index. |

The final helper SHA-256 is `efa29c085178fe37fb8de6be19262c6dd6a8708c650aca5a3afabdbda0ec6b9c`. Its exact bytes were exercised by the final nine native cases and final Python/static gates. The mixer-stall failure branch was not forced in these executions; its fail-closed exit rule was reviewed in source. Existing mixer waits, deadline semantics and strict log matching were not weakened.

The new Python regression tests fail against the published capture drivers: 33 tests run with 31 failing subcases. The same regression logic passes after the repair. All failures and preliminary results remain in the evidence record.

## Capture contract and remaining scope

The plan remains exactly 53 groups, 89 required PNGs, 29 raw group movies, eight final movies and 2,538 required video frames. The matrix, time budgets, 28-suite preparation contract and strict error expression are byte/semantic identical to the published base. No new timeout, frame omission, redraw suppression, art substitution, error suppression or reduced capture gate is introduced.

No graphical run of this new candidate was executed locally: the local session has no display, and the completed hosted run belongs to published `6233982`. Native headless fixture success does not establish graphical title teardown, every-frame visual quality, human controls, physical-device behavior, performance or release acceptance. Publication and a new exact-source hosted run remain parent-coordinated steps; the prior run has reached a terminal state.

This repair covers the attached base-class audio players on the audited routes. It does not claim a universal guarantee for detached/retired audio with no attached streams, spatial players outside the plan, a player restarted by unrelated code during shutdown, or externally terminated processes. Forced timeouts and engine termination remain failures.

## Reproduction and preserved proof

The [verification record](../../evidence/title_teardown_coverage_20261214/verification.json) contains source hashes, the pre-edit caller inventory, contract comparison, exact commands, original raw logs and the full text/hash of both native fixtures and the temporary-overlay runner. These diagnostic sources are preserved in Git, rather than depending on a scratch-only file.

Use an isolated checkout with the matching imported assets. Extract `reproduction_sources["kumbralo_title_audio_fixture.gd"].text` to `game/tests/__kumbralo_title_audio_fixture.gd`, then run:

```sh
godot --headless --audio-driver Dummy --verbose --fixed-fps 30 --path game --script res://tests/__kumbralo_title_audio_fixture.gd
```

The fixture adds real audio because the production title intentionally does not create its music player under headless execution. It does not change the inherited Kumbralo gameplay, input, assertions or return route. Repeating it against base `6233982` and the reviewed candidate demonstrates the recorded leak contrast; exact commands and source identities for the actual executions are retained in the verification JSON.

Extract `reproduction_sources["finish_exit_fixture.gd"].text` to `game/tests/__finish_exit_fixture.gd`. Run the command below with arguments `0` and `7` and inspect the real process exit code plus the complete log:

```sh
godot --headless --audio-driver Dummy --verbose --fixed-fps 30 --path game --script res://tests/__finish_exit_fixture.gd -- 7
```

The full temporary-overlay runner is session-specific provenance. Its recorded before/after witnesses establish restoration in the audited workspace; they are not an instruction to overwrite another checkout. The two small fixture commands above are the portable reproduction boundary.
