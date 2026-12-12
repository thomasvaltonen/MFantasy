extends Node
## Performance walk (windowed): visits every chamber of a region, looks four ways and records frame time and draw statistics, then switches single
## features off at the slowest views to see what each costs. Usage: godot --path . debug/runs/fps_walk.tscn -- [region] [shots dir]
## Environment: FPS_AB=0 skips the feature tests; FPS_SCALE=0.75 renders 3D at that scale; FPS_HALLS=3,10 visits only those chambers;
## FPS_PAIR=1 measures every view with the directional light on and off back to back.

const SETTLE_S := 0.8
const MEASURE_S := 1.2

var w: World
var pl: Player
var reg: Region
var shots := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0] if args.size() > 0 else "r1"
	shots = args[1] if args.size() > 1 else ""
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Intro.prologue_enabled = false
	GameState.new_world(7)
	GameState.intro_pending = false
	GameState.autosave_enabled = false
	if id != "r1":
		GameState.world.current_region = id
	w = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(12.0).timeout
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if OS.get_environment("FPS_SCALE") != "":
		get_viewport().scaling_3d_scale = float(OS.get_environment("FPS_SCALE"))
	pl = w.player
	reg = w.region
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	print("WALK window=", DisplayServer.window_get_size(), " enemies=", get_tree().get_nodes_in_group("enemies").size())
	var rows: Array = []
	var halls: Array = DataDB.region_def(id)["cave"]["halls"]
	var only := OS.get_environment("FPS_HALLS").split(",", false)
	for i in halls.size():
		if not only.is_empty() and not only.has(str(i)):
			continue
		var c: Array = halls[i]["center"]
		var g := reg.floor_near(float(c[0]), float(c[2]), float(c[1]))
		if g.y == -INF:
			print("WALK hall ", i, " no floor")
			continue
		for k in 4:
			var m: Dictionary = await _measure(g + Vector3(0, 0.3, 0), TAU * k / 4.0, MEASURE_S)
			m["hall"] = i
			m["dir"] = k
			m["pos"] = g
			rows.append(m)
			_print("hall %2d dir %d" % [i, k], m)
	rows.sort_custom(func(a, b) -> bool: return float(a["ms"]) > float(b["ms"]))
	if OS.get_environment("FPS_PAIR") != "":
		await _pairs(rows)
		get_tree().quit()
		return
	var total := 0.0
	for r in rows:
		total += float(r["ms"])
	print("WALK average_ms=", snappedf(total / rows.size(), 0.1), " average_fps=", snappedf(1000.0 * rows.size() / total, 0.1))
	for n in mini(6, rows.size()):
		_print("SLOWEST hall %2d dir %d" % [rows[n]["hall"], rows[n]["dir"]], rows[n])
		if shots != "" and n < 3:
			await _measure(rows[n]["pos"] + Vector3(0, 0.3, 0), TAU * int(rows[n]["dir"]) / 4.0, 0.2)
			DirAccess.make_dir_recursive_absolute(str("%s/slow_%d.png" % [shots, n]).get_base_dir())   # output folders under debug/output are created on demand
			get_viewport().get_texture().get_image().save_png("%s/slow_%d.png" % [shots, n])
	if OS.get_environment("FPS_AB") != "0":
		var used := {}
		var tested := 0
		for r in rows:
			if tested >= 3 or used.has(r["hall"]):
				continue
			used[r["hall"]] = true
			tested += 1
			await _features(r)
	get_tree().quit()


func _print(label: String, m: Dictionary) -> void:
	print("WALK %s fps=%.1f ms=%.1f worst=%.1f gpu=%.1f cpu_render=%.1f process=%.1f physics=%.1f draws=%d tris=%d objects=%d level=%.2f" % [label,
		1000.0 / float(m["ms"]), m["ms"], m["worst"], m["gpu"], m["cpu"], m["process"], m["physics"], m["draws"], m["tris"], m["objects"], m["level"]])


func _measure(pos: Vector3, yaw: float, seconds: float) -> Dictionary:
	pl.global_position = pos
	pl.velocity = Vector3.ZERO
	pl._yaw = yaw
	pl.facing = yaw
	pl._pitch = 0.0
	pl.air = 1.0
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < SETTLE_S * 1000.0:
		pl.vitals.hp = pl.vitals.max_hp
		await get_tree().process_frame
	var rid := get_viewport().get_viewport_rid()
	var n := 0
	var gpu := 0.0
	var cpu := 0.0
	var worst := 0.0
	var proc := 0.0
	var phys := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < seconds * 1000000.0:
		pl.vitals.hp = pl.vitals.max_hp
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid)
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	var budget := get_tree().root.find_children("*", "TriangleBudget", true, false)
	return {"ms": (last - t0) / 1000.0 / n, "worst": worst, "gpu": gpu / n, "cpu": cpu / n, "process": proc / n, "physics": phys / n,
		"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"tris": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"objects": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		"level": (budget[0] as TriangleBudget).level if not budget.is_empty() else -1.0}


## Directional light on and off at every view, back to back, so that throttling affects both alike.
func _pairs(rows: Array) -> void:
	var suns := get_tree().root.find_children("*", "DirectionalLight3D", true, false)
	var sum := {true: [0.0, 0.0, 0.0, 0.0], false: [0.0, 0.0, 0.0, 0.0]}
	for r in rows:
		for on in [true, false]:
			for l in suns:
				l.visible = on
			var m: Dictionary = await _measure(r["pos"] + Vector3(0, 0.3, 0), TAU * int(r["dir"]) / 4.0, 0.8)
			var t: Array = sum[on]
			t[0] += float(m["ms"])
			t[1] += float(m["gpu"])
			t[2] += float(m["draws"])
			t[3] += float(m["level"])
	for on in sum:
		var t: Array = sum[on]
		var n := float(rows.size())
		print("WALK PAIR light=", on, " fps=", snappedf(1000.0 * n / t[0], 0.1), " gpu_ms=", snappedf(t[1] / n, 0.1), " draws=", int(t[2] / n), " detail_level=", snappedf(t[3] / n, 0.01))


## Each feature off on its own at one slow view; "base" is measured first and last.
func _features(r: Dictionary) -> void:
	var pos: Vector3 = r["pos"] + Vector3(0, 0.3, 0)
	var yaw := TAU * int(r["dir"]) / 4.0
	var env := reg.env
	var vp := get_viewport()
	var suns := get_tree().root.find_children("*", "DirectionalLight3D", true, false)
	var omnis := get_tree().root.find_children("*", "OmniLight3D", true, false)
	var scale := vp.scaling_3d_scale
	var tests := {
		"base": [func() -> void: pass, func() -> void: pass],
		"ssao_off": [func() -> void: env.ssao_enabled = false, func() -> void: env.ssao_enabled = true],
		"glow_off": [func() -> void: env.glow_enabled = false, func() -> void: env.glow_enabled = true],
		"fog_off": [func() -> void: env.fog_enabled = false, func() -> void: env.fog_enabled = true],
		"moon_shadow_off": [func() -> void: for s in suns: s.shadow_enabled = false,
			func() -> void: for s in suns: s.shadow_enabled = true],
		"moon_off": [func() -> void: for s in suns: s.visible = false, func() -> void: for s in suns: s.visible = true],
		"omni_off": [func() -> void: for l in omnis: l.visible = false, func() -> void: for l in omnis: l.visible = true],
		"enemies_off": [func() -> void: _enemies(false), func() -> void: _enemies(true)],
		"enemies_hidden": [func() -> void: _enemy_parts(false, true), func() -> void: _enemy_parts(true, true)],
		"enemies_frozen": [func() -> void: _enemy_parts(true, false), func() -> void: _enemy_parts(true, true)],
		"scale_75": [func() -> void: vp.scaling_3d_scale = 0.75, func() -> void: vp.scaling_3d_scale = scale],
		"scale_50": [func() -> void: vp.scaling_3d_scale = 0.5, func() -> void: vp.scaling_3d_scale = scale],
		"omni_shadow_off": [func() -> void: _omni_shadows(false), func() -> void: _omni_shadows(true)],
		"lights_far_off": [func() -> void: _far_lights(omnis, pos, false), func() -> void: _far_lights(omnis, pos, true)],
		"water_off": [func() -> void: _meshes("Water", false), func() -> void: _meshes("Water", true)],
		"base_again": [func() -> void: pass, func() -> void: pass],
	}
	for k in tests:
		var b: Dictionary = await _measure(pos, yaw, MEASURE_S)
		(tests[k][0] as Callable).call()
		var m: Dictionary = await _measure(pos, yaw, MEASURE_S)
		_print("AB hall %d %s (base gpu %.1f)" % [r["hall"], k, b["gpu"]], m)
		(tests[k][1] as Callable).call()


func _enemies(on: bool) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var n := e as Enemy
		n.visible = on
		n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


var _saved_shadow: Array[OmniLight3D] = []


func _omni_shadows(on: bool) -> void:
	if on:
		reg._shadow_lights = _saved_shadow
		return
	_saved_shadow = reg._shadow_lights
	var none: Array[OmniLight3D] = []
	reg._shadow_lights = none
	for l in _saved_shadow:
		l.shadow_enabled = false


## Lights whose centre is more than 25 m from the player.
func _far_lights(omnis: Array, pos: Vector3, on: bool) -> void:
	for l in omnis:
		if (l as OmniLight3D).global_position.distance_to(pos) > 25.0:
			(l as OmniLight3D).visible = on


func _meshes(part: String, on: bool) -> void:
	for n in get_tree().root.find_children("*%s*" % part, "MeshInstance3D", true, false):
		(n as MeshInstance3D).visible = on
	var lit := 0
	for l in get_tree().root.find_children("*", "OmniLight3D", true, false):
		lit += int((l as OmniLight3D).is_visible_in_tree())
	if not on:
		print("WALK visible omni lights ", lit)


func _enemy_parts(shown: bool, running: bool) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var n := e as Enemy
		n.visible = shown
		n.process_mode = Node.PROCESS_MODE_INHERIT if running else Node.PROCESS_MODE_DISABLED
