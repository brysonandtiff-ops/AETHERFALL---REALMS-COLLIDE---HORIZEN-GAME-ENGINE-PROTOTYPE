# Secondary capture phases — 13 December 2026

> Historical design and pre-publication verification for the 53-group source later published as 8d275f984abbc2d89d1269702ebfd2e615efff02. Its completed hosted run passed 49/53 graphical groups and failed the final gate. The [current lifecycle follow-up](CAPTURE_GROUPS_2026-12-13.md) records the three audio teardown failures, Kraitor frame-0 readiness, the Syphra-only 960-second/20-minute budget exception and the added 28th native suite. Statements below about unchanged hero budgets, 27 native suites, an unchanged shell and pending publication describe the original 8d275 design, not the later follow-up.

## What happened and what is repaired

[Hosted run 49118565452](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49118565452) tested head e9236e062c2fd7a3a05d4e370bb5e1b21a0714ce through merge cfa408298c949243100cddd41dfe3d290507e637. Head and merge share tree 05ef8bc1c0fb106f9a84c41f53f3ee29ea3790b9. Its 23 hero groups passed; all 8 combined secondary groups hit existing operation caps of 100–220 seconds, and the final gate failed. All imports succeeded. Roster's first gallery operation also completed before its later drill operation timed out. This was not a claim that the whole game had passed rendering.

The failed range capture retained 19 actual consecutive frames, 0–18. Their ZIP modification times run from 14:20:54Z to 14:23:44Z: 18 intervals in 170 seconds, about 9.44 seconds per 960×540 software-rendered frame. ZIP times have two-second precision. Projecting that initial rate gives 1700 seconds for 180 frames and 2266.7 seconds for 240 frames, before setup. Scenes differ; these are scheduling projections, not measured complete-clip timings or device performance.

The repair makes **53 semantic capture groups**. It separates independent reset-based tests and complete imported animation recordings. Continuous scripted movies retain their original full timelines, simulation/render state, frame waits, input sequence and final assertions. The secondary-phase repair adds no draw suppression, shader-time substitution, frame-window replay, time acceleration, resolution reduction or fabricated frame. The pre-existing hero warm-up render-loop behavior is unchanged. The original full local shell and all unfiltered test order/markers remain unchanged.

## Phase coverage

| Suite | Required filtered phases | Preserved scope |
|---|---|---|
| Kraitor | third_person; first_person; motion | Common gallery/model/rig checks; complete kit and first-person bodies; all 7 motion clips with the rendered RiftKnuckles frame 0/7 pixel assertion. |
| Nyxara | combat; motion | Complete combat/cover/fade/retry block; all 5 fully reset live casts and 150 recorded frames. |
| Syphra trial | model_sonar; perch; beacon_return; beacon_expiry; combat | Partner links/common startup in every phase; original mobility wrapper calls the three extracted blocks in order for full mode. Both 124-tick landing expiry and 189-tick unused-beacon expiry remain intact. |
| Command menu | gallery; practice; aimdash; escort; portals; compact | Gallery→Reach→Hub→title chain; Practice card; each direct route; gallery/Lab/Escape history and narrow-layout assertion. |
| Reach hero playtest | hub; roster_tank_damage; roster_support_archive; controls | All 32 catalog entries; cross-role deletion and final last-selection state; original control/retry/switch/hub-return sequence. |

Other pre-existing operations each get their own group: Syphra motion, range interactions, unified startup, ThornDell trial/motion, Lockjaw, Kumbralo, gallery, Dreadhull and roster practice. Combined with the unchanged 23 hero groups and 20 filtered phases, this gives 53 groups. Unknown selectors fail before scene work. A motion selector without its required output directory fails. Filtered runs use PHASE_PASS markers naming the exact phase; they cannot advertise the full-suite marker.

The Reach catalog is Tank 10 + Damage 12 + Support 7 + Archive 3 = 32. The two roster phases cover 22 models/77 native prototype casts and 10 models/44 casts. The second starts with a real BonewheelRider entry so its first Support entry must remove a live prior object. Final controls start with the real final Archive entry, Morrigan, before the original View→ThornDell sequence. Seed counts are separately reported and excluded from coverage totals. The original graphical path already omits the 121 prototype-action loop; those 121 actions remain required in full native preparation. They must not be reported as 121 graphical casts.

## Media and source identity gates

The exact required image multiset remains 89 unique PNG paths. The 23 hero target dictionaries are unchanged from e9236e0. The 29 raw group video identities, resolution, sampling rate and frame-order rules remain intact, producing 8 final videos:

| Final video | Required decoded frames |
|---|---:|
| Reach_Damage_Abilities.mp4 |742|
| Reach_Tanks_Abilities.mp4 |728|
| Nyxara_V4_Reach.mp4 |150|
| Kraitor_V5_Motion.mp4 |178|
| Syphra_V4_Motion.mp4 |152|
| range-interactions.mp4 |180|
| unified-startup-drills.mp4 |240|
| ThornDell_Motion.mp4 |168|

The two formerly dynamic frame counts are now pinned to actual Godot 4.7.2 imported animation lengths, while still requiring the existing native count markers to agree. Kraitor's imported Rescue duration rounds to 30 samples, giving 178 total; raw glTF arithmetic alone suggested 177 and is not the runtime authority. Syphra's imported clips give 152. No frame was removed. Seven additional numbered unified PNGs remain in that lane's raw manifest, as before; they do not replace the 89 collector-selected required images.

The collector requires every phase, including route phases without an individual required PNG. Missing/duplicate phases, wrong-source receipts, altered files, errors, wrong/full-only completion markers, changed native frame counts, short or corrupted media all fail closed. Prepared source is uploaded once. Each phase downloads that same archive; no per-phase source ZIP upload is added. A later candidate cannot reuse an old e923 receipt as if it belonged to the new source.

## Bounded scheduling

All jobs use standard public ubuntu-latest runners, max 12 capture concurrency and one-day artifacts. The emitted matrix lists larger existing job budgets first so long recordings can start promptly. This emission-only stable sort does not change the canonical capture plan, collector order, required outputs or timeout values; GitHub still controls actual queueing. The operation cap for a projected secondary phase is rounded up to a minute from units×(170/18)+120 seconds. A further 4-minute job margin normally covers download/import/encoding/upload; the minimum job limit is 14 minutes and the maximum 50. The two intact continuous recordings receive explicit operation/job caps of 40/45 and 46/50 minutes. These margins are bounded scheduling choices; completion still requires actual assertions and decoded media.

Units combine actual required movie frames with conservative source wait/transition estimates. Physics waits use the operation's existing fixed-FPS ratio; extra setup, screenshot and resize waits are included. They are not claimed as measured total rendered frames. Graphical-only branching is respected: the Reach/roster practice paths already omit their native-only exhaustive cast loops. Earlier hero jobs are exempt from this projection because all 23 already passed their unchanged 620-second operations/14-minute jobs.

| Capture group | Scheduling units | Projected render seconds | Operation cap | Job cap |
|---|---:|---:|---:|---:|
| nyxara-combat | 187 | 1766.111 | 32 min | 36 min |
| nyxara-motion | 206 | 1945.556 | 35 min | 39 min |
| kraitor-third-person | 137 | 1293.889 | 24 min | 28 min |
| kraitor-first-person | 147 | 1388.333 | 26 min | 30 min |
| kraitor-motion | 191 | 1803.889 | 33 min | 37 min |
| syphra-model-sonar | 52 | 491.111 | 11 min | 15 min |
| syphra-perch | 194 | 1832.222 | 33 min | 37 min |
| syphra-beacon-return | 68 | 642.222 | 13 min | 17 min |
| syphra-beacon-expiry | 223 | 2106.111 | 38 min | 42 min |
| syphra-combat | 143 | 1350.556 | 25 min | 29 min |
| syphra-motion | 155 | 1463.889 | 27 min | 31 min |
| command-gallery | 26 | 245.556 | 7 min | 14 min |
| command-practice | 13 | 122.778 | 5 min | 14 min |
| command-aimdash | 12 | 113.333 | 4 min | 14 min |
| command-escort | 12 | 113.333 | 4 min | 14 min |
| command-portals | 12 | 113.333 | 4 min | 14 min |
| command-compact | 21 | 198.333 | 6 min | 14 min |
| reach-hub | 26 | 245.556 | 7 min | 14 min |
| reach-roster-tank-damage | 221 | 2087.222 | 37 min | 41 min |
| reach-roster-support-archive | 122 | 1152.222 | 22 min | 26 min |
| reach-controls | 212 | 2002.222 | 36 min | 40 min |
| range-interactions | 180 | 1700.0 | 40 min | 45 min |
| unified-startup | 240 | 2266.667 | 46 min | 50 min |
| thorndell-trial | 139 | 1312.778 | 24 min | 28 min |
| thorndell-motion | 170 | 1605.556 | 29 min | 33 min |
| lockjaw-trial | 148 | 1397.778 | 26 min | 30 min |
| kumbralo-trial | 151 | 1426.111 | 26 min | 30 min |
| hero-roster | 20 | 188.889 | 6 min | 14 min |
| dreadhull-drill | 96 | 906.667 | 18 min | 22 min |
| roster-practice | 269 | 2540.556 | 45 min | 49 min |

This budget revision addresses an observed renderer scheduling limit. It does not establish production FPS, human input latency, physical-controller operation or device acceptance. GitHub may queue jobs under account limits; the largest individual budget is not a forecast of the whole run's wall time.

## What was verified locally

Actual Godot 4.7.2 completed 30 expected selector outcomes: 5 original full suites and 18 filtered non-graphical phases succeeded; 5 unknown selectors and 2 missing motion directories returned the expected nonzero rejection. The original 165 static assertion call sites/conditions across the five changed scripts were retained, with additional rejection/coverage checks. Portrait, pointer capture, pixel-difference assertions, screenshots and motion loops remain present but are not certified by those headless runs.

All 202 Python tests passed, comprising 173 prior tests and 29 orchestration adversarial tests. Structure validation passed. The workflow parsed; all 11 shell blocks passed Bash syntax checks; triggers, final dependencies, standard runner selection, max 12 and one-day retention were checked. The original full shell is byte-for-byte unchanged.

A disposable synthetic media integration exercised real FFmpeg/ffprobe and assembled all 53 fixture groups into 89 PNGs and 8 videos, then rejected a resealed short video, corrupt PNG and corrupt H264 whose 56-frame metadata looked complete. Those fixtures were deleted and are **not Godot, gameplay, device or visual evidence**.

The verification JSON records exact file hashes, actual native commands/logs, test receipts, source-count evidence and scope. This document identifies an uncommitted candidate by its baseline and file hashes; it does not invent a later commit or hosted result. Independent final review and normal publication remain parent-owned steps.

## What remains

The 53-group candidate needs a source-bound hosted run and inspection of genuine output. The older e923 partial hero movies are useful historical evidence only. The capture-label overlap remains a disclosed readability limitation. No physical controller/phone, two-device Wi-Fi, Together Mode, export, visual-canon or release approval is claimed.
