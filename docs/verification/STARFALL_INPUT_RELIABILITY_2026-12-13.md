# Starfall input reliability — 13 December 2026

The two input defects identified in the 0.6.0 review are repaired in the source accompanying this record. A reliable LAN skill or jump is no longer discarded solely because a newer movement packet arrived first. Disconnecting the active controller now releases its cached state and device ownership. Fresh native regression tests reproduced both defects before the repair and passed after it. Physical controllers, separate-machine networking and same-device Together Mode remain open gates.

## Source and execution identity

The isolated checkout started from branch `codex/aetherfall-unbound-evidence` at commit [`045b544fa435be370dea2582ddf661f9549c1ba2`](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/commit/045b544fa435be370dea2582ddf661f9549c1ba2), tree `38d2aa788e69a4c5041f373a5f0f7a0dfcf6beeb`. The baseline was checked against the live branch before work. These fresh results apply to that baseline **plus the accompanying repair**, not to the unchanged baseline or an earlier PR. The repair was uncommitted when tests ran; the source hashes in the [evidence record](../../evidence/starfall_input_recovery_20261213/verification.json) identify the tested bytes. No final commit SHA is invented here.

Engine: `4.7.2.stable.official.ed1daf0bf`, Linux x86-64, headless. Engine executable SHA-256: `8d106cbe6144c2dc7e881d61d2429c1a8a76e6b22ef48bd5e48dcf934953f71e`. Every run used its own XDG data/config/cache directories. Existing owner worktrees, saved games, art and imported model source were not edited.

| Changed runtime source | SHA-256 |
| --- | --- |
| `game/scenes/levels/realms/unbound_reach/starfall/private_room.gd` | `5ce0323ab852918334c49115b1e59b38fe97b77c37d85641d18379f9497ce5d0` |
| `game/scenes/levels/realms/unbound_reach/starfall/match.gd` | `37c02aa651a05488e1694023240d5c23652d6ed78d0f0d257f7c2e81496ea42e` |
| `game/tests/starfall_input_recovery_test.gd` | `5610ca24c8807970e497d1323ede1fc6941d81adf9e4ea64fcd2ada5594bee50` |

## What failed and what changed

### Delayed reliable actions

`private_room.gd` sends movement with unreliable ordered delivery and skill/jump packets with reliable delivery. One shared receive sequence previously caused a movement update at sequence 11 to discard a later-arriving reliable action at sequence 10. Godot documents those transfer modes as independent streams on the default channel; their relative arrival order is not a shared ordering guarantee. See the [official MultiplayerPeer reference](https://docs.godotengine.org/en/stable/classes/class_multiplayerpeer.html#class-multiplayerpeer-property-transfer-channel).

The repair keeps a separate `action_received` sequence. New movement still updates movement, facing, focus and held input. A new reliable action can be accepted independently without rolling back that newer movement. Duplicate or older actions are rejected; invalid packets cannot advance either counter. Input observed while dead is consumed without replay after revival, and both counters reset at the start of a new round. Packet shape, protocol version, host authority and gameplay rules stay unchanged. This is a repair to action freshness, not a redesign into an action queue or lag-compensation system.

Only fresh movement refreshes its 0.28-second deadline. Expiry clears continuous movement/held input independently from a newly queued reliable action, so a late action neither prolongs stale movement nor disappears when movement expires. An independent native probe confirmed that movement aged 0.27 seconds becomes zero after another 0.02 seconds while the delayed skill still executes.

The regression deliberately delivers packets in the problematic order through the real receive path. It verifies that skills reach actual combat cooldowns and that a legal jump reaches character movement. Additional cases cover duplicates, older actions, malformed future input, wrong rounds, revival, movement timeout, delayed actions after timeout and sequence restart on rematch. These deliberate packet injections establish receive-path behavior; the separate loopback tests exercise real ENet transport.

### Controller disconnect

The match now subscribes to `Input.joy_connection_changed`. A disconnect matching the active controller calls the existing `reset_device()`, clears pending one-shot input and releases the device slot. Unrelated disconnects and connection notifications preserve the active input. Keyboard movement and saved controller mappings/settings remain intact, and a replacement controller can claim the slot without restarting.

The regression sends real Godot input objects through the match adapter and emits the Godot disconnect signal. It covers stick/held-trigger state, queued jump/action cancellation, ownership, unrelated events, replacement, a late old-device event and pause/resume. **This is a native engine test of software state, not a physical USB, Bluetooth or Xbox controller test.**

## Fresh verification

The machine-readable [evidence record](../../evidence/starfall_input_recovery_20261213/verification.json) contains commands, timestamps, exit codes, raw test output and output hashes. Older saved-review claims are not counted as new executions.

| Check | Observed result | Meaning |
| --- | --- | --- |
| New regression against unchanged baseline production files | Exit **1**; **45 assertions, 15 failures** | Reproduced the two defects and their downstream effects. The assertion count is not a count of distinct defects. |
| New regression after both repairs | Exit **0**; **45 assertions, 0 failures** | Receive-path and controller-signal behavior passed. |
| `starfall_match` | Exit 0; PASS | Existing 12-hero / 60-action match coverage. |
| `starfall_alpha`, `starfall_kit`, `starfall_team`, `starfall_feel`, `starfall_arrival`, `starfall_light` | Each exit 0; PASS | All six existing suites ran in the real engine. |
| `starfall_routes` | Exit 0; **24/24 Starfall and 36/36 Vesper** | Every existing traversal in both arenas passed. |
| Starfall teammates, two native processes | Host 0, guest 0; both `PRIVATE_LAN_PASS` | Loopback UDP, play/results/rematch and guest departure with bot takeover. |
| Vesper opponents, two native processes | Host 0, guest 0; both `PRIVATE_LAN_PASS` | Loopback UDP, play/results/rematch and host departure returning the guest Home. |
| Python unit tests | Exit 0; **173 passed** | Source and adversarial validation. Intentional negative-fixture messages are retained in the raw log. |
| Structure validator | Exit 0; PASS | Repository structural gate. |
| Evidence runner shell syntax | Exit 0 | `bash -n tools/unbound_reach_evidence.sh`. |
| Native editor import and main-scene startup | Each exit 0 | Fresh headless import and five main-loop iterations; no graphical claim. |

The eight existing Starfall suites and the new regression are now wired into `tools/unbound_reach_evidence.sh`, each with an explicit PASS marker and engine-error rejection. The routes suite gained a success marker after its existing assertions; its route logic was not changed. All nine native suite commands were executed locally on the repair. **The entire hosted workflow and its graphical capture steps were not run.** The two-process LAN scenarios remain separate because their process coordination and timing differ from accelerated single-process suites.

### Reproduction commands

From the repository root, using the recorded Godot version and isolated XDG directories:

```bash
python3 -m unittest discover -s tests
python3 tools/validate_structure.py
bash -n tools/unbound_reach_evidence.sh
"$GODOT" --headless --path game --editor --import --quit
"$GODOT" --headless --path game --fixed-fps 60 --script res://tests/starfall_input_recovery_test.gd
```

The evidence record includes each existing suite's full command. For LAN, start host and guest as separate processes with `--max-fps 60 --script res://tests/starfall_lan.gd -- host` / `-- guest`. Add `crown opponents` to both processes for the Vesper scenario. Wait for `OPEN true` in the host log before starting the guest and give each process separate save/config/cache paths. The regression accepts `-- network-only` or `-- controller-only` to isolate the two boundaries. To reproduce the failure, use a separate copy of the baseline with the regression added; do not overwrite an active worktree.

### Failed attempts retained

An early jump assertion ran before the fresh spawn had floor/coyote grace. The fixture was corrected to exercise a legal coyote-time jump; the complete regression was then rerun against baseline production files, yielding the recorded 45 assertions and 15 failures before repair.

The first repair passed an earlier 42-assertion regression, but independent review found that a delayed action refreshed the movement timeout. That intermediate candidate is superseded. The final regression adds the timeout-boundary cases, and the final repair separates continuous-state expiry from one-shot delivery. The 45-assertion baseline/repair comparison, all nine native suites and both LAN scenarios were rerun on the corrected source. The independent timeout probe also changed from exit 1 to exit 0.

The first two LAN attempts used `--fixed-fps 60`. That accelerates simulated frames, so their frame-count lobby deadline elapsed before the second process completed loading. Both attempts failed. The harness was corrected to real-time `--max-fps 60`; neither lobby code nor timeout assertions were weakened, and both scenarios then passed. The failed outputs and their commands remain in the evidence record. They are not counted as passes.

## What remains

- **Same-device Together Mode is not implemented.** `battle.gd` owns one local `player`; `match.gd` owns one camera, HUD, view and input adapter; `_pilot()` combines keyboard, touch and controller input for that one player. `range_pad.gd` accepts one device. Two-machine LAN is a separate mode.
- A complete Together Mode needs explicit local player slots and join/selection, per-device ownership and mappings, camera/viewport and HUD ownership, per-player aim/actions, pause/join/rejoin policy, roster/bot handling, result/record ownership and a defined relationship with LAN. Shared-view versus split-view behavior needs an approved design and real two-player acceptance. Adding a second input to the existing single player would not satisfy it.
- Physical controller disconnect/reconnect, two-machine Wi-Fi with latency/loss, real touchscreens, exports/installations and GPU performance remain unverified by this repair.
- There was no available authorised graphical capture surface in this execution environment. No new screenshot/video was produced, and no visual or art acceptance is claimed. Existing media remains tied to its original source.
- Hosted CI, mergeability, final publication and release acceptance are separate from these local results. No workflow was dispatched, merge performed or release made during this repair.

## Risk and rollback

The network change is bounded to freshness tracking and keeps the current single pending action model. It does not promise arbitrary action backlog delivery or a changed anti-cheat boundary. The controller change intentionally cancels pending one-shot input on loss of the active controller while leaving keyboard movement available. Revert the repair commit if regression appears; keep local records and owner assets intact. Do not delete saves or replace approved art as part of rollback.
