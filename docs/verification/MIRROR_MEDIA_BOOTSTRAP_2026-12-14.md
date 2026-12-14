# Signed Ubuntu mirror-list compatibility — 14 December 2026

## Status and exact source

This four-file correction passes **236 Python tests**, including **30 focused bootstrap tests** (21 existing and nine new mirror cases), structure validation, the harness Bash check and all 11 workflow shell blocks. Real hosted dependency installation and the complete graphical contract remain pending. No local game or graphical engine run is claimed for this setup-only change.

The exact baseline is [`48bdf3afc9174f19b3da68e46b5a37d26023400f`](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/commit/48bdf3afc9174f19b3da68e46b5a37d26023400f), tree `0dc720683fac907b684a1cd25168a28b2fe05395`. The two tested code files are bound by SHA256 and Git blob in [verification.json](../../evidence/mirror_media_bootstrap_20261214/verification.json). A later actual publication receipt supplies the candidate commit. This correction changes the existing helper and its tests, and adds this document plus the verification record; all previous documents/evidence remain intact.

## What failed and what is known

In [run 49147436236](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/actions/runs/49147436236), the 48bdf3 source passed 227 Python tests and an actual Godot 4.7.2 import/five-frame boot. Native source preparation then stopped with the helper's unsupported-URI error, exit 2. It completed **zero of the 28 native suites**, started **zero of the 53 graphical groups**, and produced no artifacts. The final gate failed because capture was skipped. The run ended at 18:34:14 UTC on 13 December (02:34:14 Perth on 14 December).

The failed log did not print its rejected URI. The exact released image's [configure-apt-sources.sh at ubuntu26/20261129.15](https://github.com/actions/runner-images/blob/ubuntu26/20261129.15/images/ubuntu/scripts/build/configure-apt-sources.sh) does, however, establish a format the old validator cannot accept: it rewrites Ubuntu Deb822 source URIs to `mirror+file:/etc/apt/apt-mirrors.txt`. That source has Git blob `7821a5f5091fc9680d58016664c66f12b1d84041`, SHA256 `7aa4704d133e7665adcf793c8feaaadb01951bc2466a081d35ce6e8130adc3c7`; its retrieved bytes were checked against the typed Git blob identity. This is released-image compatibility evidence, not a direct dump of the failed VM's source file.

The image script writes the existing Azure or AWS Ubuntu HTTP endpoint with priority 1, then the official archive HTTPS endpoint with priority 2 and security HTTPS endpoint with priority 3. The exact helper from 48bdf3 rejects that released representation in the reproduced source fixture. The first repair's direct-URI fixtures missed this real image format; its 227-test result did not establish successful hosted installation.

## What changed

The helper accepts **only the known local mirror-list source URI** in addition to the previously allowed direct Ubuntu HTTP(S) URIs. It reads that existing list, validates every network mirror using the same official Ubuntu host/path rules, and accepts only optional TAB-separated decimal priority metadata (one value, one to nine digits). Azure and AWS already fit the existing Ubuntu archive host rules; no new host trust is added. Blank lines and comments are retained. Arbitrary files, `file`/`copy` mirror targets, recursive wrapping transports, vendor/deceptive hosts, unknown or repeated metadata, and unsafe URI forms fail closed.

The Deb822 source bytes, mirror-list bytes and priority order remain unchanged. `Signed-By` still references the existing Ubuntu archive keyring. Both update and install keep the same exact source copy, empty source-parts directory, private indexes and disabled binary package caches. APT's signature verification is preserved; no global APT source edit, unsigned-package option, TLS override, ignored command failure or runner/Godot switch is introduced. The helper checks original source/mirror/keyring bytes before update, between update and install, and on exit; a mutation after update stops before installation.

Validated public source/mirror identities and hashes are now printed before the commands. Rejected URI diagnostics identify the parsed representation and its hash while redacting credentials, query/fragment text and arbitrary paths. This will make the next actual hosted source configuration visible without printing secrets.

The three already-correct call sites, native game files, artwork, rendering, test assertions, budgets and strict collector remain unchanged. Acceptance still requires **53 groups, 89 PNGs, 29 raw clips totaling 2,538 frames, and eight assembled final videos**. A new source check does not complete that contract.

## What was verified

| Check | Observed result | Scope |
| --- | --- | --- |
| Full Python suite | 236/236 pass | 227 prior tests plus nine mirror regressions |
| Focused bootstrap suite | 30/30 pass | Exact released Azure/AWS/no-cloud formats; unsafe routes/metadata; diagnostic redaction; mutation before/after install |
| Same source fixture against unchanged 48bdf3 helper | Actual helper main returns 2 before command execution | Generated source/keyring fixture; no real package installation |
| Candidate helper main on that fixture | Returns 0 and prints selected mirror identities before command stand-ins | Explicit stand-ins; no live mirror/signature claim |
| Actual local APT 3.0.3 | `--print-uris update` accepts mirror+file index URI construction | Debian 13 parser only; no dereference, download, install or cryptographic verification |
| Structure and shell | Structure, harness and 11 workflow shell blocks pass | Actual existing project checks |
| Actual installed local tools / missing-tool path | Version checks pass / exit 2 outside hosted policy | Existing FFmpeg/ffprobe; no installation |
| Preservation | All 829 baseline leaf witnesses restored, including 402 game paths | 32 temporary code/test/document overlays; zero asset copies; donor HEAD/index/status unchanged |

The APT parser's warning about unreadable protected host configuration is retained. Its contents were unavailable; metadata-only witnessing does not establish complete configuration inspection. The URI parser did not open the host's mirror list. No host `/etc` file was created or changed to imitate Ubuntu.

Raw source-contract failures, candidate results, commands, logs, exact source identities and the reproducible diagnostic probe are retained in the verification record. The older 48bdf3 failure, bcd setup HTTP403 failure and 623 Kumbralo failure remain distinct; none is relabelled as successful by this repair.

## Reproduce and finish

From the reviewed source with the existing project Python dependencies:

```sh
python3 -B -m unittest discover -s tests -p test_native_media_bootstrap.py -v
python3 -B -m unittest discover -s tests -v
python3 -B tools/validate_structure.py
bash -n tools/unbound_reach_evidence.sh
```

The tests use temporary fixtures. The helper itself only installs missing tools on the existing disposable GitHub-hosted Ubuntu execution path. The next reviewed publication must demonstrate actual signed dependency setup, final-source native preparation, all 53 graphical groups, complete media and the strict collector. Device, Together Mode, multiplayer, visual approval and release acceptance remain separate.

Primary references: [the exact released image script](https://github.com/actions/runner-images/blob/ubuntu26/20261129.15/images/ubuntu/scripts/build/configure-apt-sources.sh), [APT's mirror transport manual](https://manpages.debian.org/trixie/apt/apt-transport-mirror.1.en.html), and [APT's command manual](https://manpages.debian.org/trixie/apt/apt-get.8.en.html). The mirror manual documents URI-plus-TAB metadata and lower-number priority ordering; this helper deliberately supports only the reviewed Ubuntu subset.
