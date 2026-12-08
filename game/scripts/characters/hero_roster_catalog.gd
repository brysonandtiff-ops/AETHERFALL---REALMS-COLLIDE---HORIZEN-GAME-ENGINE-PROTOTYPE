extends RefCounted
## Official tank order and the latest Damage and Support design records.

const GROUPS := {
	"Tank": [
		{
			"id": "CHR_KRAIT", "name": "K.R.A.I.T.O.R", "title": "The Sovereign Guardian",
			"partner": "CHR_Syphra",
			"mesh": "Kraitor_V4.glb", "trial": "KraitorTrial.tscn", "art": "Winged V4 · V5 first-person trial",
			"hook": "Dive into contested space to rescue allies.",
			"kit": "Earlier concepts · full kit and winged form assignment pending",
			"abilities": [
				"Rift Knuckles · Heavy gauntlet strikes with a lunging third hit.",
				"Vault Drive · Directional movement with launch and rebound concepts.",
				"Guardian Intercept · Dash to an ally and protect them briefly.",
			],
			"note": "Breakthrough, Not One Left Behind and Selfless Momentum belong to the historical Bryskar kit pending reconciliation.",
		},
		{
			"id": "CHR_ThornDell", "name": "ThornDell", "title": "The Venomroot",
			"hook": "Hold a lane with roots, venom and the Root Bulwark.",
			"mesh": "Reach_World.glb", "reach_rig": true, "art": "Rootwarden rigs · first-person trial",
			"trial": "ThornDellTrial.tscn", "kit": "Playable arena kit",
			"abilities": [
				"R · Attack",
				"Q · Root Bulwark · Deploy cover.",
				"E · Venom Field · Apply damage over time.",
				"F · Guard Aura · Reduce incoming damage.",
			],
		},
		{
			"id": "CHR_Nyxara", "name": "Nyxara", "title": "The Void Sentinel",
			"mesh": "Nyxara_V4.glb", "trial": "NyxaraTrial.tscn", "art": "V4 eclipse armor · first-person trial",
			"hook": "Control a lane with an eclipse screen, ally wards and a void pull.",
			"kit": "Tank · Provisional Reach kit",
			"abilities": [
				"R · Eclipse Crescent · Strike a visible enemy.",
				"Q · Umbra Screen · Block sentry shots with a projected ward.",
				"E · Moonward · Shield a nearby ally.",
				"F · Total Eclipse · Ward allies and delay sentry fire in a zone.",
				"G · Void Grasp · Pull a visible enemy toward you.",
			],
		},
		{
			"id": "CHR_Dreadhull", "name": "Dreadhull", "title": "Bonebrine Reaver",
			"hook": "Turn reclaimed wreckage into cover with the Ossuary Dredge.",
			"mesh": "Reach_World.glb", "reach_rig": true, "art": "Ossuary rigs · first-person trial",
			"trial": "DreadhullDrill.tscn", "kit": "Playable salvage kit",
			"abilities": [
				"R · Dredge Snare · Pull the sentry or wreckage toward you.",
				"Q · Salvage Recall · Gather salvage, armor and health.",
				"E · Reforge Bulwark · Spend salvage to raise cover.",
				"F · Wreckline Drag · Pull wreckage and delay the sentry.",
				"G · Graveyard Forge · Raise a defended salvage zone.",
				"Passive · Sunken Claim · Absorb hits to empower a defense.",
			],
		},
		{
			"id": "CHR_Murkfin", "name": "Murkfin", "title": "The Deep Lurker",
			"mesh": "Reach_World.glb", "reach_rig": true, "art": "Meshy-based rigs · first-person trial",
			"hook": "Ambush enemies and deny space with an aquatic dive kit.",
			"kit": "Proposed ability names",
			"abilities": ["Fin Slash", "Depth Veil", "Drag Below", "Terror Lunge", "Blackwater Maw", "Passive · Gloomwake"],
		},
		{
			"id": "CHR_Tidebreaker", "name": "Tidebreaker", "title": "The Tidal Bulwark",
			"mesh": "Reach_World.glb", "reach_rig": true, "art": "Meshy-based rigs · first-person trial",
			"hook": "Displace clustered foes and control lanes with a heavy reef shell.",
			"kit": "Proposed ability names",
			"abilities": ["Claw Sweep", "Breaker Shell", "Riptide Pull", "Harbor Crash", "Maelstrom Bastion", "Tidal Carapace"],
		},
		{
			"id": "CHR_Mawbriar", "name": "MAWBROOD", "title": "Plant-spider ambusher",
			"mesh": "Reach_World.glb", "reach_rig": true, "art": "Meshy-based rigs · first-person trial",
			"hook": "Intercept enemies and deny routes with carnivorous plant traps.",
			"kit": "Ability definitions pending",
		},
		{
			"id": "CHR_Kumbralo", "name": "Kumbralo", "title": "The Bog Titan",
			"hook": "Carry two consenting allies and pressure enemies with mushroom mist.",
			"mesh": "Reach_World.glb", "reach_rig": true, "art": "Rigged prototype · first-person trial",
			"trial": "KumbraloTrial.tscn", "kit": "Playable arena kit",
			"abilities": [
				"R · Body Bash · Strike for 22 damage at close range.",
				"Q · Belly Barrier · Halve incoming damage for two seconds.",
				"E · Gulp Transport · Board a consenting practice ally.",
				"F · Release · Let both passengers out onto safe ground.",
				"Passive · Mushroom Mist · Damage nearby enemies in sight.",
			],
			"note": "Miasma Bloom, Mire Slam and Toxic Overgrowth also appear on the concept board.",
		},
		{
			"id": "CHR_Jesterlock", "name": "Jesterlock", "title": "The Chaos Guard",
			"mesh": "Reach_World.glb", "reach_rig": true, "art": "Meshy-based rigs · first-person trial",
			"hook": "Win space with visible decoys, misdirection and taunts.",
			"kit": "Proposed ability names",
			"abilities": ["Baton Bash", "Mirror Dummy", "Prank Pull", "Riot Waltz", "Grand Masquerade", "Trickster's Taunt"],
		},
		{
			"id": "CHR_ZulKari", "name": "Zul’Kari", "title": "The Abyssal Warden",
			"mesh": "Reach_World.glb", "reach_rig": true, "art": "Meshy-based rigs · first-person trial",
			"hook": "Anchor a position through chitin armor, control and sustain.",
			"kit": "Concept kit · ability variants pending",
			"abilities": ["Carapace Lock", "Burrow Surge", "Rift Claw", "Abyssal Ring", "Regenerate", "Chitin Cycle"],
		},
	],
	"Damage": [
		{
			"id": "CHR_Lockjaw", "name": "Lockjaw", "title": "Skeletal melee predator",
			"hook": "Pounce into melee range, wound the target and backstep out.",
			"mesh": "Lockjaw_Trial.glb", "art": "Collectible-based prototype mesh · rigid animation",
			"trial": "LockjawTrial.tscn", "kit": "Playable arena kit",
			"abilities": [
				"R · Bite · Close-range strike.",
				"Q · Pounce · Lunge and hit once. Cover stops the lunge.",
				"E · Rend · Apply a short bleed.",
				"F · Backstep · Retreat without changing facing.",
			],
		},
		{
			"id": "CHR_Syphra", "name": "Syphra", "title": "The Eclipse Bat Saboteur",
			"mesh": "Syphra_V4.glb", "art": "V4 model proposal · Eclipse silk and inverted perch",
			"partner": "CHR_KRAIT", "trial": "SyphraTrial.tscn", "kit": "Damage Infiltrator · Provisional practice kit",
			"hook": "Glide through gaps in the defense, hijack shields, and return to cover on a scarab beacon.",
			"abilities": [
				"R · Twin Khopesh · Two close-range cuts. Strike from cloak for an ambush.",
				"Q · Sonar-Hex Hijack · Silence the sentry, steal its shield and rig a nearby health node.",
				"E · Eclipse Wing-Cloak · Stealth-glide forward or perch under the marked ledge.",
				"Shift / F · Scarab-Bat Beacon · Throw, blink, then rewind within three seconds.",
				"Right click / C · Khopesh Rip-Tether · Hook and pull a visible target.",
				"G · Eclipse Dominion · Shatter the sentry's shield and silence it inside a dome. A khopesh hit resets Glide once per target inside.",
				"Passive · Blood-Sonar Opportunist · Reveal foes below half health through cover.",
			],
		},
		{"id": "CHR_Raven", "name": "Raven", "title": "Shadow sorceress",
			"preview": true, "art": "Meshy model candidate · trial base trimmed",
			"hook": "Pressure sight lines with shadow sorcery.", "kit": "Ability definitions pending"},
		{"id": "CHR_Voltex", "name": "Voltex", "title": "Electrical combat",
			"preview": true, "art": "Meshy working model · pose and rig pending",
			"hook": "Proposed chain attacks punish clustered enemies.", "kit": "Working design · detailed kit pending"},
		{"id": "CHR_Rookbite", "name": "Rookbite", "title": "Heavy sniper",
			"hook": "Establish long-range lanes with a planted firing stance.", "kit": "Working design · detailed kit pending"},
		{"id": "CHR_Bombuckle", "name": "Bombuckle", "title": "Goblin artillery",
			"hook": "Use readable delayed blasts to take space.", "kit": "Working design · detailed kit pending"},
		{"id": "CHR_Hexmire", "name": "Hexmire", "title": "Swamp curse caster",
			"hook": "Proposed timed curses react to enemy ability use.", "kit": "Working design · ability variant pending"},
		{"id": "CHR_Vellaris_Bloodshield", "name": "Vellaris", "title": "Blood manipulation",
			"preview": true, "art": "Meshy model candidate · appearance review pending",
			"hook": "Proposed short blood-tether burst, limited by range and line of sight.",
			"kit": "Damage kit pending · historical tank kit archived"},
		{"id": "CHR_Solsera", "name": "Solsera", "title": "Solar archer",
			"hook": "Mobile precision and a telegraphed arrow rain.", "kit": "Roster and kit proposal",
			"abilities": ["Sunthread", "Dawnstep", "Prism Volley", "Sunmark", "Daybreak"]},
		{"id": "CHR_Vandalisk", "name": "Vandalisk", "title": "Crystal ricochet specialist",
			"hook": "Set up bounded ricochets with a visible, destroyable reflector.", "kit": "Roster and kit proposal",
			"abilities": ["Prism Fang", "Temporary reflector", "Facet Shift", "Refraction", "Shatterstorm"]},
		{"id": "CHR_Emberlyn", "name": "Emberlyn", "title": "Fire dancer",
			"hook": "Close-range momentum duelist with a limited heat resource.", "kit": "Roster and kit proposal",
			"abilities": ["Ember Arc", "Cinder Step", "Heatweave", "Backdraft", "Phoenix Waltz"]},
		{"id": "CHR_BonewheelRider", "name": "Bonewheel Rider", "title": "Rolling disruptor",
			"preview": true, "art": "Meshy export candidate · appearance review pending",
			"hook": "A grinning rider perched over a giant open bone-and-gold wheel.",
			"kit": "Approved appearance · Damage classification and kit pending review"},
	],
	"Support": [
		{"id": "CHR_Temporis", "name": "Temporis", "title": "The Chronowarden",
			"mesh": "CHR_Temporis_Blockout_v01.glb", "faces_negative_z": true,
			"art": "Recovered support blockout · rig pending",
			"hook": "Rescue allies with bounded, local time recovery.", "kit": "Support design proposal",
			"abilities": [
				"Chrono Beam · Heal an ally and recover eligible recent damage.",
				"Time Anchor · Mark an ally for one emergency rescue.",
				"Phase Rewind · Restore eligible ally state and find a safe position.",
				"Time Dilation Field · Create a temporary local slow field.",
				"Reset Protocol · Restore eligible allies toward a recent safe state.",
				"Passive · Temporal Echo · Leave a brief healing echo.",
			]},
		{"id": "CHR_Symbion", "name": "Symbion", "title": "The Living Bond",
			"mesh": "CHR_Symbion_Blockout_v01.glb", "faces_negative_z": true,
			"art": "Recovered support blockout · rig pending",
			"hook": "Sustain and strengthen an ally through a living tether.", "kit": "Support design proposal",
			"abilities": [
				"Symbiotic Lash · Heal through a tether and apply regeneration.",
				"Shared Vitality · Share a bounded portion of an ally's damage.",
				"Adaptive Spore · Heal, cleanse and adapt.",
				"Bio-Forge · Grow temporary armor and empower a linked ally.",
				"Ascendant Fusion · Briefly empower eligible linked allies.",
				"Passive · Evolution Bond · Earn bounded development stages.",
			]},
		{"id": "CHR_Orion", "name": "Orion", "title": "Arcane engineer",
			"hook": "Support allies with deployable magical constructs.", "kit": "Historical concept · detailed kit pending"},
		{"id": "CHR_Noxis", "name": "Noxis", "title": "Blood alchemist",
			"hook": "Mix potions that heal allies and debuff enemies.", "kit": "Historical concept · detailed kit pending"},
		{"id": "CHR_Pixi", "name": "Pixi", "title": "Mobile tech sprite",
			"hook": "Reposition quickly to provide technical utility.", "kit": "Historical concept · detailed kit pending"},
		{"id": "CHR_Maximus", "name": "Maximus", "title": "The speedy companion",
			"hook": "Puglier-inspired support with a treat stick and enthusiastic zoomies.", "kit": "Support role confirmed · kit pending"},
		{"id": "CHR_Cupcake", "name": "Cupcake", "title": "Sweet Restoration",
			"preview": true, "art": "Meshy export candidate · appearance review pending",
			"hook": "Allies complete visible recipes through movement, damage and protection.",
			"kit": "Living Recipe redesign proposal",
			"abilities": ["Sprinkle Stitch", "Pocket Oven", "Marshmallow Rebound", "Frosting Runway", "Party Time! The Living Cake", "Passive · The Living Recipe"]},
	],
	"Archive": [
		{"id": "CHR_Pipspark", "name": "Pipspark", "title": "Bone-curio tank design",
			"preview": true, "art": "Meshy export candidate · appearance review pending",
			"hook": "Owner-selected appearance preserved outside the official ten tanks.", "kit": "Historical reference · detailed kit pending"},
		{"id": "CHR_Korvex", "name": "Korvex", "title": "Attrition and zone control",
			"hook": "Preserved legacy character.", "kit": "Historical concept · outside the active roster"},
		{"id": "CHR_Morrigan", "name": "Morrigan", "title": "Gothic area control",
			"hook": "Preserved legacy character.", "kit": "Historical concept · outside the active roster"},
	],
}

const TRIALS := "res://scenes/characters/heroes/"
const MODELS := "res://assets/characters/heroes/"
const REFERENCES := "res://assets/ui/roster/"
const PREVIEWS := "res://assets/ui/roster/models/"

static func model_path(entry: Dictionary) -> String:
	if entry.get("preview", false):
		return PREVIEWS.path_join(entry.id + ".glb")
	var file: String = entry.get("mesh", "")
	return MODELS.path_join(entry.id).path_join(file) if not file.is_empty() else ""

static func trial_path(entry: Dictionary) -> String:
	var file: String = entry.get("trial", "")
	return TRIALS.path_join(file) if not file.is_empty() else ""
