extends Node
## Drive the real player controller along open world roads (physics, collision, bridges, gates, seams).
## Headless: godot --headless --path . debug/openworld/walk.tscn -- [road ids...] (default: every road both ways)
const SCALE := 5.0

func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	DataDB.openworld["encounters"] = {}
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	var s: OpenSurface = w.region.surface
	var p := w.player
	var ids: Array = Array(OS.get_cmdline_user_args())
	if ids.is_empty():
		for r in s.layout.roads:
			ids.append(r["id"])
			ids.append("-" + str(r["id"]))
	Engine.time_scale = SCALE
	Engine.physics_ticks_per_second = int(60 * SCALE)
	Engine.max_physics_steps_per_frame = 32
	var bad := 0
	for id in ids:
		var reverse := str(id).begins_with("-")
		var pts: Array = Array(s.layout.road(str(id).trim_prefix("-"))["points"])
		if reverse:
			pts.reverse()
		var first: Vector3 = (pts[0] as Vector3).move_toward(pts[1], 4.0)   # not inside a monument at the road end
		var fell := false
		p.global_position = w.region.floor_at(first.x, first.z) + Vector3(0, 0.4, 0)
		p.velocity = Vector3.ZERO
		s.ensure_ground(p.global_position)
		for _i in 20:
			await get_tree().physics_frame
		var walked := 0.0
		var stuck := 0
		var lowest := INF
		var i := 1
		var best := INF
		var since := 0.0
		var prev := p.global_position
		Input.action_press("move_forward")
		while i < pts.size():
			await get_tree().physics_frame
			for e in get_tree().get_nodes_in_group("enemies"):
				e.queue_free()
			p.vitals.hp = p.vitals.max_hp
			p.vitals.stamina = p.vitals.max_stamina
			var target := Vector2(pts[i].x, pts[i].z)
			var here := Vector2(p.global_position.x, p.global_position.z)
			var d := here.distance_to(target)
			var dir := (target - here).normalized()
			p._yaw = atan2(-dir.x, -dir.y)
			walked += p.global_position.distance_to(prev)
			prev = p.global_position
			if s.owns_world(here.x, here.y):
				lowest = minf(lowest, p.global_position.y - s.layout.height(here.x, here.y))
			if not fell and p.global_position.y < w.region.floor_at(here.x, here.y).y - 4.0:
				fell = true
				stuck += 1
				print("  FELL %s at %s y %.1f ground %.1f tile %s" % [id, here.snapped(Vector2.ONE * 0.1), p.global_position.y, w.region.floor_at(here.x, here.y).y, s.tile_ready(p.global_position)])
			if d < 2.5:
				i += 1
				best = INF
				since = 0.0
				continue
			if d < best - 0.5:
				best = d
				since = 0.0
			else:
				since += 1.0 / 60.0
			if since > 4.0:
				stuck += 1
				print("  STUCK %s at %s toward %s y %.1f ground %.1f" % [id, here.snapped(Vector2.ONE * 0.1), target.snapped(Vector2.ONE), p.global_position.y, w.region.floor_at(here.x, here.y).y])
				for k in p.get_slide_collision_count():
					var hit := p.get_slide_collision(k)
					var c := hit.get_collider() as Node
					var cs := hit.get_collider_shape() as Node
					print("    hit %s shape %s %s normal %s at %s" % [c.get_path(), cs.name if cs else "?", (cs as CollisionShape3D).shape.get_class() if cs else "", hit.get_normal().snapped(Vector3.ONE * 0.01), hit.get_position().snapped(Vector3.ONE * 0.1)])
				var skip := here + dir * 3.0
				p.global_position = w.region.floor_at(skip.x, skip.y) + Vector3(0, 1.0, 0)
				since = 0.0
				best = INF
				if stuck > 8:
					break
		Input.action_release("move_forward")
		bad += stuck
		print("WALK %s %.0f m stuck %d lowest %.2f reached %d/%d" % [id, walked, stuck, lowest, i, pts.size()])
	print("WALK TOTAL stuck ", bad, " ", s.stats)
	get_tree().quit()
