extends GutTest
## Aarrehuoneen vihjeet ja palkinto: jäljet salista huoneen oville päin (data/rooms.json clues) ja arkussa vähintään min_equipment varustetta.

var _region: Region


func before_each() -> void:
	GameState.new_world(7)
	GameState.new_run()
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	_region = Region.new()
	vp.add_child(_region)
	_region.build("r1", false)
	var frames := 0
	var done := [false]
	_region.build_finished.connect(func() -> void: done[0] = true)
	while not done[0] and frames < 3000:
		frames += 1
		await get_tree().physics_frame


func test_clue_trail_leads_toward_the_room_door() -> void:
	var clues := get_tree().get_nodes_in_group("room_clues")
	assert_gte(clues.size(), 4, "jäljet ja merkki syntyvät")
	var tr: Dictionary = (_region.def["treasure_rooms"] as Array)[0]
	var door := Vector2(float(tr["pos"][0]), float(tr["pos"][2]))
	var last := 1.0e9
	var nearer := 0
	for c in clues:
		var p := Vector2((c as Node3D).global_position.x, (c as Node3D).global_position.z)
		var d := p.distance_to(door)
		if d < last:
			nearer += 1
		last = minf(last, d)
	assert_gte(nearer, 3, "jäljet etenevät kohti huonetta")


func test_room_chest_holds_rare_reward() -> void:
	var rw: Dictionary = DataDB.rooms["reward"]
	for c in _region.get_children():
		if c is LootChest and str(((c as LootChest)._state()).get("room", "")) == "t1":
			var equip := 0
			for it in (c as LootChest)._state().get("contents", []):
				if str((it as Dictionary).get("kind", "")) == "equip":
					equip += 1
			assert_gte(equip, int(rw["min_equipment"]), "arkussa vähintään %d varustetta" % int(rw["min_equipment"]))
			return
	fail_test("huoneen arkkua ei löytynyt")
