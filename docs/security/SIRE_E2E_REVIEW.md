# S.I.R.E. Hardened E2E Verification — Proposal

Project: AETHERFALL: REALMS COLLIDE. Work order: AF-SIRE-E2E-20261129.
Executor: existing GitHub test runner, native Godot/authorized connected Android Termux test runner only.
Status: DRAFT / SECURITY REVIEW REQUIRED; never an independent approval or live deployment.

## What the submitted reference actually does

The owner's script proposes: Ed25519 independent staging, phone proof-of-possession and signed replay-safe commands; generated glTF 2.0 test model, real Godot render, PNG/MP4 and local reopen; and SQLite fenced cloud job leases with a SIGKILL recovery demonstration. It is a specification and self-test, not evidence of a connected HORIZON engine or actual mobile operation.

## Findings requiring corrections

1. Self-generated reviewer keys within the same self-test prove crypto separation only, not independent trusted approval. Review public key must be provisioned from a trusted external authority and pinned out-of-band. A registered key must not be silently replaced by arbitrary callers.
2. The `execute_verified_remote_command` from the reference burns a nonce and makes a signed receipt; it does NOT dispatch the command. Production code may not claim it executed. This version intentionally returns VERIFIED_NOT_EXECUTED and the transport integration remains blocked.
3. Phone reopen checks a signed JSON state locally; it does not operate an Android device or run a game. This module labels the result LOCAL_STATE_ATTESTATION_ONLY.
4. A PNG with varied bytes does not prove the right model/game rendered. This version checks decoded pixels, CRC and (when ffprobe exists) video stream, but continues to require separate source-linked native capture and real device acceptance.
5. Staging only binds a 40-hex SHA; identity must be verified against the real Git repository and approved trusted key before any deploy. This module does not mark main or staging approved.
6. Pytest execution of arbitrary source is not isolated merely because the environment variables are stripped. This runner tests only trusted canned sources in a per-fencing-token directory and labels it NOT_OS_SANDBOX. Production cloud isolation/container boundaries are not implemented.
7. The original code's `if ffmpeg_bin:` block has inconsistent indentation at the `if mp4_path.stat()` line and must be fixed before the full pasted script could run. Its movie and device operations remain unverified until a genuine renderer and physical device are accessed.
8. A worker with an expired lease cannot write a valid checkpoint with stale fencing tokens; never share unguarded output paths across workers. The included local test uses token-scoped attempt directories.

## Delivered tested slice

- trusted independent Ed25519 review signatures (with externally pinned public key and reviewer ID);
- one-use phone pairing proof of possession, atomic replay protection and rekey/revocation blocks;
- canonical SHA-256/HMAC receipt validation and explicit remote-dispatch HOLD;
- atomic SQLite lease fencing with real SIGKILL/recovery test;
- per-token local pytest execution with HMAC receipt and honest non-sandbox scope;
- actual glTF binary tetrahedron (TEST FIXTURE, not in-game artwork), native Godot headless GLTF import validation, decoded PNG and FFprobe checks from previously genuine runtime evidence;
- a temporary local reopen bundle that explicitly says no phone was reopened.

## Verification and holds

Local pytest checks with synthetic, generated keys are not independent owner review. Godot headless GLB parser is not video evidence. Existing AETHERFALL runtime PNG/MP4 may be verified for integrity as source-linked prior evidence but does not prove this new runner itself generated that video. A release-grade chain needs a real independent reviewer, trusted device key provisioning, actual remote execution transport, OS sandbox, real connected rendered game and hardware FPS/video.

No canon changes, original Meshy models, actual hero builds, production keys, external service integrations, staging publish or merges authorized here.
