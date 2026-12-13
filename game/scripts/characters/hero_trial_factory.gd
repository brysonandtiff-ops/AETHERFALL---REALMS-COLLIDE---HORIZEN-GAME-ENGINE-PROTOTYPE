extends RefCounted

const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const Kits := preload("res://scripts/characters/roster_kits.gd")
const Practice := preload("res://scenes/characters/heroes/RosterTrial.tscn")

static func create(entry: Dictionary, role: String) -> Node3D:
	var path := Catalog.trial_path(entry)
	var tank_loadout: bool = entry.get("bloodshield_loadout", false)
	var model_path := Catalog.model_path(entry)
	var trial: Node3D
	if not path.is_empty():
		var scene := load(path) as PackedScene
		trial = scene.instantiate() as Node3D
		if entry.get("reach_rig", false):
			trial.hero_scene = load(model_path) as PackedScene
	elif Kits.KITS.has(entry.id):
		trial = Practice.instantiate()
		var kit: Dictionary = Kits.VELLARIS_TANK if tank_loadout else Kits.KITS[entry.id]
		trial.configure(entry, kit, model_path, role)
	else:
		return null
	trial.bloodshield_loadout = tank_loadout
	trial.use_world_clips = entry.get("reach_rig", false)
	if trial.use_world_clips and not trial.first_person_model:
		var view_file: String = entry.get("viewmodel", "Reach_FirstPerson.glb")
		var view_path := Catalog.MODELS.path_join(entry.id).path_join(view_file)
		trial.first_person_model = load(view_path) as PackedScene
	return trial
