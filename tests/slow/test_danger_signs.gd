extends GutTest
## Danger is told by the surroundings first (docs/plans/world/suunnitelma_luola.md V6): remains ring the homes of giants and lone large creatures, and the senses speak once.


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
	while not done[0] and frames < 3000:
		frames += 1
		await get_tree().physics_frame
	return r


func test_remains_ring_the_dangerous_homes() -> void:
	GameState.new_world(7)
	GameState.new_run()
	for rid in ["r1", "r2"]:
		var r: Region = await _build(rid)
		var signs: Array = r.get_node("DangerSigns").get_children() if r.has_node("DangerSigns") else []
		gut.p("SIGNS %s: %d" % [rid, signs.size()])
		assert_gte(signs.size(), 2, "%s: the ground warns" % rid)
		if rid == "r2":
			for s in signs:   # r2:ssa on kaksi jättiläistä (3.12.): kasa rengastaa lähintä
				var d := INF
				for g in r.def["giants"]:
					d = minf(d, Vector2(s.global_position.x - float(g["pos"][0]), s.global_position.z - float(g["pos"][1])).length())
				assert_between(d, 5.0, 24.0, "a ring, not on top of it")
		r.get_parent().queue_free()
		await get_tree().physics_frame


func test_senses_hints_state_what_is_felt_not_what_to_do() -> void:
	var texts := {}
	for h in DataDB.hints["hints"]:
		texts[str(h["id"])] = str(h["text"])
	for id in ["sense_remains", "sense_giant"]:
		assert_true(texts.has(id))
		for word in ["run", "avoid", "press", "sneak", "hide"]:
			assert_false(texts[id].to_lower().contains(word), "%s: no instructions" % id)

