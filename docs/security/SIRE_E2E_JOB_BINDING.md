# AF-SIRE-JOB-BINDING-002 — Queue-bound source identity (review-only)

**Project:** AETHERFALL: REALMS COLLIDE; S.I.R.E. review branch `audit/sire-hardened-e2e-20261129`.  
**Authorized executor:** existing GitHub and the connected Android Termux test runner, no new agents, keys or transports.  
**Status:** DRAFT / SECURITY REVIEW REQUIRED. This is an application-level source-binding check, **NOT** a secure OS sandbox or independent reviewer approval.

## What happened

The previously integrated `enqueue_job` accepted a `spec` dictionary, checked its length, and **discarded** it. Later `execute_fenced_test_job` took arbitrary worker-supplied Python source and tests without checking them against the originally queued specification. A real adversarial test first proved a swapped module reached local pytest and failed *inside* the untrusted execution, rather than being refused before execution. A second RED test proved that an ordinary checkpoint update could erase the queued specification.

## What changed

1. `enqueue_job` now requires a precisely-shaped `module_sha256` and `test_sha256` pair, both 64 lowercase hexadecimal bytes, and stores the canonical binding in the SQLite job record transaction. Empty or malformed specs are rejected.
2. `execute_fenced_test_job` retrieves the trusted job record and verifies the lease owner, fencing token and expiry. It compares SHA-256 of both submitted source strings against the queued hashes before creating a workspace or invoking any test process. Failed matches leave job state leased and create **no** workspace.
3. `fenced_update` retains the immutable source binding through PATCHED, TESTED, PROVEN or QUARANTINED checkpoint updates, and rejects attempts to replace it.
4. Original synthetic trust-key, phone pairing, remote non-dispatch, worker SIGKILL recovery, native GLB fixture and evidence checks remain in the test suite. The original local trusted test fixture now supplies its actual hashes, not an empty spec.

## Actual tests

- Before patch: 2/3 new source-binding tests failed, including a changed module reaching pytest; the checkpoint overwrite test separately failed.
- After patch: 12/12 pytest tests passed on the connected Android Termux Python runtime (8 existing + 4 additional), including a real OS process kill, lease reacquisition, swapped source refusal, correct source execution and checkpoint overwrite rejection.
- Existing structural validator passed; repository standard-library unittest suite returned exit code 0, although historical art screenshots remain unavailable and the runtime release gate remains BLOCKED.
- CI `.github/workflows/sire-e2e-verification.yml` now runs the entire `verification/sire/` test directory, requiring 12 passing tests, and still imports the generated glTF with pinned official Godot 4.7.2.
- Source identity: use exact PR commit and CI run on this branch; local Godot 4.7 Termux and official Linux 4.7.2 proof are separate claims.

## Limits and remaining requirements

The SQLite record binds to *queued source bytes*, **not** an independently signed approval of the job contents. Authorization of who may enqueue jobs, external reviewer key provisioning, integrity of the DB itself, a separate OS/container sandbox for arbitrary code, real device command transport, phone GUI reopen and approved production deployment remain **unverified and blocked**. In-process HMAC receipts are not equivalent to independent external attestation. Do not claim remote execution or game visual proof from these tests.

**No art, gameplay, source canon, production key, live device action, main branch merge or deployment was changed.**
