# Native source preparation: one import per workspace

PR #72 head c74787718bef592e69aa4da2da69e97a2644e7bc, run 49223123905, job 151429241366: the verified Godot 4.7.2 download, checkout import and five-frame boot succeeded. The second import of the extracted source ZIP aborted with exit 134 near Cinzel.ttf: null free_static pointer and corrupted size vs. prev_size.

Run 49204682432, job 151370291848, also passed the first import and boot, then aborted the isolated import with a thread-access error in propagate_notification. The c747877 repair seeded a minimal EditorSettings file and disabled threaded imports but did not solve the failure. This identifies the failed stage, not a proven engine-internal cause.

Remove the redundant checkout import/boot. Perform one clean import of the extracted immutable source with fresh data/config/cache directories and engine-generated editor settings. Retain the five-frame boot on that same project; the strict error check and successful boot marker are required by the preparation seal and every prepared-source read. Independent capture workspaces use the same fresh import policy. No crash is suppressed or retried.

Preserve all 31 native suite markers, exact engine pin, source identity and hash, native error checks, 53 capture groups, 89 PNGs, 29 raw group movies, eight final movies and original budgets. No production game file, art, model, font, scene, audio or save format changes.

Static regression tests reject missing, failed or re-sealed boot receipts and assert the one-import ordering. Godot 4.7.2 execution, all native suites, graphical captures, independent review and physical-device acceptance require fresh evidence on this candidate. Historical success does not certify it. Roll back by reverting this scoped repair commit on the draft branch; retain prior failure logs. No merge or promotion before required gates.

## Local source verification

All 35 capture-contract tests passed (0.762 seconds) on an exact-base lightweight 489 KiB test checkout with the four candidate source files overlaid. The initial sparse-checkout attempt lacked required test scripts and failed; restoring only committed test sources into a temporary directory resolved that environment failure. Shell syntax and whitespace checks passed. The candidate and base capture plans, matrix and all 31 suite markers compare equal. Full structural and native tests are pending on hosted CI, not claimed from the sparse local checkout.
