extends GutTest
## Aarrehuoneiden turvajärjestelyt (data/rooms.json `security`): vartija oven edessä ja arkun lukitus ehtokielellä. Aloitusalueella huone t1 on vartioitu, t2 lukittu.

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


func _chest(room: String) -> LootChest:
	for c in _region.get_children():
		if c is LootChest and str(((c as LootChest)._state()).get("room", "")) == room:
			return c
	return null


func test_guard_stands_in_front_of_guarded_room() -> void:
	var tr: Dictionary = {}
	for t in _region.def["treasure_rooms"]:
		if str(t["id"]) == "t1":
			tr = t
	var found: Enemy = null
	for c in _region.get_children():
		if c is Enemy and (c as Enemy).has_meta("sentinel_id") and str((c as Enemy).get_meta("sentinel_id")) == "tg_r1_t1":
			found = c
	assert_not_null(found, "huoneen t1 vartija puuttuu")
	if found != null:
		var d := Vector2(found.global_position.x - float(tr["pos"][0]), found.global_position.z - float(tr["pos"][2])).length()
		assert_between(d, 6.0, 14.0, "vartija on oven edessä, ei huoneen sisällä eikä kaukana")
	for c in _region.get_children():
		if c is Enemy and (c as Enemy).has_meta("sentinel_id"):
			assert_ne(str((c as Enemy).get_meta("sentinel_id")), "tg_r1_t2", "huone t2:lla ei ole vartijaa")


func test_locked_room_chest_needs_condition() -> void:
	var locked := _chest("t2")
	assert_not_null(locked)
	assert_true(locked.is_locked(), "t2:n arkku on aluksi lukossa")
	assert_true(locked.prompt().begins_with("Lukittu"))
	locked.interact(null)
	assert_false(locked.opened, "lukittu arkku ei aukea")
	var lock: Dictionary = locked._state()["lock"]
	assert_true(Conditions.evaluate(lock, {"stats": {"tier": 1.0}}), "ehto täyttyy, kun muoto on kehittynyt")
	var open_chest := _chest("t1")
	assert_not_null(open_chest)
	assert_false(open_chest.is_locked(), "t1:n arkku ei ole lukossa")


func test_other_regions_have_no_security() -> void:
	for rid in ["r2", "r3", "r4", "r5"]:
		assert_false(DataDB.rooms["security"].has(rid), "uudet asiat vain aloitusalueelle: " + rid)
