extends GutTest
## The dwarf city (area r4): the stonework is built, the carvings can be read, and the guardians left on watch fight everything but each other.


func _build(rid: String) -> Region:
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)
	r.build(rid, false)
	var frames := 0
	while not done[0] and frames < 6000:
		frames += 1
		await get_tree().physics_frame
	return r


func test_the_city_stands_and_its_guardians_are_on_watch() -> void:
	GameState.new_world(41)
	var r: Region = await _build("r4")
	var city := r.get_node_or_null("DwarfCity") as DwarfCity
	assert_not_null(city, "the city is built")
	if city == null:
		return
	var told := {}
	for c in city.get_children():
		if c is CityCarving:
			told[(c as CityCarving).entry[0]] = true
			assert_gte((c as CityCarving).appraise_lines(1).size(), 2, "a carving tells something at the first level")
	assert_eq(told.size(), DwarfCity.HISTORY.size(), "every part of the history has its carving")
	var guards: Array = []
	var others: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and e.region_id == "r4" and r.is_ancestor_of(e):
			(guards if e.guard_mode else others).append(e)
	assert_gt(guards.size(), 3, "golems keep watch")
	assert_gt(others.size(), 0, "other creatures live at the edges")
	if guards.size() < 2 or others.is_empty():
		return
	assert_true((guards[0] as Enemy)._is_foe(others[0]), "a guard attacks other creatures")
	assert_true((others[0] as Enemy)._is_foe(guards[0]), "and they know it")
	assert_false((guards[0] as Enemy)._is_foe(guards[1]), "guards do not fight each other")
	assert_eq((guards[0] as Enemy).attitude(), "hostile", "a guard never lets the player pass as a friend")
