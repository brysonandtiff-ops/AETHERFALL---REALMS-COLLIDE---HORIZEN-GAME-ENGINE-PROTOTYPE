extends RefCounted
## Local mastery for the current installation. Only registered, successful casts count.
const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Kits := preload("res://scripts/characters/roster_kits.gd")
const PROFILE := "user://reach_mastery.json"
const BLOODSHIELD := "CHR_Vellaris_Bloodshield.tank"
# Authored trials supply their own labels instead of using roster_kits.
const AUTHORED := {
	"CHR_Syphra":["KHOPESH","SONAR","GLIDE","BEACON","DOMINION","TETHER"],
	"CHR_Lockjaw":["BITE","POUNCE","REND","BACKSTEP"],
	"CHR_Dreadhull":["SNARE","RECALL","BULWARK","DRAG","FORGE"],
	"CHR_Kumbralo":["BASH","BARRIER","CARRY","RELEASE"],
	"CHR_ThornDell":["ATTACK","ROOT","VENOM","GUARD"],
}

var records := {}
var actions := {}
var loadouts := {}
var save_path := ""
var unsaved := false

func _init() -> void:
	for role in Catalog.GROUPS:
		for entry in Catalog.GROUPS[role]:
			loadouts[entry.id] = {"entry":entry,"role":role}
			if entry.id == "CHR_Vellaris_Bloodshield":
				loadouts[BLOODSHIELD] = {"entry":Catalog.bloodshield_tank(entry),"role":"Tank"}
			if AUTHORED.has(entry.id):
				actions[entry.id] = AUTHORED[entry.id]
			elif Kits.KITS.has(entry.id):
				actions[entry.id] = _labels(Kits.KITS[entry.id])
	actions[BLOODSHIELD] = _labels(Kits.VELLARIS_TANK)

static func _labels(kit: Dictionary) -> Array:
	return kit.actions.map(func(action): return action.short)

func open_profile(path := PROFILE) -> void:
	# Preserve newer or damaged files. The player can finish this session in memory.
	save_path = ""
	records.clear()
	unsaved = false
	if FileAccess.file_exists(path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK or not _valid(json.data):
			unsaved = true
			return
		records = json.data.records
	save_path = path

func _valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 1 or not data.get("records") is Dictionary:
		return false
	for item in data.records.values():
		if not item is Dictionary or not item.get("casts") is Array or not item.get("won") is bool:
			return false
		var best = item.get("best_ms")
		if typeof(best) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(best) or best < 0 or best != floor(best):
			return false
		if not item.casts.all(func(token): return token is String):
			return false
	return true

func _save() -> void:
	if save_path.is_empty():
		return
	# Finish the write before replacing the last complete record.
	unsaved = true
	var pending := save_path + ".tmp"
	var file := FileAccess.open(pending,FileAccess.WRITE)
	if not file:
		return
	var ok := file.store_string(JSON.stringify({"version":1,"records":records}))
	file.flush()
	var error := file.get_error()
	file.close()
	if ok and error == OK:
		unsaved = DirAccess.rename_absolute(ProjectSettings.globalize_path(pending),
				ProjectSettings.globalize_path(save_path)) != OK

func _entry(key: String) -> Dictionary:
	if not records.has(key):
		records[key] = {"casts":[],"won":false,"best_ms":0}
	return records[key]

func learn(key: String, token: String) -> bool:
	if not token in actions.get(key,[]):
		return false
	var item := _entry(key)
	if token in item.casts:
		return false
	item.casts.append(token)
	_save()
	return true

func win(key: String, timed_ms: int) -> bool:
	if not actions.has(key):
		return false
	var item := _entry(key)
	var faster: bool = timed_ms > 0 and (item.best_ms == 0 or timed_ms < item.best_ms)
	if faster or not item.won:
		if faster:
			item.best_ms = timed_ms
		item.won = true
		_save()
	return faster

func summary(key: String) -> Dictionary:
	var item: Dictionary = records.get(key,{})
	var learned: Array = item.get("casts",[])
	var tokens: Array = actions.get(key,[])
	var missing := tokens.filter(func(token): return not token in learned)
	var best := int(item.get("best_ms",0))
	var seals := [not tokens.is_empty() and missing.is_empty(),item.get("won",false),best>0]
	return {"known":tokens.size()-missing.size(),"total":tokens.size(),"seals":seals,
			"count":seals.count(true),"best":best,"next":missing.front() if missing else "",
			"unsaved":unsaved}

func next_trial(key: String) -> Dictionary:
	# The same role and hero order as the gallery. Never loop back to this kit.
	var order := loadouts.keys()
	var start := order.find(key)
	if start >= 0:
		for offset in range(1,order.size()):
			var candidate: String = order[(start+offset)%order.size()]
			if actions.has(candidate) and summary(candidate).count < 3:
				return loadouts[candidate]
	return {}

func total_seals() -> int:
	var total := 0
	for key in actions:
		total += summary(key).count
	return total

static func clock(ms: int) -> String:
	return "%d:%02d.%02d" % [floori(ms/60000.),floori(ms/1000.)%60,floori(ms/10.)%100]
