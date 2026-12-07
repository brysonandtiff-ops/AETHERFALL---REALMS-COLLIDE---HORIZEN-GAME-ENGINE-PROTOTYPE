extends RefCounted

const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Kits := preload("res://scripts/characters/roster_kits.gd")
const Practice := preload("res://scenes/characters/heroes/RosterTrial.tscn")

static func create(entry: Dictionary, role: String) -> Node3D:
	var path := Catalog.trial_path(entry)
	if not path.is_empty():
		var scene := load(path) as PackedScene
		return scene.instantiate() as Node3D
	if not Kits.KITS.has(entry.id):
		return null
	var trial := Practice.instantiate()
	trial.configure(entry, Kits.KITS[entry.id], Catalog.model_path(entry), role)
	return trial
