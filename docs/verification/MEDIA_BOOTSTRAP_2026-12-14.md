# Native media bootstrap repair — 14 December 2026

## Status and source

The candidate passes **227 Python tests, structure validation, the harness Bash check and all 11 workflow shell blocks**. The 227 include 206 existing tests and 21 new bootstrap tests. Actual hosted Ubuntu package installation and the complete 53-group graphical contract remain pending; this report does not turn the source checks into a graphical pass.

The exact baseline is [`bcd06e5ed20b5896e38407b9166c4060d32e8bb5`](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/commit/bcd06e5ed20b5896e38407b9166c4060d32e8bb5), tree `67491b7e5791e7725a544e6a4b48a8cf83126935`. The four executable/configuration files tested locally are recorded by Git blob and SHA256 in [`verification.json`](../../evidence/media_bootstrap_20261214/verification.json). A subsequent publication receipt supplies the actual candidate commit. This six-file change contains two existing caller-file edits, the new helper/test, this document and the verification record.

## What failed

In [run 49142404307, unified-startup job 151171578873](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49142404307/job/151171578873), the Ubuntu 26.04.1 hosted image 20261129.15.1 completed the Godot archive check, then failed before Godot or capture ran. At 17:49:46 UTC on 13December (01:49:46 Perth on 14December), unrestricted `sudo apt-get -qq update` received HTTP403 for the unrelated Microsoft package index. APT exited 100. Its accompanying signature-availability diagnostic followed that retrieval failure; it is not evidence of a malicious or cryptographically invalid downloaded signature.

The failure log is preserved byte-for-byte in the verification record (SHA256 `c4d5a392d7ceb39433cf3f88d727643f4ce6f5dd5b2f9c3869a28b31fcdae2d6`). The same unrestricted update/install pair existed in three media setup routes: the native preparation/all-mode shell harness, each graphical job, and the collector. Changing only the failed job would leave the same external dependency elsewhere.

## What changed

All three routes now call `python3 tools/ensure_native_media_tools.py`. Existing FFmpeg and ffprobe binaries must actually answer their version commands. Missing tools may be installed only on a disposable GitHub-hosted Ubuntu runner; local and self-hosted machines still fail with an explanatory error.

For that installation, the helper reads the runner's existing `/etc/apt/sources.list.d/ubuntu.sources`, confirms the current Ubuntu codename, official Ubuntu archive URIs and the existing `/usr/share/keyrings/ubuntu-archive-keyring.gpg` reference, and rejects unsupported or trust-weakening source fields. It copies the source bytes exactly into a temporary directory. **Both update and install** receive that source copy, an empty source-parts directory, private package indexes and disabled binary package caches. The unrelated vendor source directories and their cached indexes are therefore outside these two commands' package-source selection.

The original source and signing keyring are read-only and compared again after the commands. Existing URI schemes are preserved, including HTTP if that is already how the official signed Ubuntu archive is configured; no scheme downgrade, TLS/authentication/signature override or global APT source edit is added. Cryptographic archive verification remains APT's responsibility. `--error-on=any`, checked command results and post-install executable checks keep dependency failures visible. The temporary public source copy/private indexes remain until the disposable runner is discarded.

The runner label, Godot version, assets, gameplay, test assertions, capture budgets, strict log gates and collector remain unchanged. The contract still requires 53 groups, 89 PNGs, 29 raw clips totaling 2538 frames, and eight assembled final videos. The actual failed group produces no replacement or synthetic media through this change.

## What was verified

| Check | Observed result | Scope |
| --- | --- | --- |
| Full project Python suite | 227/227 pass | 206 existing plus 21 new tests; same four candidate code/configuration hashes |
| New focused suite | 21/21 pass |Source/keyring/command fixtures; two negative command cases run real child processes exiting 100 |
| Same wiring regression against exact baseline caller files |One expected failure (`0 != 2`) |Introduced regression detects the two missing workflow helper calls; not a package installation |
| Structure and shell |Structure, harness Bash and 11 workflow shell blocks pass |Actual project checks and `bash -n` |
| Actual installed local tools |FFmpeg and ffprobe version checks pass |Existing local binaries; no installation |
| Actual local missing-tool invocation |Exits 2 |Empty tool PATH and no hosted-runner identity; no install attempt |
| Actual APT 3.0.3 URI parser |Vendor URI appears with fixture vendor source-parts; disappears with empty source-parts |Debian 13 local `--print-uris update`; no downloads/install/signature test |
| Source preservation | 825 baseline leaf paths checked; bytes/modes/absence restored | 402 game leaf paths included; read-only donor HEAD/index/status unchanged |

The URI parser fixture used generated source data, an isolated empty package-status file and private metadata paths. It retained the local warning about an unreadable protected APT configuration file, whose contents were unavailable. This result demonstrates source URI selection only. It does not validate a real Ubuntu installation, repository availability, keyring cryptography or the complete host APT configuration.

The first focused test launch failed before any case because its command stub accidentally used unittest's reserved `run` method name. The stub was renamed; the initial failure and subsequent 21/227 passes remain separate raw records. Two earlier URI-fixture witness attempts also stopped before APT execution (absent system dpkg status, then unreadable protected config); both are retained. No failure was suppressed to create the final result.

## Reproduce the bounded source checks

From a checkout of the reviewed candidate, with the project's existing Python dependencies available:

```sh
python3 -B -m unittest discover -s tests -v
python3 -B tools/validate_structure.py
bash -n tools/unbound_reach_evidence.sh
python3 -B -m unittest discover -s tests -p test_native_media_bootstrap.py -v
```

The new unit tests create temporary fixtures and do not install packages. The helper itself verifies existing local tools and refuses a missing-tool installation outside the allowed hosted environment. Raw commands, stdout/stderr, failed attempts, exact code identities, source-preservation witnesses and the APT fixture source text are recorded in the verification JSON. The original full before/after metadata receipt is hash-bound there for the owner proof package.

## Remaining acceptance

The next reviewed publication must pass real hosted dependency setup before it can provide the complete native/graphical evidence contract. A source or signing-keyring layout the helper does not support intentionally stops setup. No full graphical, device, multiplayer, Together Mode or release approval is claimed here.

## Primary references

- [GitHub's hosted runner images and vendor repository inventory](https://github.com/actions/runner-images).
- [Official Ubuntu 26 runner image inventory](https://github.com/actions/runner-images/blob/main/images/ubuntu/Ubuntu2604-Readme.md); the failed job's exact image version is recorded in its raw log.
- [Canonical's Ubuntu package-management documentation](https://raw.githubusercontent.com/canonical/ubuntu-server-documentation/main/docs/how-to/software/package-management.md), covering modern Deb822 sources and the Ubuntu signing keyring.
- [APT command manual](https://manpages.debian.org/trixie/apt/apt-get.8.en.html), covering URI-only output, strict update errors and command results.
- [APT configuration manual](https://manpages.debian.org/trixie/apt/apt.conf.5.en.html), covering source, index and package-cache overrides.
