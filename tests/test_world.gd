extends GutTest
## Maailman järkevyys: viholliset lattialla, ei päällekkäisiä rekvisiittoja, valot pois päältä.

var room: Node3D


func before_each() -> void:
	room = load("res://world/test_room.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame


func after_each() -> void:
	Fx.reset()


func test_enemies_settle_on_the_floor() -> void:
	for i in 90:
		await get_tree().physics_frame
	var count := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		count += 1
		assert_true(e.is_on_floor(), "%s ei ole lattialla" % e.monster_id)
		assert_lt(e.global_position.y, 0.3, "%s leijuu (y=%.2f)" % [e.monster_id, e.global_position.y])
	assert_gt(count, 3, "luolassa on vihollisia")


func test_dragon_spawns_free_of_props() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.monster_id == "dragon":
			for o in room._occupied:
				var d := Vector2(o["pos"].x - e.global_position.x, o["pos"].z - e.global_position.z).length()
				# varaukset sisältävät myös vihollisen oman varauksen (sama paikka), ohitetaan se
				if d < 0.05:
					continue
				assert_gt(d, float(o["r"]) * 0.5, "lohikäärme ei saa syntyä rekvisiitan päälle")


func test_reservations_do_not_overlap() -> void:
	var occ: Array = room._occupied
	var overlaps := 0
	for i in occ.size():
		for j in range(i + 1, occ.size()):
			var a: Dictionary = occ[i]
			var b: Dictionary = occ[j]
			var d := Vector2(a["pos"].x - b["pos"].x, a["pos"].z - b["pos"].z).length()
			if d < (float(a["r"]) + float(b["r"])) * 0.9:
				overlaps += 1
	assert_eq(overlaps, 0, "päällekkäisiä varauksia %d" % overlaps)


func test_deep_level_has_no_light_sources() -> void:
	assert_false(bool(DataDB.balance["world"]["lights"]))
	var omni := 0
	for n in room.find_children("*", "OmniLight3D", true, false):
		omni += 1
	assert_eq(omni, 0, "syvällä tasolla ei ole valonlähteitä")


func test_night_vision_skill_raises_ambient() -> void:
	var run: RunState = GameState.run
	assert_true(run.skills.owns("dark_sight"), "Pimeänäkö on aloitustaito")
	var before := float(room._env.ambient_light_energy)
	run.skills.add_mastery("dark_sight", 1000.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(float(room._env.ambient_light_energy), before, "taito kasvattaa näkyvyyttä")


func test_vision_light_grows_with_skill() -> void:
	var player: Player = get_tree().get_first_node_in_group("player")
	var run: RunState = GameState.run
	await get_tree().process_frame
	await get_tree().process_frame
	var before := float(player._vision_light.light_energy)
	run.skills.add_mastery("dark_sight", 1000.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_gt(float(player._vision_light.light_energy), before, "katsesuuntavalo kasvaa pimeänäön mukana")
	assert_false(player._vision_light.shadow_enabled)


func test_start_is_dark_and_original_colours() -> void:
	var w: Dictionary = DataDB.balance["world"]
	assert_lt(float(w["base_ambient"]), 0.5, "alussa on pimeää")
	assert_eq(float(w["saturation"]), 1.0, "ei väriefektiä")
	assert_lt(float(w["ambient_color"][0]), 0.4, "kylmä, tumma ambient")
