# AF-SIRE-JOB-REVIEW-003 — Signed approval of Git commit and exact job source

Project: AETHERFALL: REALMS COLLIDE
Work order: AF-SIRE-JOB-REVIEW-003, 29 November 2026
Executor: existing GitHub integration and native Termux test environment
Status: DRAFT SECURITY REVIEW — no actual independent owner/reviewer authorization has occurred.

## FIND

The earlier hardened worker required exact SHA-256 source hashes at enqueue and checked them before running pytest, but the stored hashes were not individually approved by a separate cryptographic reviewer signature. A staged commit approval could be incorrectly treated as covering arbitrary subsequent job contents.

## PLAN / BUILD

- Add deterministic, domain-separated Ed25519 message SIRE_JOB_APPROVAL_V1 with binary NUL separator. Its canonical payload binds one 40-hex Git commit, one job ID, and the SHA-256 values of both the module and test source.
- Enqueue still verifies the staging approval, but now separately requires an Ed25519 signature over the exact job review message, verified with the externally supplied/pinned trusted reviewer public key and ID.
- Commit both the job and its job_reviews row inside one SQLite IMMEDIATE transaction. Enable SQLite foreign keys.
- Immediately before creating a workspace, verify the job-review signature again and confirm its commit, reviewer, source hashes and persisted checkpoint all agree. Tampered signatures or identity mismatches fail closed. No changes to the real game, art, device control or dispatch transport.
- Existing queued jobs that lack a job_reviews row may be leased by the old queue reader but are rejected at the execution boundary; do not silently promote legacy jobs.

## RED → GREEN native tests

Before the change, the new tests failed: no job signature requirement and no job_review_message or job_reviews table. Tests covered unsigned submissions, signature reuse for another job, changed source hash, wrong commit, tampered stored signature, and valid signed local test execution.
After implementing the guard, 18/18 pytest tests passed using generated test-only reviewer keys, including all earlier process-kill and fencing scenarios, plus a test that checks the domain separator is a real binary NUL byte.
Native repository structure validation passed and 172 standard-library repository tests completed OK on the connected Termux runner. These are source/test assertions; they are not graphics or hardware proof.

## Security boundaries / remaining holds

- The cryptographic protocol is verified only using synthetic key pairs; no trusted human independently signed an actual production commit or job.
- This verifier still trusts the SQLite service's stored staging key and state after initial out-of-band pinning; production deployment needs authenticated provisioning, protected DB integrity and separate security audit.
- Job authorization is not general command authorization. dispatch_verified_command remains non-executing, and the worker does not run arbitrary untrusted tenant code in an OS sandbox.
- A successful local pytest result is not phone GUI reopening or HORIZON visual evidence. Real phone touch, FPS, screenshots, external approval and server protection remain unverified.
- Keep this PR draft; no merge, rollout, new agent, rotated credentials, or canon/art change.

## Acceptance

Exact-source CI must run all 18 adversarial tests and the pinned native Godot GLB import check; Git hygiene, static validator and repository tests must pass. Report the exact commit and remaining HOLD points.
