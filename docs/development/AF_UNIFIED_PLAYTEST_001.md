# AF-UNIFIED-PLAYTEST-001 — review-only source integration

Project: AETHERFALL — REALMS COLLIDE.
Goal: retain the Hero Hub / practice drills and connect them to the existing local Starfall objective challenge; return and rematch.
Authorized executor: owner-directed repository-connected S.I.R.E. workflow in this chat. No additional agent or runtime connection asserted.
Base: Starfall combat #64 `c09e5b8766075aced5e70c62315bef840edf0438`. Hub source: #58 `f1135adec5dbc56f091e5dd0b64b9e7681ec3ee4`.
Status: source candidate; new native integration tests NOT RUN. No main merge, deployment, new spending, device installation, or release.
Owner canon: exact v0.3 original PNG, Markdown and JSON read from combat head and independently SHA-256 checked against CANON_LOCK.json; all three match. Original artwork, map geometry, existing combat rules, assets and original branch history untouched. This is navigation integration, not a new visual design or approved hero kit.

## Functional scope
- Existing title and Hero Hub remain the normal entry point, with a new local training match button using the existing UI styling. F8 or the Hub button enters the actual Starfall objective match only from the Hub, not during practice, settings or Auto Tour. Compact layouts have a title menu fallback.
- Existing Starfall countdown / local bot / objectives / health and respawn are reused. Return to Hub button or K exits; restart reloads the existing match.
- No claim of real device touch, physical Xbox input in Starfall, hero selection carry-over, multiplayer, Together Mode, final art, frame rate or release. This is a local training proxy.
- Preserve the Starfall foundation workflow and existing Hub-specific/Android workflows. Incorporate the Hub validator/test changes without replacing Starfall map checks. New native flow check is in the existing foundation workflow.

## Acceptance on exact candidate commit
1. `python3 tools/verify_map_canon.py`
2. `python3 tools/validate_structure.py`
3. `python3 -m unittest discover -s tests -v`
4. Using verified Godot 4.7.2: `godot --headless --path game --editor --import --quit`
5. `godot --headless --path game --fixed-fps 60 --script res://tests/unified_starfall_flow_test.gd`
6. Run all existing Hub and Starfall native regression suites; review graphical runtime at multiple sizes. Capture source-linked menu → Hub → match → return plus rematch; archive approved evidence in the project vault. The test uses synthetic signals and injected score only to check lifecycle; not human gameplay evidence.
7. Independent review, physical input/device and zero-cost storage authorization before release consideration. No automatic merge.

Rollback: leave the integration branch unmerged; original #58 and #64 refs remain intact. Release HOLD.
