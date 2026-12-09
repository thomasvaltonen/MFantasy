extends Node
## Headless: does a creature get round a wall on the open surface? Drives Enemy._move_to from inside the camp to outside it.
func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	var s: OpenSurface = w.region.surface
	var p := w.player
	p.set_physics_process(false)
	for case in [["ork", Vector2(216, 312)], ["earth_golem", Vector2(112, 656)]]:
		var found := ""
		for id in DataDB.openworld["encounters"]:
			if DataDB.openworld["encounters"][id]["species"] == case[0]:
				found = id
		var at := OpenLayout._v2(DataDB.openworld["encounters"][found]["position"])
		p.global_position = s.ground(at.x + 30.0, at.y + 30.0) + Vector3(0, 40.0, 0)
		s.ensure_ground(p.global_position)
		var t := 0
		while (not s.navigation.ready_at(s.ground(at.x, at.y)) or not s._encounters_live.has(found)) and t < 3000:
			t += 1
			await get_tree().process_frame
		for _i in 60:
			await get_tree().physics_frame
		var e: Enemy = s._encounters_live[found].member
		e.set_physics_process(false)
		var goal := s.ground(case[1].x, case[1].y)
		var start := e.global_position
		var walked := 0.0
		var prev := start
		var frames := 0
		while frames < 2400 and Vector2(e.global_position.x - goal.x, e.global_position.z - goal.z).length() > 2.5:
			frames += 1
			e._move_to(goal, 4.0, 1.0 / 60.0)
			e.velocity.y = -6.0
			e.move_and_slide()
			walked += prev.distance_to(e.global_position)
			prev = e.global_position
			await get_tree().physics_frame
		print("CHASE %s ready %s class %d from %s to %s left %.1f straight %.1f walked %.1f seconds %.1f" % [case[0], s.navigation.ready_at(start), e._nav_class, start.round(), goal.round(),
			Vector2(e.global_position.x - goal.x, e.global_position.z - goal.z).length(), start.distance_to(goal), walked, frames / 60.0])
	get_tree().quit()
