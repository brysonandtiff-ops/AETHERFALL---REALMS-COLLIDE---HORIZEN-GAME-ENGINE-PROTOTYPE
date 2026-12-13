# Reach 0.5.12 Damage playtest

Open **Heroes → Damage → Play trial** for any of the twelve heroes. The Reach starts in third person. Press **V**, click the **right stick**, or tap **First person** to switch to the separate animated first-person model. Move with WASD, left stick, or a left-side touch drag. On desktop, click the arena to capture the mouse and use **Esc** to release it. Right stick and right-side touch aim the camera. **Retry** resets the trial and keeps the selected view.

| Hero | Playtest actions |
| --- | --- |
| Lockjaw | Bite, Pounce, Rend, Backstep |
| Syphra | Twin Khopesh, Sonar-Hex Hijack, Eclipse Wing-Cloak, Scarab-Bat Beacon, Eclipse Dominion, Khopesh Rip-Tether |
| Raven | Shadow Quill, Veil Slip, Feathered Shade, Nightfall |
| Voltex | Coil Bolt, Surge Step, Static Tag, Thunder Grid |
| Rookbite | Anchor Round, Brace Stock, Pinning Shot, Long Watch |
| Bombuckle | Spark Lob, Fuse Mine, Powder Hop, Fuse Barrage |
| Hexmire | Fen Needle, Swamp Hex, Mire Patch, Witch’s Debt |
| Vellaris | Crimson Lance, Blood Tether, Scarlet Seal, Sanguine Surge |
| Solsera | Sunthread, Dawnstep, Prism Volley, Sunmark, Daybreak |
| Vandalisk | Prism Fang, Temporary Reflector, Facet Shift, Refraction, Shatterstorm |
| Emberlyn | Ember Arc, Cinder Step, Heatweave, Backdraft, Phoenix Waltz |
| Bonewheel Rider | Rim Jab, Wheel Rush, Relic Rattle, Bonewheel Circuit |

The first five slots use **R**, **Q**, **E**, **F**, and **G** on keyboard. Syphra also uses **Shift** for the beacon and **right click** or **C** for Rip-Tether. She keeps the two-way beacon, ceiling perch and cloak behavior. Her V4 world rig has four new cast poses in Godot for Hijack, Beacon, Dominion and Tether.

Lockjaw, Syphra, Raven, Voltex, Vellaris and Bonewheel Rider use their existing art sources. Rookbite, Bombuckle, Hexmire, Solsera, Vandalisk and Emberlyn now use original rigged models made from their Reach kit briefs. Each has an editable Blender file and a distinct focus for its first-person model. The six new designs are proposals pending owner review. [Model briefs](../art/proposals/DAMAGE_REACH_MODELS.json) · [Blender builder](../../tools/build_damage_trial_models.py)

The Reach art pass adds a moon and layered cloud banks, cooler slate surfaces, brass route inlays, cyan cascades and a violet halo around the north sanctum. Plated sentries keep their original collision. The original deck, cover, stations and bridge routes carry through to the twilight build. [Reach art direction](../art/proposals/REACH_TWILIGHT_0_5_12.md)

The Godot test drives 53 cast slots from the Damage picker and checks matching animation events in both models. It also checks damage, bleed, shield theft, heat spending and reflector deployment. The existing range, roster and authored hero tests remain part of the evidence run. Production deformation polish, owner visual approval and physical-device testing are pending. [Damage integration test](../../game/tests/damage_reach_views_test.gd)
