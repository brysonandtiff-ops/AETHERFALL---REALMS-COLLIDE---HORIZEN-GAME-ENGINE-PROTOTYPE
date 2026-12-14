extends SceneTree

const Shutdown := preload("res://tests/capture_audio_shutdown.gd")

const Catalog := preload("res://scripts/characters/hero_roster_catalog.gd")
const TITLE := "res://scenes/bootstrap/main.tscn"
const ROSTER := "res://scenes/ui/HeroRoster.tscn"
const TANKS := ["CHR_KRAIT", "CHR_ThornDell", "CHR_Nyxara", "CHR_Dreadhull", "CHR_Murkfin",
		"CHR_Tidebreaker", "CHR_Mawbriar", "CHR_Kumbralo", "CHR_Jesterlock", "CHR_ZulKari"]

var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		push_error(description)

func settle() -> void:
	await process_frame
	await process_frame

func capture(filename: String) -> void:
	var folder := OS.get_environment("AF_ROSTER_CAPTURE_DIR")
	if folder.is_empty():
		return
	if DisplayServer.get_name() == "headless" or not DirAccess.dir_exists_absolute(folder):
		check(false, "Roster capture needs a graphical viewport and output directory")
		return
	await settle()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(not frame.is_empty() and frame.save_png(folder.path_join(filename)) == OK, "Save " + filename)

func switch_role(roster: Node, index: int) -> void:
	roster.get_node("%Roles").get_child(index).pressed.emit()

func pick(roster: Node, index: int) -> void:
	roster.heroes.select(index)
	roster.heroes.item_selected.emit(index)

func check_model(roster: Node, character: String) -> void:
	check(roster.selected.id == character and roster.model_pivot.get_child_count() == 1,
			character + " has its own imported preview")
	check(not roster.model_pivot.find_children("*", "MeshInstance3D", true, false).is_empty(),
			character + " displays an actual imported mesh")
	check(roster.get_node("%ModelPreview").visible and not roster.get_node("%Reference").visible
			and roster.play.visible, character + " displays the correct roster actions")

func run() -> void:
	if change_scene_to_file(TITLE) != OK:
		await Shutdown.finish(self, 1)
		return
	await settle()
	var entry := current_scene.get_node_or_null("%HeroRoster") as Button
	if entry == null:
		check(false, "Title exposes Hero Roster")
		await Shutdown.finish(self, 1)
		return
	entry.pressed.emit()
	await settle()
	check(current_scene.active_page == "Heroes" and current_scene.roster != null,
			"Home opens the gallery in the command menu")
	change_scene_to_file(ROSTER)
	await settle()
	if current_scene == null or current_scene.scene_file_path != ROSTER:
		check(false, "Standalone roster still opens")
		await Shutdown.finish(self, 1)
		return
	var roster := current_scene
	check(roster.current_group.map(func(row): return row.id) == TANKS, "Ten tanks follow official V3 order")
	check_model(roster, "CHR_KRAIT")
	check("V5 first-person" in roster.get_node("%ModelStatus").text,
			"K.R.A.I.T.O.R displays the V5 trial")
	var seen := {}
	var model_count := 0
	var role_index := 0
	for role in Catalog.GROUPS:
		switch_role(roster, role_index)
		var row := 0
		for hero in Catalog.GROUPS[role]:
			check(not seen.has(hero.id), "Each hero has one roster entry")
			seen[hero.id] = true
			var trial := Catalog.trial_path(hero)
			var model := Catalog.model_path(hero)
			check(trial.is_empty() or ResourceLoader.exists(trial, "PackedScene"), "Trial opens for " + hero.name)
			check(model.is_empty() or ResourceLoader.exists(model, "PackedScene"), "Preview imports for " + hero.name)
			pick(roster, row)
			check(roster.play.visible, "Playable roster route for " + hero.name)
			if not model.is_empty():
				model_count += 1
				check_model(roster, hero.id)
			row += 1
		role_index += 1
	check(seen.size() == 32, "Roster covers the official tanks, current proposals and preserved archive")
	check(model_count == 32, "Roster exposes all 32 available 3D models")

	switch_role(roster, 0)
	pick(roster, 1)
	check_model(roster, "CHR_ThornDell")
	await capture("Hero_Roster.png")
	pick(roster, 7)
	check_model(roster, "CHR_Kumbralo")
	pick(roster, 4)
	check_model(roster, "CHR_Murkfin")
	await capture("Murkfin_Roster.png")
	switch_role(roster, 1)
	check_model(roster, "CHR_Lockjaw")
	switch_role(roster, 2)
	check(roster.selected.id == "CHR_Temporis" and roster.play.visible
			and roster.get_node("%Abilities").get_child_count() == 6,
			"Temporis exposes the full time kit and a practice trial")
	check_model(roster, "CHR_Temporis")
	pick(roster, 2)
	roster.play.pressed.emit()
	await settle()
	check(current_scene.scene_file_path.ends_with("/RosterTrial.tscn") and current_scene.hero_id == "CHR_Orion"
			and current_scene.hero_scene != null and current_scene.first_person_model != null, "Orion starts with both rigs")
	current_scene._back_to_title()
	await settle()
	roster = current_scene
	switch_role(roster, 2)
	pick(roster, 6)
	check_model(roster, "CHR_Cupcake")
	await capture("Cupcake_Roster.png")
	switch_role(roster, 3)
	check_model(roster, "CHR_Pipspark")
	switch_role(roster, 0)
	pick(roster, 3)
	check_model(roster, "CHR_Dreadhull")
	await capture("Dreadhull_Roster.png")
	roster.play.pressed.emit()
	await settle()
	check(current_scene != null and current_scene.scene_file_path.ends_with("/DreadhullDrill.tscn"),
			"Roster launches Dreadhull's ability drill")
	if failures == 0:
		print("HERO_ROSTER_PASS: exact tank order, 32 unique entries, live model previews, kit states and drill launch")
	await Shutdown.finish(self, 0 if failures == 0 else 1)
