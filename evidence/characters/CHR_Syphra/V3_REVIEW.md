# Syphra V3 model proposal

**Status** PROPOSAL_PENDING_OWNER_REVIEW

The Syphra concept board in chat is the visual reference. The original board file remains unarchived. V3 is a revision of the editable V2 model with a more visible back silhouette and a larger difference between folded and open wings. The Damage role, six actions and relationship to K.R.A.I.T.O.R. remain part of the playtest. [V2 record](V2_REVIEW.md)

## Model and comparison

| Area | What to review |
| --- | --- |
| Face | Tapered throat and curved collar, shaped lips and fangs, and asymmetric layered violet locks |
| Back and armor | Scarab wing harness, articulated spine plates, stitched hip silk and engraved gauntlets |
| Wings | More camber, deeper scallops and a continuous 512 × 512 pigment texture embedded in the GLB |
| Weapons | Smoother twin khopesh arcs with cyan edges and engraved blade channels |
| Motion | Wings fold for idle and stride, open on Glide and tuck at a ceiling perch. The 20-joint skeleton and five named clips drive the existing trial actions. |

V3 uses newly sculpted details over Syphra’s V2 geometry. Compare face, silhouette, armor and blades with the owner’s board in the front, three-quarter, profile, back and detail renders. Nyxara’s silver hair and shield and K.R.A.I.T.O.R.’s mechanical wings remain distinct from Syphra’s violet hair, membranes and paired blades.

## Technical record

| Item | V3 |
| --- | --- |
| Source and builder | `art/blender/characters/CHR_Syphra/Syphra_V3.blend` and `tools/build_syphra_v3.py` |
| Runtime export | `game/assets/characters/heroes/CHR_Syphra/Syphra_V3.glb` |
| Geometry | 32,482 indexed triangles, 23 material surfaces, UV and skin attributes present on every exported surface |
| Blender SHA-256 | `55c21cfad6d80d77ac8feb3aace0bf04aec0d02693cdecc39a5eb3e03749a4c2` |
| GLB SHA-256 | `3b534497be3a5815cfaa024dbe09de0bb47dce0d82abb28de0cff152828406e3` |

The Blender builder can reproduce the model and the five review views. Run it with Blender 4.3.2 and pass the editable source path, GLB output path and render directory after `--`. The Godot 4.7.2 trial checks the embedded wing texture, wing span in idle and Glide, and the association of animation clips with Syphra’s actions. The native capture shows all five clips at 24 fps on the Reach deck.

This is a third-person playtest model. Final UV and texture review, first-person arms, LODs, visual approval and device performance are pending.
