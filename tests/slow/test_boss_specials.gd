extends GutTest
## Pomon erikoishyökkäykset: merkityllä alueella seisova saa iskun, alueen ulkopuolella oleva ei; merkki katoaa ja tila palautuu.


func test_each_special_hits_only_inside_its_marked_area() -> void:
	GameState.new_world(4321)
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 30:
		await get_tree().physics_frame
	var player := get_tree().get_first_node_in_group("player") as Player
	for x in get_tree().get_nodes_in_group("enemies"):
		x.free()
	var spot := player.global_position
	player.set_physics_process(false)
	var species: Array = DataDB.monsters.keys().filter(func(k: String) -> bool: return DataDB.monsters[k] is Dictionary and DataDB.monsters[k].has("specials"))
	assert_gte(species.size(), 15)
	for sid in species:
		var boss := Enemy.new()
		boss.monster_id = sid
		boss.region_id = room.region.id
		room.region.add_child(boss)
		boss.set_physics_process(false)
		boss._find_player()
		boss._player = player
		assert_not_null(boss.special, sid)
		for a in boss.special.list:
			assert_lte(float(a["range_min"]), float(a["range_max"]))
			assert_gte(float(a["telegraph"]), 0.75, "%s %s: ehtii väistää" % [sid, a["id"]])
			for inside in [true, false]:
				var dist := float(a["range_min"]) + 1.0
				if str(a["shape"]) == "circle":
					dist = float(a["radius"]) - 1.0
				boss.global_position = spot + Vector3(0, 0, -dist)
				player.global_position = spot
				player.vitals.max_hp = 100000.0
				player.vitals.hp = 100000.0
				boss.special.start(a)
				if not inside:
					player.global_position = spot + Vector3(float(a["radius"]) + 6.0, 0, 0)
				var done := false
				var guard := 0
				while not done and guard < 400:
					guard += 1
					done = boss.special.tick(1.0 / 60.0)
				assert_true(done, "%s %s päättyy" % [sid, a["id"]])
				var hurts: bool = inside and float(a.get("damage_mult", 1.0)) > 0.0   # a call for help (rally) marks no blow: it never hurts
				assert_eq(player.vitals.hp < 100000.0, hurts, "%s %s: %s alueella" % [sid, a["id"], "osuu" if hurts else "ei osu"])
		boss.free()
