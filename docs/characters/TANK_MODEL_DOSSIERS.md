# Official ten tank — character and model dossiers

**AF-TANK-CANON-003**. Model screenshot counts are Meshy-reported unless the row specifically says GLB inspection. No production-ready mesh, rig, gameplay or device result is inferred.

| Slot | Hero | Reported triangles | Reported vertices | Evidence status |
|---:|---|---:|---:|---|
| 1 | [K.R.A.I.T.O.R](tanks/CHR_KRAIT.md) | Not reported | Not established | EXTERNAL MODEL VIEWER SCREENSHOTS |
| 2 | [ThornDell](tanks/CHR_ThornDell.md) | Not reported | Not established | LOCAL GLB INSPECTED PREVIOUSLY |
| 3 | [Nyxara](tanks/CHR_Nyxara.md) | 6,852,636 | 4,052,139 | EXTERNAL MODEL VIEWER VIDEO AND SCREENSHOTS |
| 4 | [Dreadhull](tanks/CHR_Dreadhull.md) | 7,648,332 | 4,578,205 | EXTERNAL MODEL VIEWER SCREENSHOTS |
| 5 | [Murkfin](tanks/CHR_Murkfin.md) | 1,187,248 | 688,052 | EXTERNAL MODEL VIEWER SCREENSHOTS |
| 6 | [Tidebreaker](tanks/CHR_Tidebreaker.md) | 7,710,126 | 4,628,696 | EXTERNAL MODEL VIEWER SCREENSHOTS |
| 7 | [MAWBROOD](tanks/CHR_Mawbriar.md) | 7,695,408 | 4,636,929 | EXTERNAL MODEL VIEWER SCREENSHOTS |
| 8 | [Kumbralo](tanks/CHR_Kumbralo.md) | 7,783,008 | Not established | EXTERNAL MODEL VIEWER SCREENSHOTS |
| 9 | [Jesterlock](tanks/CHR_Jesterlock.md) | 4,415,920 | 2,615,647 | EXTERNAL MODEL VIEWER SCREENSHOTS |
| 10 | [Zul’Kari](tanks/CHR_ZulKari.md) | 2,260,712 | 1,347,802 | EXTERNAL MODEL VIEWER VIDEO AND SCREENSHOTS |

For ThornDell, the archived GLB candidate contains 26,156 indexed triangles, summed POSITION accessor count 13,710, 316 primitives, 17 materials, no images, skins or animations. This is not a native render. For all other tanks, raw geometry is still unverified. Prior concept art/visual approvals stay intact.

## Production sequence

- Inspect original references; preserve all originals and ID aliases.
- Formal intake and plan for unregistered heroes.
- Archive actual source GLB/Blend without modifying originals; retopology, UV/PBR, LODs, rig, animation, engine import, gameplay/counterplay and device tests.
- All infograms follow approved character layout plus attack/counterplay storyboards and Meshy/Forge handoff. Genuine runtime evidence required separately.

## Archived evidence

- [AF_Tank_Canon_Refs_01.zip](../../evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_01.zip) — SHA-256 `3f190244fa6915766d220ea6bc5b414e1b691c12ead5a6e899eada5f39ff38db`
- [AF_Tank_Canon_Refs_02.zip](../../evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_02.zip) — SHA-256 `ab6a8061df69ce8a093c2ddae518e28582754cd7e7ca91161949469a0564b6ae`
- [AF_Tank_Canon_Refs_03.zip](../../evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_03.zip) — SHA-256 `eee690e9e77fdd3d01f0d8fe6bf90689a971ba3f2a56273c327bb217af80f1f3`
- [AF_Tank_Canon_Refs_04.zip](../../evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_04.zip) — SHA-256 `1cd5162b7c32fa2ff5fc6035cf9b849080f075f64edec55414d5770732a04e2b`
- [AF_Tank_Canon_Refs_05.zip](../../evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_05.zip) — SHA-256 `802208584063a986346aa2c133df5b84c7316215fc179c04146621cd681b2988`
- [AF_Tank_Canon_Refs_06.zip](../../evidence/roster/2026-11-29/reference_archives/AF_Tank_Canon_Refs_06.zip) — SHA-256 `51f654ef9115b9580c99ad688dc62a7758b7c6211129c621bf193671e71be206`
- [AF_ThornDell_GLB_candidate.zip](../../evidence/roster/2026-11-29/reference_archives/AF_ThornDell_GLB_candidate.zip) — SHA-256 `6f82222ca783a3a2814a49a72e992e2724242d1b5e2fe3e6b66983afa1e16f28`

Full [evidence manifest](../../evidence/roster/2026-11-29/EVIDENCE_MANIFEST.json) and [machine dossiers](TANK_MODEL_DOSSIERS.json). Viewer videos for Nyxara and Zul’Kari are indexed but not archived in Git. Missing source masters, actual rig, full kit approvals and native tests remain separate gates.


## Initial phone Meshy export discovery (29 November 2026)

Read-only scan of `/sdcard/Meshy art`: 111 files, 28 export groups, 27,020,772,837 bytes; 28 GLB, 28 Blend, 27 FBX, 27 OBJ and one 3MF. Nine high-poly candidates identified; seven exact triangle-count matches to screenshot receipts, not final visual matches. These are header/accessor-level observations, not native geometry or gameplay certification. All nine matching/candidate GLBs have zero skins and zero animations. No high-poly files transferred or changed.

| Tank | Export ID | Observed triangles | Match |
|---|---|---:|---|
| K.R.A.I.T.O.R | 49c0e1 | 3,311,954 | NAMED_ARMOUR_CANDIDATE |
| ThornDell | 19a785 | 4,282,582 | PRIOR_SAMPLED_VISUAL_AUDIT_MATCH |
| Nyxara | 8d983b | 6,852,636 | EXACT_REPORTED_TRIANGLE_COUNT_MATCH |
| Dreadhull | 1515ec | 7,648,332 | EXACT_COUNT_AND_NAMED_SOURCE_MATCH |
| Murkfin | b746f4 | 1,187,248 | EXACT_REPORTED_TRIANGLE_COUNT_MATCH |
| Tidebreaker | a56667 | 7,710,126 | EXACT_REPORTED_TRIANGLE_COUNT_MATCH |
| MAWBROOD | 16f9df | 7,695,408 | EXACT_REPORTED_TRIANGLE_COUNT_MATCH |
| Kumbralo | Not located | Unknown | EXACT_HIGH_POLY_EXPORT_NOT_LOCATED |
| Jesterlock | 42ac70 | 4,415,920 | EXACT_REPORTED_TRIANGLE_COUNT_MATCH |
| Zul’Kari | 9c32e6 | 2,260,712 | EXACT_REPORTED_TRIANGLE_COUNT_MATCH |

[Complete phone audit](../../evidence/roster/2026-11-29/MESHY_PHONE_EXPORT_AUDIT.json). New ThornDell original viewer and format-menu screenshots are archived in his character evidence directory. Existing 26,156-triangle candidate remains separate from the 4,282,582-triangle phone candidate. Earlier evidence status remains historical. At this initial scan, do not infer winged K.R.A.I.T.O.R source, Kumbralo file identity, rig or gameplay readiness.


## Latest recheck — Kumbralo STL located

112 files across 29 export groups, 27,409,923,321 bytes. All ten tanks now have identifiable high-poly geometry candidates: nine GLB and one STL. Eight match Meshy screenshot triangle counts exactly. Kumbralo's `export_Meshy_AI_2026-11-28_c18e7d.stl` is 389,150,484 bytes with 7,783,008 triangles and valid binary STL header/length (84 + 50 × 7,783,008). Only STL found for this export ID; no textured GLB/Blend counterpart identified. Full visual comparison, high-poly archival, rigging and gameplay remain pending. The winged K.R.A.I.T.O.R source export remains unidentified. No phone file changes. See [updated audit](../../evidence/roster/2026-11-29/MESHY_PHONE_EXPORT_AUDIT.json).


## Later recheck — Kumbralo Blender source candidate located

113 files, 29 Blender files, 28 GLBs, 28,126,177,107 bytes total. Newly found `export_Meshy_AI_2026-11-28_c18e7d.blend` (716,253,786 bytes) has genuine uncompressed BLENDER magic and the same Meshy export ID as Kumbralo's exact-count STL. The candidate is not yet opened in Blender, hashed in full, checked for textures or rigging, visually matched, transferred or game-ready. No phone files modified. The textured GLB and winged K.R.A.I.T.O.R export were not identified. Existing S.I.R.E. route fix is tested in PR #901, but native model execution remains blocked.


## Kumbralo structural preflight and Dream Forge archive

Read-only scan of the 716,253,786-byte BLENDER-v404 file reached ENDB exactly at the end of the file after 1,113 bounded block headers. SDNA records: one Mesh, one Material, three Image, three ImagePackedFile and three PackedFile records, no bArmature/bAction/Bone records. This verifies metadata structure only, not actual image bytes, texture bindings, mesh fidelity, skeleton, animation or game readiness. Original phone files unchanged. [Inspection receipt](../../evidence/roster/2026-11-29/KUMBRALO_BLEND_STRUCTURE_RECEIPT.json). [Original Dream Forge planning snapshot](../../evidence/roster/2026-11-29/dream-forge/README.md) archived verbatim; its earlier phone-offline status is historical. Native model production remains blocked on an authorised worker.
