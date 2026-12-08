extends RefCounted

## Provisional arena actions. The roster keeps the source design records.
const KITS := {
	"CHR_KRAIT": {
		"color": "64dbea",
		"hp": 130,
		"allies": true,
		"passive": {"name": "Selfless Momentum", "event": "rescue", "text": "Ally protection boosts speed and refreshes part of Vault Drive."},
		"actions": [
			{
				"short": "KNUCKLES", "name": "Rift Knuckles", "cd": 0.55,
				"text": "Hit in melee. Every third hit lunges and hits harder.",
				"steps": [
					{"kind": "shot", "damage": 21, "reach": 3.1, "combo": true},
				],
			},
			{
				"short": "VAULT", "name": "Vault Drive", "cd": 5,
				"text": "Take up to two collision-limited dashes.",
				"charges": 2,
				"steps": [
					{"kind": "dash", "distance": 3.35, "time": 0.26},
				],
			},
			{
				"short": "INTERCEPT", "name": "Guardian Intercept", "cd": 5.5,
				"text": "Dash toward a practice ally and shield them.",
				"steps": [
					{"kind": "dash", "distance": 3.4, "ally": true},
					{"kind": "ally", "type": "guard", "amount": 32, "time": 3.1},
				],
			},
			{
				"short": "BREACH", "name": "Breakthrough", "cd": 5.2,
				"text": "Drive through the lane and knock back a nearby enemy.",
				"steps": [
					{"kind": "dash", "distance": 4.45, "time": 0.42, "damage": 24, "push": 1.25},
				],
			},
			{
				"short": "RESCUE", "name": "Not One Left Behind", "cd": 12,
				"text": "Move faster and absorb part of a nearby ally’s damage.",
				"steps": [
					{"kind": "speed", "scale": 1.5, "time": 4},
					{"kind": "ally", "type": "link", "amount": 34, "time": 4, "share": 0.5},
				],
			},
		],
	},
	"CHR_Nyxara": {
		"color": "a671ef",
		"hp": 128,
		"allies": true,
		"actions": [
			{
				"short": "CRESCENT", "name": "Eclipse Crescent", "cd": 0.8,
				"text": "Send a crescent of eclipse energy down the lane.",
				"steps": [
					{"kind": "shot", "damage": 18, "reach": 10.8},
				],
			},
			{
				"short": "SCREEN", "name": "Umbra Screen", "cd": 5.8,
				"text": "Place a temporary shield that intercepts shots.",
				"steps": [
					{"kind": "deploy", "type": "screen", "time": 4.1, "hp": 54},
				],
			},
			{
				"short": "COVER", "name": "Moonward", "cd": 4.3,
				"text": "Shield a nearby practice ally.",
				"steps": [
					{"kind": "ally", "type": "guard", "amount": 30, "time": 3.3},
				],
			},
			{
				"short": "ECLIPSE", "name": "Total Eclipse", "cd": 10.5,
				"text": "Create a protective eclipse field that delays nearby sentry fire.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 4.6, "life": 4.6, "ally_guard": 14, "slow": 0.38, "heal": 3},
				],
			},
			{
				"short": "GRASP", "name": "Void Grasp", "cd": 6.2,
				"text": "Pull a visible enemy toward you and delay its next shot.",
				"steps": [
					{"kind": "move_enemy", "force": 2.3, "damage": 9, "reach": 10.0, "slow": 0.55},
				],
			},
		],
	},
	"CHR_Murkfin": {
		"color": "4cdef0",
		"hp": 124,
		"passive": {"name": "Gloomwake", "event": "dive", "text": "A successful dive empowers the next few strikes."},
		"actions": [
			{
				"short": "FIN", "name": "Fin Slash", "cd": 0.65,
				"text": "Slash a target in front of Murkfin.",
				"steps": [
					{"kind": "shot", "damage": 24, "reach": 3.15, "cone": 0.64},
				],
			},
			{
				"short": "VEIL", "name": "Depth Veil", "cd": 4.5,
				"text": "Surge through a short defensive current.",
				"steps": [
					{"kind": "guard", "amount": 19, "time": 1.7},
					{"kind": "speed", "scale": 1.32, "time": 2.3},
				],
			},
			{
				"short": "DRAG", "name": "Drag Below", "cd": 4.1,
				"text": "Hook a visible target and pull it closer.",
				"steps": [
					{"kind": "move_enemy", "force": 1.85, "damage": 12, "reach": 8.1, "slow": 0.55},
				],
			},
			{
				"short": "LUNGE", "name": "Terror Lunge", "cd": 5.1,
				"text": "Dive into melee range and hit each contacted enemy once.",
				"steps": [
					{"kind": "dash", "distance": 3.9, "time": 0.33, "damage": 25, "radius": 2.1},
				],
			},
			{
				"short": "MAW", "name": "Blackwater Maw", "cd": 10,
				"text": "Open a short-lived damaging pool ahead.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 2.95, "life": 4, "damage": 10, "period": 0.85, "slow": 0.24, "delay": 0.45},
				],
			},
		],
	},
	"CHR_Tidebreaker": {
		"color": "faab67",
		"hp": 145,
		"speed": 3.3,
		"passive": {"name": "Tidal Carapace", "event": "carapace", "text": "Successful displacement adds a short layer of shell protection."},
		"actions": [
			{
				"short": "CLAW", "name": "Claw Sweep", "cd": 0.85,
				"text": "Sweep a wide frontal area with a pincer.",
				"steps": [
					{"kind": "shot", "damage": 25, "reach": 3.7, "cone": 0.54, "chain": 1},
				],
			},
			{
				"short": "SHELL", "name": "Breaker Shell", "cd": 5.6,
				"text": "Brace inside a temporary shell shield.",
				"steps": [
					{"kind": "guard", "amount": 37, "time": 2.35, "arc": true},
				],
			},
			{
				"short": "RIPTIDE", "name": "Riptide Pull", "cd": 5.1,
				"text": "Pull a visible enemy and delay its next shot.",
				"steps": [
					{"kind": "move_enemy", "force": 2.55, "damage": 13, "reach": 10, "slow": 0.6},
				],
			},
			{
				"short": "CRASH", "name": "Harbor Crash", "cd": 5.7,
				"text": "Crash forward, hitting and pushing enemies aside.",
				"steps": [
					{"kind": "dash", "distance": 4.3, "time": 0.37, "damage": 24, "push": 1.55},
				],
			},
			{
				"short": "BASTION", "name": "Maelstrom Bastion", "cd": 11,
				"text": "Create a tidal zone that damages and disrupts targets inside it.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 3.35, "life": 4.2, "damage": 12, "slow": 0.24, "delay": 0.52},
				],
			},
		],
	},
	"CHR_Mawbriar": {
		"color": "c5dc61",
		"hp": 125,
		"passive": {"name": "Rooted Quarry", "event": "trap", "text": "A triggered bloom marks surviving prey for the next hit."},
		"actions": [
			{
				"short": "THORN", "name": "Thorn Lash", "cd": 0.74,
				"text": "Strike targets in the vine’s reach.",
				"steps": [
					{"kind": "shot", "damage": 20, "reach": 4.5},
				],
			},
			{
				"short": "TRAP", "name": "Snap Bloom", "cd": 4.1,
				"text": "Plant a delayed trap that triggers once when an enemy enters.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 1.65, "life": 6.2, "once": true, "damage": 27, "slow": 0.75, "delay": 0.65, "period": 0.22},
				],
			},
			{
				"short": "VINE", "name": "Vine Snare", "cd": 4.9,
				"text": "Drag an exposed target toward the trap lane.",
				"steps": [
					{"kind": "move_enemy", "force": 2.1, "damage": 9, "reach": 9.5, "slow": 0.61},
				],
			},
			{
				"short": "THICKET", "name": "Thicket Surge", "cd": 8.1,
				"text": "Cover an area in threatening blooms and slow the sentry.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 2.65, "life": 4.3, "damage": 7, "slow": 0.46, "delay": 0.65},
				],
			},
		],
	},
	"CHR_Jesterlock": {
		"color": "ea7ebf",
		"hp": 118,
		"passive": {"name": "Trickster’s Taunt", "event": "decoy", "text": "A shot hitting the decoy briefly empowers Jesterlock."},
		"actions": [
			{
				"short": "BATON", "name": "Baton Bash", "cd": 0.66,
				"text": "Swing at a nearby opponent.",
				"steps": [
					{"kind": "shot", "damage": 23, "reach": 3.15, "cone": 0.6},
				],
			},
			{
				"short": "DUMMY", "name": "Mirror Dummy", "cd": 5.3,
				"text": "Deploy a decoy the sentry will target while it has line of sight.",
				"steps": [
					{"kind": "deploy", "type": "decoy", "time": 5.1, "hp": 45},
				],
			},
			{
				"short": "PRANK", "name": "Prank Pull", "cd": 4.1,
				"text": "Pull an exposed enemy and interrupt its rhythm.",
				"steps": [
					{"kind": "move_enemy", "force": 1.5, "damage": 11, "reach": 8.6, "slow": 0.65},
				],
			},
			{
				"short": "WALTZ", "name": "Riot Waltz", "cd": 5.4,
				"text": "Dash sideways by facing the desired route and strike along it.",
				"steps": [
					{"kind": "dash", "distance": 3.8, "time": 0.34, "damage": 18},
					{"kind": "speed", "scale": 1.28, "time": 2},
				],
			},
			{
				"short": "MASQUE", "name": "Grand Masquerade", "cd": 11,
				"text": "Deploy a sturdier decoy and create a disruptive zone around it.",
				"steps": [
					{"kind": "deploy", "type": "decoy", "time": 6.2, "hp": 64, "distance": 1.9},
					{"kind": "field", "where": "ahead", "radius": 2.3, "life": 3.9, "damage": 8, "slow": 0.33},
				],
			},
		],
	},
	"CHR_ZulKari": {
		"color": "7d90f4",
		"hp": 133,
		"passive": {"name": "Chitin Cycle", "event": "chitin", "text": "A chitin shield that breaks restores a small amount of health."},
		"actions": [
			{
				"short": "CLAW", "name": "Rift Claw", "cd": 0.68,
				"text": "Rake targets inside a short frontal arc.",
				"steps": [
					{"kind": "shot", "damage": 24, "reach": 3.4, "cone": 0.66},
				],
			},
			{
				"short": "LOCK", "name": "Carapace Lock", "cd": 5.6,
				"text": "Brace against frontal fire with a temporary chitin shield.",
				"steps": [
					{"kind": "guard", "amount": 44, "time": 2.05, "arc": true},
				],
			},
			{
				"short": "BURROW", "name": "Burrow Surge", "cd": 5.1,
				"text": "Surge across safe ground and knock back enemies in the lane.",
				"steps": [
					{"kind": "dash", "distance": 3.8, "time": 0.34, "damage": 19, "push": 0.8},
				],
			},
			{
				"short": "RING", "name": "Abyssal Ring", "cd": 6.1,
				"text": "Hold the area with an interrupting damage ring.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 3.25, "life": 4.1, "damage": 8, "slow": 0.46},
				],
			},
			{
				"short": "REGEN", "name": "Regenerate", "cd": 9,
				"text": "Restore health and grow a short protective chitin layer.",
				"steps": [
					{"kind": "heal", "amount": 26},
					{"kind": "guard", "amount": 15, "time": 2.6},
				],
			},
		],
	},
	"CHR_Raven": {
		"color": "9e6bf4",
		"hp": 86,
		"actions": [
			{
				"short": "QUILL", "name": "Shadow Quill", "cd": 0.64,
				"text": "Cast a ranged shadow bolt.",
				"steps": [
					{"kind": "shot", "damage": 19, "reach": 15},
				],
			},
			{
				"short": "SLIP", "name": "Veil Slip", "cd": 4.3,
				"text": "Reposition with a short shadow step.",
				"steps": [
					{"kind": "dash", "distance": 3.85},
					{"kind": "speed", "scale": 1.22, "time": 1.4},
				],
			},
			{
				"short": "SHADE", "name": "Feathered Shade", "cd": 5.1,
				"text": "Mark an exposed enemy for the next hit.",
				"steps": [
					{"kind": "mark", "bonus": 15, "time": 3.2},
				],
			},
			{
				"short": "NIGHT", "name": "Nightfall", "cd": 8.7,
				"text": "Telegraph a damaging shadow zone around a target.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 2.65, "life": 4.1, "damage": 10, "delay": 0.74},
				],
			},
		],
	},
	"CHR_Voltex": {
		"color": "77ecff",
		"hp": 94,
		"actions": [
			{
				"short": "COIL", "name": "Coil Bolt", "cd": 0.7,
				"text": "Fire a bolt that chains once to a nearby visible enemy.",
				"steps": [
					{"kind": "shot", "damage": 19, "reach": 13, "chain": 1},
				],
			},
			{
				"short": "SURGE", "name": "Surge Step", "cd": 4.4,
				"text": "Dash into a new firing lane.",
				"steps": [
					{"kind": "dash", "distance": 3.8},
					{"kind": "speed", "scale": 1.25, "time": 2},
				],
			},
			{
				"short": "STATIC", "name": "Static Tag", "cd": 4.8,
				"text": "Tag a visible target for a stronger follow-up.",
				"steps": [
					{"kind": "mark", "bonus": 14, "time": 3.5},
				],
			},
			{
				"short": "GRID", "name": "Thunder Grid", "cd": 8.4,
				"text": "Lay a visible discharge field that delays the sentry.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 3, "life": 3.8, "damage": 9, "slow": 0.24, "delay": 0.6},
				],
			},
		],
	},
	"CHR_Rookbite": {
		"color": "f0ce83",
		"hp": 96,
		"actions": [
			{
				"short": "ROUND", "name": "Anchor Round", "cd": 1.15,
				"text": "Fire a narrow long shot that hits harder while stationary.",
				"steps": [
					{"kind": "shot", "damage": 26, "reach": 20, "cone": 0.89, "planted": true},
				],
			},
			{
				"short": "BRACE", "name": "Brace Stock", "cd": 4.7,
				"text": "Plant your feet briefly to boost the next shots.",
				"steps": [
					{"kind": "plant", "time": 2.1, "bonus": 9},
				],
			},
			{
				"short": "PIN", "name": "Pinning Shot", "cd": 5.1,
				"text": "Move a target back slightly and delay its shot.",
				"steps": [
					{"kind": "move_enemy", "force": -0.85, "damage": 16, "reach": 16, "slow": 0.62},
				],
			},
			{
				"short": "LINE", "name": "Long Watch", "cd": 9.3,
				"text": "Set a high-damage firing stance for a short window.",
				"steps": [
					{"kind": "plant", "time": 3, "bonus": 14},
				],
			},
		],
	},
	"CHR_Bombuckle": {
		"color": "ff9d60",
		"hp": 96,
		"actions": [
			{
				"short": "SPARK", "name": "Spark Lob", "cd": 0.85,
				"text": "Place a compact blast marker that detonates shortly after.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 1.38, "life": 1.13, "damage": 21, "delay": 0.54, "once": true, "period": 0.18},
				],
			},
			{
				"short": "MINE", "name": "Fuse Mine", "cd": 4.5,
				"text": "Lay a second, larger blast in the approach lane.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 2, "life": 4, "damage": 29, "delay": 0.84, "once": true, "period": 0.2},
				],
			},
			{
				"short": "HOP", "name": "Powder Hop", "cd": 4,
				"text": "Hop back from the blast lane.",
				"steps": [
					{"kind": "dash", "distance": 2.8, "back": true, "time": 0.24},
				],
			},
			{
				"short": "BARRAGE", "name": "Fuse Barrage", "cd": 8.6,
				"text": "Cover a wider area with a series of warned detonations.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 3.5, "life": 3.7, "damage": 12, "delay": 0.85, "period": 0.72},
				],
			},
		],
	},
	"CHR_Hexmire": {
		"color": "96c76b",
		"hp": 92,
		"actions": [
			{
				"short": "THORN", "name": "Fen Needle", "cd": 0.78,
				"text": "Send a curse thorn at the enemy.",
				"steps": [
					{"kind": "shot", "damage": 19, "reach": 13},
				],
			},
			{
				"short": "HEX", "name": "Swamp Hex", "cd": 4.9,
				"text": "Curse a visible sentry. Its next shot triggers the hex once.",
				"steps": [
					{"kind": "mark", "bonus": 0, "time": 3.7, "curse": 27},
				],
			},
			{
				"short": "MIRE", "name": "Mire Patch", "cd": 5.7,
				"text": "Place a lingering patch that weakens the enemy’s tempo.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 2.75, "life": 3.9, "damage": 7, "slow": 0.48},
				],
			},
			{
				"short": "DEBT", "name": "Witch’s Debt", "cd": 8.8,
				"text": "Put a stronger single-use hex on an exposed enemy.",
				"steps": [
					{"kind": "mark", "bonus": 0, "time": 4.7, "curse": 39, "reach": 14},
				],
			},
		],
	},
	"CHR_Vellaris_Bloodshield": {
		"color": "ed7596",
		"hp": 93,
		"actions": [
			{
				"short": "LANCE", "name": "Crimson Lance", "cd": 0.7,
				"text": "Send a bolt of blood magic down the lane.",
				"steps": [
					{"kind": "shot", "damage": 20, "reach": 12},
				],
			},
			{
				"short": "TETHER", "name": "Blood Tether", "cd": 4,
				"text": "Pull an exposed target a short way toward you.",
				"steps": [
					{"kind": "move_enemy", "force": 1.3, "damage": 12, "reach": 9},
				],
			},
			{
				"short": "SEAL", "name": "Scarlet Seal", "cd": 5.1,
				"text": "Mark a target for a burst follow-up.",
				"steps": [
					{"kind": "mark", "bonus": 20, "time": 3},
				],
			},
			{
				"short": "SURGE", "name": "Sanguine Surge", "cd": 8.7,
				"text": "Threaten a close-range area with pulses of blood magic.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 3.25, "life": 3.5, "damage": 12, "delay": 0.4},
				],
			},
		],
	},
	"CHR_Solsera": {
		"color": "ffd584",
		"hp": 87,
		"actions": [
			{
				"short": "THREAD", "name": "Sunthread", "cd": 0.65,
				"text": "Release a narrow precision arrow.",
				"steps": [
					{"kind": "shot", "damage": 20, "reach": 17, "cone": 0.86},
				],
			},
			{
				"short": "STEP", "name": "Dawnstep", "cd": 4.2,
				"text": "Strafe by facing the desired line and stepping quickly.",
				"steps": [
					{"kind": "dash", "distance": 3.45},
				],
			},
			{
				"short": "VOLLEY", "name": "Prism Volley", "cd": 4.9,
				"text": "Fire a spread and catch one additional visible target.",
				"steps": [
					{"kind": "shot", "damage": 21, "reach": 13.2, "cone": 0.62, "chain": 1},
				],
			},
			{
				"short": "MARK", "name": "Sunmark", "cd": 5.3,
				"text": "Mark an exposed enemy for the next precision hit.",
				"steps": [
					{"kind": "mark", "bonus": 17, "time": 3.1, "reach": 15},
				],
			},
			{
				"short": "DAYBREAK", "name": "Daybreak", "cd": 10,
				"text": "Warn targets inside a circle before the arrow rain begins.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 3.1, "life": 4.1, "damage": 12, "delay": 0.8, "period": 0.71},
				],
			},
		],
	},
	"CHR_Vandalisk": {
		"color": "84e9c8",
		"hp": 95,
		"actions": [
			{
				"short": "FANG", "name": "Prism Fang", "cd": 0.69,
				"text": "Shoot a crystal projectile that can bounce off your reflector once.",
				"steps": [
					{"kind": "shot", "damage": 21, "reach": 13, "reflect": true},
				],
			},
			{
				"short": "MIRROR", "name": "Temporary Reflector", "cd": 5.7,
				"text": "Place one angled reflector. It can be destroyed by fire.",
				"steps": [
					{"kind": "deploy", "type": "reflector", "time": 5.4, "hp": 46},
				],
			},
			{
				"short": "FACET", "name": "Facet Shift", "cd": 4.4,
				"text": "Change position to line up a ricochet.",
				"steps": [
					{"kind": "dash", "distance": 3.15},
				],
			},
			{
				"short": "REFRACT", "name": "Refraction", "cd": 4.5,
				"text": "Release a wider crystal shot with one finite bounce.",
				"steps": [
					{"kind": "shot", "damage": 27, "reach": 15, "reflect": true, "cone": 0.64},
				],
			},
			{
				"short": "SHATTER", "name": "Shatterstorm", "cd": 9.7,
				"text": "Unleash a powerful volley with a single reflected path.",
				"steps": [
					{"kind": "shot", "damage": 43, "reach": 16, "reflect": true, "chain": 1},
				],
			},
		],
	},
	"CHR_Emberlyn": {
		"color": "ff906f",
		"hp": 91,
		"passive": {"name": "Heat Rhythm", "event": "heat", "text": "Hits build heat. Heat decays and can fuel Heatweave."},
		"actions": [
			{
				"short": "ARC", "name": "Ember Arc", "cd": 0.65,
				"text": "Strike a target inside a short fire arc.",
				"steps": [
					{"kind": "shot", "damage": 23, "reach": 4, "cone": 0.61},
				],
			},
			{
				"short": "CINDER", "name": "Cinder Step", "cd": 4.1,
				"text": "Step forward and scorch enemies in your path.",
				"steps": [
					{"kind": "dash", "distance": 3.4, "damage": 15, "time": 0.28},
				],
			},
			{
				"short": "WEAVE", "name": "Heatweave", "cd": 4.8,
				"text": "Spend stored heat to strengthen a close strike.",
				"steps": [
					{"kind": "shot", "damage": 18, "reach": 4.4, "heat": true, "cone": 0.66},
				],
			},
			{
				"short": "BACKDRAFT", "name": "Backdraft", "cd": 4.6,
				"text": "Retreat and leave a brief flame region behind.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 1.9, "life": 2.6, "damage": 7},
					{"kind": "dash", "distance": 2.9, "back": true},
				],
			},
			{
				"short": "WALTZ", "name": "Phoenix Waltz", "cd": 9.3,
				"text": "Trace a telegraphed fire circle around Emberlyn.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 3.35, "life": 3.6, "damage": 12, "delay": 0.47},
				],
			},
		],
	},
	"CHR_BonewheelRider": {
		"color": "e1a0fc",
		"hp": 97,
		"actions": [
			{
				"short": "JAB", "name": "Rim Jab", "cd": 0.72,
				"text": "Hit a target ahead with the rim of the wheel.",
				"steps": [
					{"kind": "shot", "damage": 22, "reach": 3.6, "cone": 0.62},
				],
			},
			{
				"short": "ROLL", "name": "Wheel Rush", "cd": 4.5,
				"text": "Roll forward and displace enemies hit during the rush.",
				"steps": [
					{"kind": "dash", "distance": 4.55, "damage": 21, "push": 1.1, "time": 0.46},
				],
			},
			{
				"short": "RELIC", "name": "Relic Rattle", "cd": 5.6,
				"text": "Drop a disruptive trinket that triggers on an enemy.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 1.9, "life": 4.5, "damage": 17, "slow": 0.77, "once": true},
				],
			},
			{
				"short": "CIRCUIT", "name": "Bonewheel Circuit", "cd": 8.7,
				"text": "Build momentum for a fast charge and a brief reposition window.",
				"steps": [
					{"kind": "dash", "distance": 4.9, "damage": 30, "push": 1.55, "time": 0.49},
					{"kind": "speed", "scale": 1.26, "time": 2.6},
				],
			},
		],
	},
	"CHR_Temporis": {
		"color": "d1b4ff",
		"hp": 103,
		"allies": true,
		"passive": {"name": "Temporal Echo", "event": "echo", "text": "Chrono Beam leaves a brief healing echo."},
		"actions": [
			{
				"short": "BEAM", "name": "Chrono Beam", "cd": 1.05,
				"text": "Heal a nearby ally and leave a small healing echo.",
				"steps": [
					{"kind": "ally", "type": "heal", "amount": 17, "time": 0},
				],
			},
			{
				"short": "ANCHOR", "name": "Time Anchor", "cd": 5.5,
				"text": "Mark a nearby ally for one emergency save.",
				"steps": [
					{"kind": "ally", "type": "anchor", "amount": 0, "time": 4.1},
				],
			},
			{
				"short": "REWIND", "name": "Phase Rewind", "cd": 4.7,
				"text": "Restore a bounded amount of health lost in the last 3.2 seconds.",
				"steps": [
					{"kind": "ally", "type": "rewind", "amount": 31, "time": 0},
				],
			},
			{
				"short": "DILATION", "name": "Time Dilation Field", "cd": 5.9,
				"text": "Help allies recover while delaying a nearby sentry’s shots.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 3.55, "life": 4, "heal": 6, "slow": 0.41},
				],
			},
			{
				"short": "RESET", "name": "Reset Protocol", "cd": 10.8,
				"text": "Restore eligible recent damage for nearby living allies.",
				"steps": [
					{"kind": "ally", "type": "rewind", "amount": 40, "time": 0, "team": true},
				],
			},
		],
	},
	"CHR_Symbion": {
		"color": "ed93bc",
		"hp": 105,
		"allies": true,
		"passive": {"name": "Evolution Bond", "event": "link", "text": "A maintained, visible link provides periodic regeneration and an attack bonus."},
		"actions": [
			{
				"short": "LASH", "name": "Symbiotic Lash", "cd": 1.05,
				"text": "Heal and support a nearby wounded ally.",
				"steps": [
					{"kind": "ally", "type": "heal", "amount": 18, "time": 0},
				],
			},
			{
				"short": "LINK", "name": "Shared Vitality", "cd": 5.5,
				"text": "Share a bounded portion of a linked ally’s damage.",
				"steps": [
					{"kind": "ally", "type": "link", "amount": 30, "time": 6, "share": 0.38},
				],
			},
			{
				"short": "SPORE", "name": "Adaptive Spore", "cd": 5.2,
				"text": "Release a spore field that repeatedly heals nearby allies.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 3.35, "life": 3.7, "heal": 9, "ally_guard": 5},
				],
			},
			{
				"short": "FORGE", "name": "Bio-Forge", "cd": 5.9,
				"text": "Give the linked ally temporary protection and empower your next hits.",
				"steps": [
					{"kind": "ally", "type": "forge", "amount": 25, "time": 3.3},
				],
			},
			{
				"short": "FUSION", "name": "Ascendant Fusion", "cd": 10.5,
				"text": "Help allies recover and shield them in a short-range field.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 4.3, "life": 5, "heal": 12, "ally_guard": 11, "boost": 1.16},
				],
			},
		],
	},
	"CHR_Orion": {
		"color": "98c9fd",
		"hp": 100,
		"allies": true,
		"actions": [
			{
				"short": "ARC", "name": "Arc Pulse", "cd": 0.77,
				"text": "Fire a ranged arc at a visible target.",
				"steps": [
					{"kind": "shot", "damage": 17, "reach": 14},
				],
			},
			{
				"short": "CONDUIT", "name": "Ward Conduit", "cd": 5.4,
				"text": "Place a construct that fires at visible enemies.",
				"steps": [
					{"kind": "deploy", "type": "turret", "time": 5.6, "hp": 37},
				],
			},
			{
				"short": "REPAIR", "name": "Repair Arc", "cd": 3.7,
				"text": "Restore health to a nearby practice ally.",
				"steps": [
					{"kind": "ally", "type": "heal", "amount": 25, "time": 0},
				],
			},
			{
				"short": "ARRAY", "name": "Conduit Array", "cd": 9.1,
				"text": "Create a repair zone that shields and heals allies over several pulses.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 4.5, "life": 4.8, "heal": 9, "ally_guard": 10},
				],
			},
		],
	},
	"CHR_Noxis": {
		"color": "dba6f0",
		"hp": 100,
		"allies": true,
		"actions": [
			{
				"short": "TONIC", "name": "Healing Tonic", "cd": 1.35,
				"text": "Throw a healing tonic to a nearby ally.",
				"steps": [
					{"kind": "ally", "type": "heal", "amount": 22, "time": 0},
				],
			},
			{
				"short": "HEX", "name": "Corrosive Flask", "cd": 4.2,
				"text": "Throw a flask that lingers and damages enemies.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 2.4, "life": 3.6, "damage": 8, "delay": 0.4},
				],
			},
			{
				"short": "MIX", "name": "Fortifying Mix", "cd": 4.8,
				"text": "Apply a short potion shield to an ally.",
				"steps": [
					{"kind": "ally", "type": "guard", "amount": 27, "time": 3.3},
				],
			},
			{
				"short": "BREW", "name": "Twin Brew", "cd": 8.5,
				"text": "Mix a pool that heals allies and damages enemies inside it.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 3.8, "life": 4.5, "heal": 11, "damage": 8, "delay": 0.46},
				],
			},
		],
	},
	"CHR_Pixi": {
		"color": "80e6f0",
		"hp": 83,
		"allies": true,
		"speed": 4.6,
		"actions": [
			{
				"short": "PING", "name": "Data Ping", "cd": 0.75,
				"text": "Tag the lane with a ranged sprite pulse.",
				"steps": [
					{"kind": "shot", "damage": 16, "reach": 14},
				],
			},
			{
				"short": "ZIP", "name": "Sprite Zip", "cd": 3.5,
				"text": "Dash quickly to a clearer angle.",
				"steps": [
					{"kind": "dash", "distance": 4.15, "time": 0.21},
				],
			},
			{
				"short": "PATCH", "name": "Patch Beacon", "cd": 4.5,
				"text": "Emit a local ally repair field.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 3.1, "life": 3.25, "heal": 8, "boost": 1.19},
				],
			},
			{
				"short": "ROUTE", "name": "Rapid Relay", "cd": 8.2,
				"text": "Give nearby allies protection and accelerate your movement.",
				"steps": [
					{"kind": "ally", "type": "guard", "amount": 28, "time": 3.25},
					{"kind": "speed", "scale": 1.56, "time": 4.1},
				],
			},
		],
	},
	"CHR_Maximus": {
		"color": "f6c68c",
		"hp": 98,
		"allies": true,
		"speed": 4.35,
		"actions": [
			{
				"short": "TREAT", "name": "Treat Stick", "cd": 1.3,
				"text": "Restore the health of a nearby practice ally.",
				"steps": [
					{"kind": "ally", "type": "heal", "amount": 20, "time": 0},
				],
			},
			{
				"short": "ZOOM", "name": "Zoomies", "cd": 4.1,
				"text": "Sprint along a short safe route and maintain speed afterward.",
				"steps": [
					{"kind": "dash", "distance": 4.25, "time": 0.26},
					{"kind": "speed", "scale": 1.28, "time": 2.6},
				],
			},
			{
				"short": "FETCH", "name": "Fetch Rescue", "cd": 5.4,
				"text": "Hurry to a nearby ally and give them a small shield.",
				"steps": [
					{"kind": "dash", "distance": 3.29, "ally": true},
					{"kind": "ally", "type": "guard", "amount": 23, "time": 3},
				],
			},
			{
				"short": "PACK", "name": "Pack Rally", "cd": 9.1,
				"text": "Create a close-range team recovery and mobility field.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 4.35, "life": 4.5, "heal": 9, "boost": 1.33},
				],
			},
		],
	},
	"CHR_Cupcake": {
		"color": "f6a7cf",
		"hp": 97,
		"allies": true,
		"passive": {"name": "The Living Recipe", "event": "recipe", "text": "Practice ally movement, shots and defense can produce POP, SPARK and MALLOW."},
		"actions": [
			{
				"short": "STITCH", "name": "Sprinkle Stitch", "cd": 1.05,
				"text": "Heal a nearby ally. Their next practice action can add a recipe ingredient.",
				"steps": [
					{"kind": "ally", "type": "heal", "amount": 16, "time": 0},
				],
			},
			{
				"short": "OVEN", "name": "Pocket Oven", "cd": 5.9,
				"text": "Place an oven that bakes a treat from two different ingredients.",
				"steps": [
					{"kind": "deploy", "type": "oven", "time": 7.4, "hp": 48, "distance": 2.1},
				],
			},
			{
				"short": "MALLOW", "name": "Marshmallow Rebound", "cd": 4.8,
				"text": "Protect a nearby ally with a temporary marshmallow shield.",
				"steps": [
					{"kind": "ally", "type": "guard", "amount": 31, "time": 3.5},
				],
			},
			{
				"short": "RUNWAY", "name": "Frosting Runway", "cd": 5.8,
				"text": "Lay a short speed lane that interrupts nearby sentry fire.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 2.8, "life": 4.2, "boost": 1.44, "slow": 0.3, "heal": 4},
				],
			},
			{
				"short": "CAKE", "name": "Party Time! The Living Cake", "cd": 10.2,
				"text": "Raise a healing and protection stage around Cupcake.",
				"steps": [
					{"kind": "field", "where": "self", "radius": 4.6, "life": 5.1, "heal": 11, "ally_guard": 8},
				],
			},
		],
	},
	"CHR_Pipspark": {
		"color": "dc9dfa",
		"hp": 115,
		"allies": true,
		"passive": {
			"name": "Relic Armour", "event": "relic",
			"text": "Protecting a practice ally or catching an enemy with a trap adds a capped temporary shield.",
		},
		"actions": [
			{
				"short": "HOOP", "name": "Bone Hoop", "cd": 4.6,
				"text": "Roll through a lane, knock enemies aside and leave a brief slowing trail.",
				"steps": [
					{"kind": "dash", "distance": 4.1, "time": 0.39, "damage": 19, "push": 1.0},
					{"kind": "field", "where": "self", "radius": 1.8, "life": 2, "slow": 0.29},
				],
			},
			{
				"short": "DOME", "name": "Taxidermy Dome", "cd": 5.4,
				"text": "Shield yourself and nearby practice allies inside a temporary dome.",
				"steps": [
					{"kind": "guard", "amount": 24, "time": 2.4},
					{"kind": "field", "where": "self", "radius": 3.7, "life": 3.1, "ally_guard": 14},
				],
			},
			{
				"short": "SNARE", "name": "Snare Trap", "cd": 4.9,
				"text": "Lob a hoop that briefly pulls and disrupts an enemy when triggered.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 2.15, "life": 4.5, "damage": 13,
						"pull": 1.1, "slow": 0.71, "once": true, "delay": 0.42},
				],
			},
			{
				"short": "GIGGLE", "name": "Giggle Pulse", "cd": 3.8,
				"text": "Disrupt nearby enemies and toughen briefly against return fire.",
				"steps": [
					{"kind": "guard", "amount": 13, "time": 1.75},
					{"kind": "field", "where": "self", "radius": 2.9, "life": 1.6, "damage": 6, "slow": 0.65},
				],
			},
			{
				"short": "CARNIVAL", "name": "Carnival Reliquary", "cd": 9.7,
				"text": "Raise a temporary carnival zone that shelters allies and disrupts enemies.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 4.3, "life": 4.6, "damage": 8,
						"slow": 0.36, "heal": 5, "ally_guard": 13},
				],
			},
		],
	},
	"CHR_Korvex": {
		"color": "bd8be9",
		"hp": 120,
		"actions": [
			{
				"short": "RUNE", "name": "Attrition Rune", "cd": 0.72,
				"text": "Fire a slow attrition pulse at a visible target.",
				"steps": [
					{"kind": "shot", "damage": 17, "reach": 11.5},
				],
			},
			{
				"short": "DOMAIN", "name": "Withering Domain", "cd": 4.9,
				"text": "Create a measured damage zone in the approach lane.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 2.7, "life": 4, "damage": 8, "slow": 0.26},
				],
			},
			{
				"short": "DRAIN", "name": "Essence Drain", "cd": 5.6,
				"text": "Pull a visible enemy in and restore some health.",
				"steps": [
					{"kind": "move_enemy", "force": 1.25, "damage": 13, "reach": 7.4},
					{"kind": "heal", "amount": 11},
				],
			},
			{
				"short": "OATH", "name": "Grave Oath", "cd": 9.8,
				"text": "Hold a defensive zone and absorb incoming damage for a time.",
				"steps": [
					{"kind": "guard", "amount": 26, "time": 3.1},
					{"kind": "field", "where": "self", "radius": 3, "life": 4, "damage": 10, "delay": 0.45},
				],
			},
		],
	},
	"CHR_Morrigan": {
		"color": "b978e1",
		"hp": 108,
		"actions": [
			{
				"short": "SHADE", "name": "Shade Bolt", "cd": 0.69,
				"text": "Cast a bolt of shadow across the arena.",
				"steps": [
					{"kind": "shot", "damage": 20, "reach": 12.5},
				],
			},
			{
				"short": "STEP", "name": "Hollow Step", "cd": 4.2,
				"text": "Move off a threatened lane with a short dash.",
				"steps": [
					{"kind": "dash", "distance": 3.4},
				],
			},
			{
				"short": "CIRCLE", "name": "Hush Circle", "cd": 5.5,
				"text": "Place a slow field that briefly damages and delays the sentry.",
				"steps": [
					{"kind": "field", "where": "ahead", "radius": 2.7, "life": 4, "damage": 7, "slow": 0.43},
				],
			},
			{
				"short": "ECHO", "name": "Midnight Echo", "cd": 9.1,
				"text": "Warn and damage enemies inside a targeted shadow zone.",
				"steps": [
					{"kind": "field", "where": "target", "radius": 3.3, "life": 4.1, "damage": 12, "delay": 0.76},
				],
			},
		],
	},
}

# Alternate practice loadout from Vellaris's Bloodshield concept.
const VELLARIS_TANK := {
	"color": "df4b72", "hp": 150, "speed": 3.8, "allies": true,
	"passive": {"name": "Royal Ichor", "event": "royal_ichor",
		"text": "Recover a small amount of health when your shield absorbs damage."},
	"actions": [
		{"short": "LANCE", "name": "Crimson Lance", "cd": 0.75,
			"text": "Strike a visible enemy with a blood crescent.",
			"steps": [{"kind": "shot", "damage": 18, "reach": 12}]},
		{"short": "BARRIER", "name": "Blood Barrier", "cd": 5.0,
			"text": "Brace the bloodshield against frontal attacks.",
			"steps": [{"kind": "guard", "amount": 38, "time": 2.4, "arc": true}]},
		{"short": "RIPOSTE", "name": "Crimson Riposte", "cd": 4.8,
			"text": "Strike, then absorb and counter the next frontal shot.",
			"steps": [{"kind": "shot", "damage": 14, "reach": 8.5},
				{"kind": "guard", "amount": 22, "time": 1.65, "arc": true, "counter": 18}]},
		{"short": "PACT", "name": "Sanguine Pact", "cd": 6.5,
			"text": "Link to a nearby ally and share part of their incoming damage.",
			"steps": [{"kind": "ally", "type": "link", "amount": 24, "share": 0.38, "time": 4.0, "reach": 8.0}]},
		{"short": "VEIL", "name": "Hemorrhage Veil", "cd": 8.8,
			"text": "Open a crimson zone that harms visible foes and heals allies.",
			"steps": [{"kind": "field", "where": "self", "radius": 3.55, "life": 3.5,
				"period": 0.75, "damage": 9, "heal": 6}]},
	],
}
