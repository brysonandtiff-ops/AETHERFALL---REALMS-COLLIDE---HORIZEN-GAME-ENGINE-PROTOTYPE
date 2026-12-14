# AETHERFALL v0.6.0 integration and input repair

## Work order

- **Project:** AETHERFALL: REALMS COLLIDE.
- **Goal:** Preserve the existing v0.6.0 game while repairing reproducible LAN ordering and Reach controller ownership defects; reconcile current engine instructions and mainline evidence history.
- **Authorised executor:** This owner's existing ChatGPT Linux execution environment and native Godot 4.7.2. No new S.I.R.E. runner, service or device connection is claimed.
- **Gameplay source:** `045b544fa435be370dea2582ddf661f9549c1ba2`, `codex/aetherfall-unbound-evidence`.
- **Mainline evidence baseline:** `01495af93cf89b55c9c06c375501b6cbcb08893e`.
- **Status:** Local repair candidate; remote publication, current graphical capture, independent acceptance and physical-device checks remain separate gates.

## Requirements and changes

1. A movement packet must not erase an earlier reliable cast or jump. Separate movement and discrete-action receive watermarks, retain action-time aim, and drain a bounded action queue once.
2. Preserve malformed-packet and prior-round rejection. Clear queued input at connection teardown, round restart and observed death boundaries. Do not change the existing LAN wire format, protocol version or port.
3. A controller that does not own the Reach player must not trigger Dash, Hub or Title. Disconnect must clear held shielding, dash, touch and revive state without replacing saved bindings.
4. Current launch instructions must name the approved Godot 4.7.2, matching existing CI. Historical recordings retain their recorded engine/version identity.
5. Preserve all existing game artwork, models, maps, saves and approval states. Separate active controller/Together Mode work in another checkout is not overwritten or silently claimed here.

## Reproduction

Run the repository structure validator and standard-library suite, then import the project with the approved engine. Use isolated test user-data directories.

```sh
python3 tools/validate_structure.py
python3 -m unittest discover -s tests -v
godot --headless --path game --editor --import --quit
godot --headless --audio-driver Dummy --path game --script res://tests/starfall_intent_order_test.gd
godot --headless --audio-driver Dummy --path game --script res://tests/reach_controller_ownership_test.gd
python3 tools/verify_private_lan.py --godot godot --output-dir /tmp/aetherfall-lan-new-run
```

The LAN runner requires an unused output directory. It runs the existing real ENet test as separate host/guest processes, for allied play in Starfall Crossing and opponents in Vesper Crown. It verifies exit codes, pass markers and engine errors, and keeps each process's saves and logs separate. It deliberately avoids `--fixed-fps`, because accelerated simulation can exhaust the lobby's tick budget before a real network handshake completes.

## Fresh focused results

- Native import: Godot `4.7.2.stable.official.ed1daf0bf`, exit 0, no recorded engine/script errors.
- Original LAN receiver: 11 failing assertions in the final 19-check regression. Repaired receiver: 19/19 passed.
- Original Reach scene: seven failures in 28 reached assertions. Repaired scene: 29/29 passed; the extra positive title-route assertion becomes reachable after foreign input stops changing scenes.
- Existing Xbox range regression passed with synthetic input.
- The unchanged v0.6.0 source suite passed 173 Python tests before integration. Final integrated results are recorded with the delivery receipt.

CI now runs both new native regressions and the two-process LAN harness before the existing graphical-evidence stage. This is a workflow change, not a claim that a remote run has completed.

## Limits and acceptance

The packet test exercises real receiver/drive code with a minimal match fixture. The separate ENet suite exercises genuine loopback UDP and actual game scenes. Neither establishes physical Wi-Fi, Bluetooth controllers, a phone, real players or release readiness.

The protocol still has no per-life nonce: the death barrier rejects commands behind the sequence already observed by the host. It is not a comprehensive replay-security guarantee for all unseen packets. The LAN remains the existing trusted-network experimental feature.

A native graphical capture was attempted. Xorg exited 1 because it could not establish local/unix listening sockets; no usable display or new media was produced. No substitute/generated imagery is used as evidence.

Completion requires source integrity, fresh final checks, reviewable commit identity and preserved raw results. Graphical, same-device Together Mode and physical-controller/device acceptance must remain explicitly open until their own evidence exists. Publishing changes and merging to protected main are separate actions.
