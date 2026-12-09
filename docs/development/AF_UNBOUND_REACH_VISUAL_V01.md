# AF-RANGE-VIS-003 — Unbound Reach runtime art pass (PROPOSAL)

**Project:** AETHERFALL: REALMS COLLIDE
**Work order:** AF-RANGE-VIS-003
**Executor:** Existing GitHub engineering workflow and an authorised Termux Godot 4.7 device (for headless smoke checks); Linux 4.7.2 CI remains the pin for visual captures.
**Current state:** PROPOSAL_PENDING_OWNER_REVIEW. The previously generated bridge artwork is a visual direction, **not** a gameplay screenshot, approved production map, or transferable image texture.
**Goal:** Improve the actual running Unbound Reach environment while leaving its game mechanics and locked characters untouched.

## Approach

Use procedural Godot materials and light instancing for a first, resource-bounded production-art bridge step. This is a safer small increment than adding a 7-million-triangle Meshy sculpture or an unapproved image as a skybox. Future approved artwork can replace this pass; gameplay terrain and collisions are deliberately separate.

## Art identity, with existing environment still as the baseline

- **BridgeGoldwork:** weathered graphite stone, slim antique-gold rail caps, cyan guide lines and compass joints. Do not cover the player path, HUD, or the courier.
- **MysticGate:** free-standing stone/brass astral arch with a cyan crest, beyond the rescue end of the bridge.
- **HolographicBeacons:** four waist-high stations off the playable bridge, with cyan crystal cores; visual guides only.
- **CliffIllumination:** distant violet crystals and simple stylised water/energy falls to give the crossing depth.
- Existing low-poly valley geometry, wayfinding, escort, three practice rigs and target gallery remain the runtime source of truth.
- The **large 4:3 Vellaris-format AETHERFALL concept/development sheet** remains the **presentation standard for future final map approval**; this engineering prototype does not claim its visual review is finished.
- Locked Vellaris, ThornDell, Dreadhull and all original Meshy files remain unchanged.

## Technical acceptance

1. New effect is spawned only inside the optional practice scene, not the game's default bootstrap.
2. All art layers contain **zero** collision objects; player path and AI corridor continue to pass existing tests.
3. Actual native Godot must construct the four named modules and report quality counts. Low quality selects automatically on touchscreen; `AF_VISUAL_QUALITY=low|high` allows explicit deterministic tests.
4. For low tier: <=95 art draw nodes, no more than one new point light. For high: <=155 draw nodes, <=3 point lights. Repetitive trim is batched through MultiMesh to reduce draw calls.
5. Same bridge escort must lose unattended and win when guarded; moving target gallery, checkpoint and mobile controls still work.
6. CI should capture authentic native runtime screenshots/video and an actual browser launch for verification; **software-rendered cloud media is not evidence of phone GPU performance**.

## Test/proof

- `AF_VISUAL_QUALITY=low godot --headless --fixed-fps 60 --path game --script tests/range/visual_upgrade.gd`
- `AF_VISUAL_QUALITY=high godot --headless --fixed-fps 60 --path game --script tests/range/visual_upgrade.gd`
- `godot --headless --fixed-fps 60 --path game --script tests/range/bridge_drill.gd`
- `AF_FORCE_TOUCH_UI=1 godot --headless --fixed-fps 60 --path game --script tests/range/mobile_controls.gd`
- Source validation, Git hygiene, web integration and native frame capture on the exact branch SHA.

## Remaining hold points

Owner selection of the new final visual style, approved map 4:3 artboard, texture/PBR assets, full AAA environment quality, actual Android graphical capture and device FPS, all original hero models and the separate full match map. No automatic merge, deployment, canon promotion, new paid plugin or engine substitution.
