# AETHERFALL: REALMS COLLIDE — Tank-first map blueprint
**AF-MAP-TANK-FIRST-20261201 | v0.3 proposal | 8 selected themes + 2 contenders**

8 owner-selected map themes plus 2 new contenders. Layouts, IDs, modes, measurements, asset budgets and mechanics are proposals, not approved or implemented.

Roster authority: [PR #40](https://github.com/brysonandtiff-ops/AETHERFALL---REALMS-COLLIDE---HORIZEN-GAME-ENGINE-PROTOTYPE/pull/40) at `09760cac3c8c338aeb54fe65ce051c8052772586` (open). Read `OFFICIAL_TANK_ROSTER.md` and `TANK_MODEL_DOSSIERS.json`. Do not treat the older main-branch registry as the active lineup.

## Ten tank design inputs
| Tank | Source combat status | Environment response |
|---|---|---|
| K.R.A.I.T.O.R | Mobile dive/rescue; full kit transfer and ascension pending | Elevated rescue ledges with walkable access, clear landing pockets and retreat sightlines |
| ThornDell | Venom/root disruption; exact kit pending | Wide anchor bays, branched approaches and counter-flanks around roots |
| Nyxara | Eclipse shield/protection direction; exact kit pending | Team-width cover pockets, shield staging positions and two retreat exits |
| Dreadhull | Reclamation/temporary cover and displacement; selected concept kit | Clearly marked, symmetric salvage sockets; fixed cover remains; open lateral displacement lanes |
| Murkfin | Ambush/dive/denial concept; final kit pending | Low concealed approaches with safe exit, readable ambush corners and reveal angles |
| Tidebreaker | Reef engage/zone control concept; final kit pending | Broad turns, nonlethal displacement space and edge barriers |
| MAWBROOD | Plant-spider interception/ambush; final kit pending | Readable trap sockets at route junctions, never the only way through |
| Kumbralo | Owner-directed damaging mushroom mist and consent-based carry of up to two allies; tuning pending | Extra-wide bypasses, protected unloading pockets; test consent, safe exit and disconnect recovery |
| Jesterlock | Decoy/taunt/misdirection proposal; final kit pending | Distinct landmarks, alternate entries and decoy positions with clear counter-angles |
| Zul’Kari | Chitin anchor/control/sustain concept; kit reconciliation pending | Anchor niches, retreat/recovery cover and re-engagement routes |

## Master roster and modelling targets
| # | Map | Status | Footprint | Height | Modular assets | Landmarks |
|---|---|---|---|---|---|---|
| 01 | Atlantis — The Sunken Citadel | selected_theme | 128 × 96 m | 28 m | 36 | 7 |
| 02 | The Awakened Sphinx | selected_theme | 156 × 104 m | 26 m | 40 | 8 |
| 03 | Veil Manor | selected_theme | 104 × 88 m | 22 m | 34 | 7 |
| 04 | Rift Carnival | selected_theme | 124 × 120 m | 30 m | 42 | 9 |
| 05 | Verdant Maze | selected_theme | 140 × 108 m | 32 m | 38 | 8 |
| 06 | Gravefall — The Cursed Fleet | selected_theme | 168 × 100 m | 28 m | 42 | 10 |
| 07 | Starfall Arena | selected_theme | 144 × 144 m | 32 m | 44 | 10 |
| 08 | The Ossuary Deep — The Titan’s Rest | selected_theme | 128 × 124 m | 38 m | 40 | 10 |
| 09 | The Gilded Colossus | new_contender | 152 × 108 m | 34 m | 42 | 9 |
| 10 | The Forbidden Archive | new_contender | 136 × 108 m | 30 m | 40 | 8 |

## Universal blockout and cover dimensions
All figures are preliminary design targets. Proxy width 3.2 m / height 4.5 m is an intentionally adjustable test object, not a measured hero.
| Item | Proposed dimensions |
|---|---|
| Scale / grid | 1 unit = 1 m / 0.5 m |
| Main lane / flank width | 9–12 m / 5–6.5 m |
| Large gate / headroom | 4.5 × 5.5 m / 5.5 m |
| Turn and landing bays | At least 8 × 8 m |
| Full cover | Height 4.5–5.5 m, width 4.5–6 m |
| Low / mid cover height | 1.0–1.4 m / 2.2–3.0 m |
| Wall thickness | 0.4–0.6 m |
| Main walkable ramp | Start with ≤15° slope, validate with movement controller |

- **Clearance:** Verify actual widest animated collision envelope plus at least 1 m total lateral clearance and at least 0.5 m vertical clearance; enlarge all paths, cover and doors if any hero needs it. Proxy is not a measured tank size. Large tank full cover must block actual relevant eye/hurtbox lines, not rely on nominal height.
- **Spawn:** Protected spawn rooms with two independent exits, no direct hostile sightline or hazard/portal access into spawn; equal role-appropriate safe travel times for symmetric control; compare attack/defense by side swap in escort.
- **Cover:** Solid readable collision; staggered full-cover pockets, no unavoidable crossfire, no dominant uncounterable sniper perch; decorative foliage, glass and VFX do not imply cover.
- **Dynamic:** Visual plus audio warning 3 s initial target, predictable state cycle, no random lethal geometry, no crush/entrapment, permanent alternatives for every critical route, same rules both teams. No buffs or new hero abilities inferred.
- **Walkability:** All objectives reachable by walking with largest tank envelope; all optional jumps and portals have a clearly signed walkable fallback; carry paths allow consent and protected unloading.

## Per-map construction briefs

### 01. Atlantis — The Sunken Citadel
ID: `MAP_ATLANTIS` (proposed). selected theme; all detailed designs pending review.
- **Shape and mode:** Broken trident / crescent; Control.
- **Routes:** Raised tidal dais; outer crescent bridge; two dry pressure-tunnel routes.
- **Player interaction:** Tidal gate shortcuts and current lifts; no swimming required.
- **Tank cover:** Coral buttresses, solid stone fins, dry refuge bays, open rescue landing decks.
- **Material palette:** Blue coral limestone / brass / glass.
- **Landmark models (7):** trident dais, tidal gate, pressure tunnel, glass dome, current lift, coral colonnade, dry refuge.
- **Separate dynamic parts:** gate leaf, lift platform, current VFX, waterline panel.

### 02. The Awakened Sphinx
ID: `MAP_SPHINX` (proposed). selected theme; all detailed designs pending review.
- **Shape and mode:** Curved winged scarab / stepped escort; Escort.
- **Routes:** Three curved temple stages, open court bypasses and dry tomb ramps.
- **Player interaction:** Escort a stone scarab; checkpoint opens alternate chamber doors.
- **Tank cover:** Staggered sandstone piers, full-height tomb walls, wide turn bays, protected payload approach.
- **Material palette:** Ochre sandstone / gold / lapis.
- **Landmark models (8):** sphinx gate, scarab payload, obelisk court, tomb gate, ramp gallery, relic chamber, terrace, sandstone colonnade.
- **Separate dynamic parts:** payload, checkpoint gates, sand curtain, lift slab.

### 03. Veil Manor
ID: `MAP_VEIL_MANOR` (proposed). selected theme; all detailed designs pending review.
- **Shape and mode:** Offset three-storey mansion / cellar loop; Control.
- **Routes:** Ballroom, side galleries, garden approach and cellar ramps.
- **Player interaction:** Paired mirror shortcuts and opening bookcase passages; permanent stairs/ramps.
- **Tank cover:** Opaque fireplace walls, broad doors, alcoves, balcony breaks, anti-spawn sightline screens.
- **Material palette:** Dark timber / wrought iron / violet stained glass.
- **Landmark models (7):** ballroom, grand staircase, mirror gate, library wall, garden court, cellar passage, clock balcony.
- **Separate dynamic parts:** mirror portal frame, bookcase slider, stair bridge, warning lights.

### 04. Rift Carnival
ID: `MAP_RIFT_CARNIVAL` (proposed). selected theme; all detailed designs pending review.
- **Shape and mode:** Three-lobed carnival / offset rings; Control / rotating objectives.
- **Routes:** Big top, midway loop, side attraction courts; outer path is always walkable.
- **Player interaction:** Optional cannons, ride crossings and rotating stage access.
- **Tank cover:** Solid ride bases, covered queue lanes, landing platforms, sturdy ticket kiosks; guardrails.
- **Material palette:** Painted steel / canvas / brass / neon.
- **Landmark models (9):** big top, cannon platform, roller coaster station, carousel, trapeze gantry, midway arch, ticket kiosk, funhouse, stage.
- **Separate dynamic parts:** stage rotor, ride car, cannon, trapeze carriage.

### 05. Verdant Maze
ID: `MAP_VERDANT_MAZE` (proposed). selected theme; all detailed designs pending review.
- **Shape and mode:** Braided river / terraced jungle; Control / rotating objectives.
- **Routes:** Three braided routes, dry bridges, canopy terraces and shrine clearings.
- **Player interaction:** Bamboo gate rotations and optional waterfall/vine routes.
- **Tank cover:** Rock buttresses, thick roots, open clearings, broad dry ramps; vegetation never substitutes for collision.
- **Material palette:** Bamboo / mossy stone / water / wood.
- **Landmark models (8):** shrine, canopy bridge, waterfall, bamboo gate, root arch, river crossing, cliff terrace, clearing.
- **Separate dynamic parts:** bamboo gate leaf, vine traversal anchor, water slide VFX, canopy lift.

### 06. Gravefall — The Cursed Fleet
ID: `MAP_GRAVEFALL` (proposed). selected theme; all detailed designs pending review.
- **Shape and mode:** Linked shipwreck decks / broken zigzag; Escort.
- **Routes:** Quay to wreck decks to relic dock; continuous lower wharf route.
- **Player interaction:** Move a cursed cargo; gangplank shortcuts open at announced docking states.
- **Tank cover:** Solid hull bulkheads, cargo blocks, wide gangways and shield staging bays; salvage sockets matched for both teams.
- **Material palette:** Weathered wood / oxidised iron / bone / cyan lanterns.
- **Landmark models (10):** flagship wreck, cargo dock, ship ribs, chain bridge, relic crane, lower wharf, captain court, cargo payload, lighthouse, salvage yard.
- **Separate dynamic parts:** gangplank, cargo cart, crane arm, tide VFX.

### 07. Starfall Arena
ID: `MAP_STARFALL` (proposed). selected theme; all detailed designs pending review.
- **Shape and mode:** Split orbital amphitheatre / concentric arcs; Control / rotating objectives.
- **Routes:** Outer ring, opposed spoke ramps and segmented terraces.
- **Player interaction:** Announced orbital bridge shifts expose alternate routes; central ring remains accessible.
- **Tank cover:** Full-height radial walls, pillar clusters and solid relief bays break circular sightlines.
- **Material palette:** Dark marble / gold / celestial emissive glass.
- **Landmark models (10):** celestial dais, orbital bridge, observatory arch, amphitheatre, pillar gate, star altar, outer ring, arrival terrace, meteor sculpture, score monument.
- **Separate dynamic parts:** orbit bridge, signal beacon, objective platform, starfall VFX.

### 08. The Ossuary Deep — The Titan’s Rest
ID: `MAP_OSSUARY` (proposed). selected theme; all detailed designs pending review.
- **Shape and mode:** Curving fossil spine / branching ribs; Domination.
- **Routes:** Spine gallery, rib-side caverns and lower tunnel loop.
- **Player interaction:** Announced bone bridges open side routes; safe permanent cavern paths.
- **Tank cover:** Massive ribs as full cover, wide excavation tunnels, broad fossil anchor bays; no squeeze traps.
- **Material palette:** Ivory fossil / basalt / turquoise crystal.
- **Landmark models (10):** giant skull, spine bridge, rib vault, crystal well, lower cavern, fossil gate, excavation terrace, bone bridge, soul lantern hall, arch.
- **Separate dynamic parts:** bone bridge hinge, crystal lift, gate slab, soul well VFX.

### 09. The Gilded Colossus
ID: `MAP_GILDED_COLOSSUS` (proposed). new contender; all detailed designs pending review.
- **Shape and mode:** Offset stepped saddle / two shoulder decks; Control / rotating objectives.
- **Routes:** Broad shoulder decks, protected belly galleries and central command chamber; permanent walkable ramps.
- **Player interaction:** Armour bridges periodically dock; freight lifts give optional high-ground rotations.
- **Tank cover:** Armour plates, piston housings, broad recovery bays, safe landing decks, protected edge walls.
- **Material palette:** Bronze / blackened steel / crimson banners / cyan reactor.
- **Landmark models (9):** colossus torso, shoulder battery, command chamber, armour bridge, freight lift, belly gallery, piston tower, landing terrace, reactor shrine.
- **Separate dynamic parts:** armour bridge, freight platform, piston decoration, warning beacon.

### 10. The Forbidden Archive
ID: `MAP_FORBIDDEN_ARCHIVE` (proposed). new contender; all detailed designs pending review.
- **Shape and mode:** Staggered zigzag / stacked reading courts; Control / rotating objectives.
- **Routes:** Offset reading courts, book-stack gallery, lower ink canal promenade and upper ramps.
- **Player interaction:** Announced sliding bookcase shortcuts and archive lifts; never close the last walkable route.
- **Tank cover:** Opaque bookcases, desk islands, tall stone piers, turning bays and wide archive loading alcoves.
- **Material palette:** Mahogany / carved stone / bronze / amber and violet glass.
- **Landmark models (8):** grand reading hall, vaulted stack tower, floating tome atrium, archive lift, ink canal bridge, restricted vault, scroll gallery, observatory window.
- **Separate dynamic parts:** bookcase slider, archive lift, vault door, floating book VFX.

## Asset pipeline and initial performance budgets
- Separate editable Blender sources, simplified collision, pivots, UV/PBR materials, LOD0/1/2 and GLB exports.
- Use reusable wall, floor, ramp, pillar, stair, cover, trim, railing, portal frame and gate modules. Apply transforms; maintain consistent origin and metres.
- Small prop 300–3,000 triangles; large modular piece 1,000–8,000; landmark 15,000–35,000. LOD1 ~50%, LOD2 ~20%. Use shared 1K/2K materials.
- Start profiling at 150k–350k visible environment triangles on mobile (not total map triangles). Count heroes and VFX separately; optimise from actual profiling.
- Target 60 FPS mobile / 120 FPS high-end only after real tests; not achieved or promised.
- MAP_<ID>_<ZONE>_<ASSET>_LOD0; separate COL_, TRG_, PIV_, VFX_ and NAV_ identifiers

## Acceptance and evidence gates
1. Owner approval of 2 contenders and each detailed layout; preserve approved eight themes and all artwork.
2. Blender blockout with scaled largest-hero proxy; check routes, cover, turning, camera, vertical transitions and spawn sightlines.
3. Native engine tests: all ten hero envelopes and confirmed abilities, opposing team spawn travel, side swaps, trap/cover/portal counterplay, rescue and carry safe exit, no stuck or clipped states.
4. Build modular meshes with separate simplified collision, UVs, material trims, LODs, animation pivots and lighting zones; import Godot with stable IDs.
5. Test real 5v5 with full roster combinations, fair objective access, queue/rejoin and dynamic state sync; profile target devices.
6. Collect actual native screenshots, short gameplay videos, exact source commit/hash, device identification, and test outputs before production signoff.

## Limitations
- Exact tank collider dimensions, animation envelopes, final combat kits and timings are not available for all ten.
- No native Blender modelling, engine import, performance testing, runtime capture or repository mutation executed.
- Original Vellaris layout image was not re-verified; boards are provisional.
- Image-rendered diagram labels are illustrative; written plan supersedes accidental generated text.
