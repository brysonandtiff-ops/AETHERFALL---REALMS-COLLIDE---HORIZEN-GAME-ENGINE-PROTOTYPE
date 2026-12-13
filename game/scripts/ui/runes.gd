extends RefCounted
## Small vector illustrations shared by the gallery, HUD and results panel.
## Each action combines a semantic motif, its hero's tint and slot marks.
const PATHS := {
	"Tank": "M32 3L56 11V28Q55 48 32 61Q9 48 8 28V11ZM32 12L16 17L18 35L32 50Z",
	"Damage": "M5 3L16 7L53 48L57 44L61 48L48 61L44 57L48 53L7 16ZM59 3L57 16L41 31L34 24L48 7ZM23 34L30 41L16 53L20 57L16 61L3 48L7 44L11 48Z",
	"Support": "M24 6H40V24H58V40H40V58H24V40H6V24H24ZM32 22L24 32L32 42L40 32Z",
	"Archive": "M5 15L29 21V57L5 49ZM59 15L35 21V57L59 49ZM32 2L39 10L32 17L25 10Z",
	"target": "M10 27A23 23 0 0 1 27 10L27 17A16 16 0 0 0 17 27ZM37 10A23 23 0 0 1 54 27H47A16 16 0 0 0 37 17ZM54 37A23 23 0 0 1 37 54V47A16 16 0 0 0 47 37ZM27 54A23 23 0 0 1 10 37H17A16 16 0 0 0 27 47ZM32 22L42 32L32 42L22 32Z",
	"crystal": "M32 3L48 24L32 59L16 24ZM32 15L25 25L32 43ZM5 16L15 34L7 30ZM59 16L49 34L57 30Z",
	"portal": "M32 5A21 27 0 1 1 31.9 5ZM32 11A14 21 0 1 0 32.1 11ZM32 16L38 31L32 47L26 31Z",
	"claw": "M4 52Q9 15 26 9L15 25L17 32ZM19 59Q27 14 44 5L34 24L36 34ZM38 55Q46 20 60 15L52 29L54 35Z",
	"bolt": "M38 3L9 37H27L21 61L56 23H37L48 3Z",
	"moon": "M43 7A26 26 0 1 0 57 43Q19 53 43 7ZM46 13L49 23L59 26L49 29L46 39L43 29L33 26L43 23Z",
	"sun": "M32 2L39 19L58 11L49 29L62 35L45 40L49 58L32 48L15 58L19 40L2 35L15 29L6 11L25 19ZM32 20A12 12 0 1 0 32.1 20Z",
	"dash": "M6 11L35 32L6 53L15 32ZM29 8L60 32L29 56L41 32Z",
	"link": "M18 26L34 10Q56 -2 59 22L54 31L41 44L36 37L50 21L43 15L26 32ZM46 38L30 54Q8 66 5 42L10 33L23 20L28 27L14 43L21 49L38 32Z",
	"bloom": "M32 58Q4 56 3 28Q28 29 32 58Q36 29 61 28Q60 56 32 58ZM32 5Q50 22 32 39Q14 22 32 5Z",
	"wave": "M4 44Q18 1 51 15Q28 15 41 35Q49 47 60 30Q55 54 27 41Q15 34 4 44ZM4 53Q16 40 32 49T60 45Q47 59 30 54T4 53Z",
	"fist": "M8 16L16 12L22 29L25 28L21 9L31 6L35 26L39 26L37 7L46 9L48 29L51 29L52 14L60 18L56 40L44 54L23 58L6 40L7 32L27 34L31 39L37 32L14 29Z",
	"flame": "M31 60Q-3 51 17 19Q15 33 23 33Q37 18 31 3Q49 12 46 32L55 22Q63 54 36 59Q46 45 34 35Q34 46 26 46Z",
	"wing": "M5 8Q44 12 55 34L59 55L46 45L31 47L37 39L20 37L29 30L12 25L22 22Z",
	"snare": "M5 9L32 22L59 9L45 32L59 55L32 42L5 55L19 32ZM32 25L24 32L32 39L40 32Z",
	"hour": "M10 6H54L46 13V21L36 32L46 43V51L54 58H10L18 51V43L28 32L18 21V13ZM24 14V20L32 27L40 20V14ZM23 50H41L32 39Z",
	"drop": "M32 3Q24 18 14 31A21 21 0 1 0 50 31ZM18 34Q19 49 31 52Q14 55 18 34Z",
	"arrow": "M5 56L37 22L23 18L59 5L47 41L42 27L12 60Z",
	"heart": "M32 58L7 33C-7 7 21 1 32 19C43 1 71 7 57 33ZM28 24V31H21V38H28V45H36V38H43V31H36V24Z",
	"bat": "M3 10Q21 12 27 28L28 18L32 22L36 18L37 28Q43 12 61 10Q53 19 60 36Q44 29 45 46Q35 36 32 56Q29 36 19 46Q20 29 4 36Q11 19 3 10Z",
	"crown": "M7 14L22 29L32 7L42 29L57 14L51 45H13ZM15 50H49V56H15ZM32 27L26 35L32 42L38 35Z",
	"potion": "M21 5H43V11H40V23L56 46Q60 57 48 57H16Q4 57 8 46L24 23V11H21ZM30 12V24L22 36L40 33L34 24V12ZM18 43L23 48L28 43L23 38Z",
	"blast": "M8 8L27 18L38 3L39 23L60 18L47 35L60 47L38 43L29 61L23 43L2 46L17 29ZM32 22L23 34L33 42L42 31Z",
}
const MOTIFS := {
	"fist":"KNUCKLES JAB BASH BITE ATTACK BATON",
	"Tank":"GUARD INTERCEPT SCREEN COVER SHELL BASTION LOCK BRACE BARRIER BULWARK GUARD DOME PACK",
	"heart":"RESCUE REGEN REPAIR PATCH TREAT STITCH PACT",
	"moon":"CRESCENT ECLIPSE VEIL SHADE NIGHT",
	"bat":"DOMINION GLIDE",
	"link":"TETHER LINK CONDUIT VINE DRAG GRASP LASH THREAD ANCHOR",
	"wave":"FIN RIPTIDE CRASH MIRE BURROW",
	"claw":"CLAW FANG THORN QUILL REND MAW",
	"dash":"VAULT LUNGE BREACH STEP SLIP HOP ZIP ZOOM FETCH ROLL BACKSTEP POUNCE",
	"snare":"ROOT TRAP SNARE GRID HEX SEAL DOMAIN",
	"sun":"WALTZ MASQUE STATIC DAYBREAK CAKE CARNIVAL",
	"blast":"DUMMY PRANK SPARK MINE BARRAGE SHATTER BACKDRAFT GIGGLE",
	"portal":"HOOP RING MIRROR CIRCUIT SONAR CIRCLE ECHO",
	"bolt":"COIL SURGE ARC BEAM PING",
	"target":"ROUND MARK BEACON ARRAY RUNE",
	"arrow":"LANCE PIN LINE VOLLEY ROUTE RUNWAY",
	"crystal":"FACET REFRACT RELIC OATH",
	"flame":"CINDER FORGE OVEN",
	"bloom":"THICKET WEAVE SPORE FUSION MALLOW",
	"hour":"RESET REWIND DILATION RECALL",
	"drop":"DRAIN DEBT VENOM",
	"potion":"TONIC MIX BREW",
	"Damage":"KHOPESH RIPOSTE",
	"wing":"CARRY RELEASE",
}
const ULTIMATES := {"CHR_KRAIT":"RESCUE", "CHR_Dreadhull":"FORGE", "CHR_Syphra":"DOMINION", "CHR_Temporis":"RESET", "CHR_Symbion":"FUSION"}
const COLORS := ["91eaff", "ef95ff", "93ffca", "ffb78b", "ffe287", "b7a1ff"]
static var cache := {}

static func icon(key: String, slot := -1, hero := "") -> Texture2D:
	var tag := "%s/%s/%s" % [hero, key, slot]
	if cache.has(tag):
		return cache[tag]
	var shape := key
	for motif in MOTIFS:
		if key in MOTIFS[motif].split(" "):
			shape = motif
			break
	var tint: String = COLORS[slot % COLORS.size()] if slot >= 0 else "ffda91"
	var svg := '<svg width="96" height="96" viewBox="0 0 64 64" xmlns="http://www.w3.org/2000/svg">'
	svg += '<defs><linearGradient id="g" x2="0.3" y2="1"><stop stop-color="#fff8e4"/><stop offset=".55" stop-color="#%s"/><stop offset="1" stop-color="#9359ff"/></linearGradient></defs>' % tint
	if slot >= 0:
		var angle := absi(hero.hash()) % 180
		svg += '<g transform="rotate(%d 32 32)" fill="none" stroke="#%s" stroke-width="2"><path d="M3 40A30 30 0 0 1 40 3M61 24A30 30 0 0 1 24 61"/></g>' % [angle,tint]
		svg += '<g transform="translate(7 7) scale(.78)">'
	svg += '<path d="%s" fill="url(#g)" fill-rule="evenodd" stroke="#fff0da" stroke-width=".8"/>' % PATHS.get(shape, PATHS.crystal)
	svg += '</g></svg>' if slot >= 0 else '</svg>'
	var image := Image.new()
	if image.load_svg_from_string(svg) != OK:
		push_error("Invalid icon " + tag)
		return null
	cache[tag] = ImageTexture.create_from_image(image)
	return cache[tag]

static func portrait(id: String, role: String) -> Texture2D:
	var path := "res://assets/ui/portraits/Artisan/%s.webp" % id
	if not ResourceLoader.exists(path):
		path = "res://assets/ui/portraits/%s.webp" % id
	if not cache.has(path):
		cache[path] = load(path) if ResourceLoader.exists(path) else icon(role)
	return cache[path]
