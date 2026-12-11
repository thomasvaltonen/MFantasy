extends Node
## Walk the player along open world roads at running speed and report frame times and ground support.
## Windowed: godot --path . --resolution 1280x720 debug/openworld/perf.tscn -- road_id ...
func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	GameState.world.play_seconds = (15.0 if OS.get_environment("NIGHT") != "" else 4.0) * float(DataDB.ecology["clock"]["seconds_per_hour"])   # NIGHT=1: 23.00
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	var s: OpenSurface = w.region.surface
	while not s.far_ready():
		await get_tree().process_frame
	var p := w.player
	p.set_physics_process(false)
	var total: Array = []
	for id in OS.get_cmdline_user_args():
		if id.begins_with("--"):
			continue
		var pts: PackedVector3Array = s.layout.road(id)["points"]
		var times: Array = []
		var seg := 0
		var done := 0.0
		var a := Vector2(pts[0].x, pts[0].z)
		p.global_position = w.region.floor_at(a.x, a.y)
		for _i in 90:
			await get_tree().process_frame
		var missing := 0
		var draws := 0
		var last := Time.get_ticks_usec()
		while seg < pts.size() - 1:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			var dt := float(now - last) / 1000000.0
			last = now
			times.append(dt * 1000.0)
			if dt > 0.1:
				print("PERF HITCH %.0f ms at %s %s enc %s" % [dt * 1000.0, p.global_position.snapped(Vector3.ONE), s.stats, s._encounters_live.keys()])
			draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			a = Vector2(pts[seg].x, pts[seg].z)
			var b := Vector2(pts[seg + 1].x, pts[seg + 1].z)
			done += minf(dt, 0.1) * 6.0
			if done >= a.distance_to(b):
				done = 0.0
				seg += 1
				continue
			var q := a.move_toward(b, done)
			p.global_position = w.region.floor_at(q.x, q.y) + Vector3(0, 0.1, 0)
			p._yaw = atan2(b.x - a.x, b.y - a.y) + PI
			p.facing = atan2(b.x - a.x, b.y - a.y)
			if s.owns_world(q.x, q.y) and not s.tile_ready(p.global_position):
				missing += 1
		total.append_array(times)
		_report(id, times, "missing %d draws %d" % [missing, draws])
	_report("ALL", total, str(s.stats))
	get_tree().quit()


func _report(name_v: String, times: Array, extra: String) -> void:
	var t := times.duplicate()
	t.sort()
	if t.is_empty():
		return
	var over := t.filter(func(x: float) -> bool: return x > 33.0).size()
	print("PERF %s frames %d p50 %.1f p95 %.1f p99 %.1f max %.1f over33 %d %s" % [name_v, t.size(), t[t.size() / 2], t[int(t.size() * 0.95)], t[int(t.size() * 0.99)], t[-1], over, extra])
	print("PERF MEM %s static %.0f MB video %.0f MB nodes %d objects %d" % [name_v, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT)])
