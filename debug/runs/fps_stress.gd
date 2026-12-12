extends Node
## Performance stress test (windowed, fullscreen) for one region: (1) every chamber and settlement area seen in four directions,
## (2) the most crowded places with every creature around alerted and attacking, camera turning. Target 60 fps = 16.7 ms.
## STRESS_CAP=1 holds the game to 60 fps and counts frames that arrive late (over 18.5 ms), which is what a player would notice.
## Usage: godot --path . debug/runs/fps_stress.tscn -- <region> [shots dir]   (use a separate APPDATA so no real world is touched)

var budget_ms := 16.7
const SWARM_RADIUS := 40.0
const SWARM_PLACES := 5
const SWARM_S := 8.0

var w: World
var pl: Player
var reg: Region
var shots := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0] if args.size() > 0 else "r1"
	shots = args[1] if args.size() > 1 else ""
	Intro.prologue_enabled = false
	Instinct.enabled = false
	RunState.start_form = "goblin_weak"
	GameState.new_world(7)
	GameState.intro_pending = false
	GameState.autosave_enabled = false
	GameState.saving_enabled = false
	if id != "r1":
		GameState.world.current_region = id
	w = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(15.0).timeout
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	if OS.get_environment("STRESS_CAP") != "":
		Engine.max_fps = 60
		budget_ms = 18.5
	pl = w.player
	reg = w.region
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await get_tree().create_timer(3.0).timeout
	print("STRESS ", id, " window=", DisplayServer.window_get_size(), " enemies=", get_tree().get_nodes_in_group("enemies").size())

	var places: Array = []
	var cave: Dictionary = DataDB.region_def(id)["cave"]
	for key in ["halls", "areas"]:
		var list: Array = cave.get(key, [])
		for i in list.size():
			var c: Array = list[i]["center"]
			var x := float(c[0])
			var z := float(c[c.size() - 1])
			var g := reg.floor_near(x, z, float(c[1]) if c.size() > 2 else 0.0)
			if g.y == -INF or places.any(func(p) -> bool: return (p["pos"] as Vector3).distance_to(g) < 6.0):
				continue
			places.append({"name": "%s%d" % [key.left(1), i], "pos": g})

	var rows: Array = []
	for p in places:
		for k in 4:
			var m: Dictionary = await _measure(p["pos"], TAU * k / 4.0, 0.35, 0.7, 0.0)
			m["name"] = "%s/%d" % [p["name"], k]
			m["pos"] = p["pos"]
			m["yaw"] = TAU * k / 4.0
			rows.append(m)
	_summary("static", rows)
	rows.sort_custom(func(a, b) -> bool: return float(a["ms"]) > float(b["ms"]))
	for n in mini(5, rows.size()):
		# re-measure the slowest views longer, so one hiccup does not decide
		var m: Dictionary = await _measure(rows[n]["pos"], rows[n]["yaw"], 1.0, 3.0, 0.0)
		_print("slowview " + str(rows[n]["name"]), m)
		if shots != "" and n < 2:
			DirAccess.make_dir_recursive_absolute(str("%s/%s_view%d.png" % [shots, id, n]).get_base_dir())   # output folders under debug/output are created on demand
			get_viewport().get_texture().get_image().save_png("%s/%s_view%d.png" % [shots, id, n])

	# crowded places: most creatures within reach, giants counted heavier
	for p in places:
		var score := 0.0
		for e in _near(p["pos"], SWARM_RADIUS):
			score += 4.0 if e.is_giant else 1.0
		p["score"] = score
	places.sort_custom(func(a, b) -> bool: return float(a["score"]) > float(b["score"]))
	var chosen: Array = []
	for p in places:
		if chosen.size() >= SWARM_PLACES or float(p["score"]) <= 0.0:
			break
		if chosen.all(func(q) -> bool: return (q["pos"] as Vector3).distance_to(p["pos"]) > 25.0):
			chosen.append(p)
	pl.vitals.max_hp = 1000000000.0
	var fights: Array = []
	for n in chosen.size():
		var p: Dictionary = chosen[n]
		pl.global_position = (p["pos"] as Vector3) + Vector3(0, 0.3, 0)
		await get_tree().create_timer(1.0).timeout
		var around := _near(p["pos"], SWARM_RADIUS)
		_alert(around)
		await get_tree().create_timer(2.0).timeout
		var m: Dictionary = await _measure(p["pos"], 0.0, 0.2, SWARM_S, TAU / SWARM_S, around)
		m["name"] = p["name"]
		fights.append(m)
		_print("fight %s creatures=%d" % [p["name"], around.size()], m)
		if shots != "":
			DirAccess.make_dir_recursive_absolute(str("%s/%s_fight%d.png" % [shots, id, n]).get_base_dir())   # output folders under debug/output are created on demand
			get_viewport().get_texture().get_image().save_png("%s/%s_fight%d.png" % [shots, id, n])
	if not fights.is_empty():
		_summary("fight", fights)
	get_tree().quit()


func _near(pos: Vector3, radius: float) -> Array:
	var out: Array = []
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and e.global_position.distance_to(pos) <= radius:
			out.append(e)
	return out


func _alert(list: Array) -> void:
	for e in list:
		if not is_instance_valid(e) or e.is_dead:
			continue
		e.dormant = false
		e.sleeping = false
		e.provoked = true
		e._lost_t = 0.0
		e._chase_t = 0.0
		if not e.is_aware_of_player():
			e.state = Enemy.S.CHASE
		e.roar()


func _measure(pos: Vector3, yaw: float, settle: float, seconds: float, turn: float, keep_alert: Array = []) -> Dictionary:
	pl.global_position = pos + Vector3(0, 0.3, 0)
	pl.velocity = Vector3.ZERO
	pl._yaw = yaw
	pl.facing = yaw
	pl._pitch = 0.0
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < settle * 1000.0:
		_keep_alive()
		await get_tree().process_frame
	var rid := get_viewport().get_viewport_rid()
	var times: Array[float] = []
	var gpu := 0.0
	var proc := 0.0
	var phys := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	var next_alert := t0
	while Time.get_ticks_usec() - t0 < seconds * 1000000.0:
		_keep_alive()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		pl._yaw += turn * (now - last) / 1000000.0
		last = now
		if not keep_alert.is_empty() and now > next_alert:
			next_alert = now + 1000000
			_alert(keep_alert)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var sum := 0.0
	var over := 0
	for x in times:
		sum += x
		over += int(x > budget_ms)
	times.sort()
	var n := times.size()
	return {"ms": sum / n, "p99": times[mini(n - 1, int(n * 0.99))], "worst": times[n - 1], "over": 100.0 * over / n,
		"gpu": gpu / n, "process": proc / n, "physics": phys / n,
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"tris": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}


func _keep_alive() -> void:
	pl.vitals.hp = pl.vitals.max_hp
	pl.air = 1.0


func _print(label: String, m: Dictionary) -> void:
	print("STRESS %s fps=%.0f ms=%.1f p99=%.1f worst=%.1f over=%.0f%% gpu=%.1f process=%.1f physics=%.1f draws=%d tris=%d" % [label,
		1000.0 / m["ms"], m["ms"], m["p99"], m["worst"], m["over"], m["gpu"], m["process"], m["physics"], m["draws"], m["tris"]])


func _summary(label: String, rows: Array) -> void:
	var sum := 0.0
	var worst_ms := 0.0
	var slow := 0
	var late := 0.0
	for r in rows:
		late += float(r["over"])
		sum += float(r["ms"])
		worst_ms = maxf(worst_ms, float(r["ms"]))
		slow += int(float(r["ms"]) > budget_ms)
	print("STRESS SUMMARY %s n=%d avg_fps=%.0f lowest_fps=%.0f below60=%d late_frames=%.2f%%" % [label, rows.size(), 1000.0 * rows.size() / sum, 1000.0 / worst_ms, slow, late / rows.size()])
