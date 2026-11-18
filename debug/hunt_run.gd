extends Node
## Mittausajo: paikkamerkkipelaaja kävelee aloitusalueella normaalisti (käy saleissa, välillä juoksee) ja raportoi takaa-ajot.
## Käyttö: godot --headless --path . debug/hunt_run.tscn -- [sekunnit] [siemen]

var _player: Player
var _region: Region
var _targets: Array = []
var _ti := 0
var _secs := 600.0
var _frames := 0
var _stats := {"hits": 0, "enemies": 0}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_secs = float(args[0]) if args.size() > 0 else 600.0
	var seed_v := int(args[1]) if args.size() > 1 else 1
	GameState.new_world(seed_v)
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _i in 10:
		await get_tree().physics_frame
	_player = get_tree().get_first_node_in_group("player")
	_region = w.region
	for a in _region.def["cave"]["areas"]:
		_targets.append(Vector3(a["center"][0], 0.0, a["center"][2]))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	for i in range(_targets.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t: Vector3 = _targets[i]
		_targets[i] = _targets[j]
		_targets[j] = t
	_stats["enemies"] = get_tree().get_nodes_in_group("enemies").size()
	HuntLog.enabled = true
	HuntLog.reset()
	Events.took_damage.connect(func(_t: String, _a: float) -> void: _stats["hits"] += 1)
	Engine.max_fps = 0
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	_frames += 1
	_player.vitals.hp = _player.vitals.max_hp   # mitataan käytöstä: pelaaja ei kuole
	_player.vitals.stamina = _player.vitals.max_stamina
	var map: RID = _region.get_world_3d().navigation_map
	var goal: Vector3 = _targets[_ti % _targets.size()]
	var path := NavigationServer3D.map_get_path(map, _player.global_position, NavigationServer3D.map_get_closest_point(map, goal), true)
	var dir := Vector3.ZERO
	for p in path:
		if (p as Vector3).distance_to(_player.global_position) > 1.2:
			dir = (p as Vector3) - _player.global_position
			break
	dir.y = 0.0
	if dir == Vector3.ZERO or _player.global_position.distance_to(NavigationServer3D.map_get_closest_point(map, goal)) < 3.0:
		_ti += 1
		Input.action_release("move_forward")
	else:
		_player._yaw = atan2(-dir.x, -dir.z)
		Input.action_press("move_forward")
		if (_frames / 600) % 5 == 0:
			Input.action_press("sprint")   # välillä juoksua (noin viidennes ajasta)
		else:
			Input.action_release("sprint")
	if float(_frames) / 60.0 >= _secs:
		_report()


func _report() -> void:
	set_physics_process(false)
	Input.action_release("move_forward")
	Input.action_release("sprint")
	var s := HuntLog.summary()
	print("=== TAKAA-AJOMITTAUS (%.0f s, aloitusalue) ===" % _secs)
	print("vihollisia alueella: %d" % int(_stats["enemies"]))
	print("huomasi pelaajan: %d" % int(s["noticed"]))
	print("lähti perään: %d (jaksoja %d)" % [int(s["chased"]), int(s["episodes"])])
	print("kesto mediaani %.1f s, pisin %.1f s" % [float(s["dur_median"]), float(s["dur_max"])])
	print("päättymissyyt: %s" % str(s["ends"]))
	print("jaksot läsnäolon syyn mukaan: %s" % str(s["by_reason"]))
	print("osumia pelaajaan: %d" % int(_stats["hits"]))
	get_tree().quit(0)
