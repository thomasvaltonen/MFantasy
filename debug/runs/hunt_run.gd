extends Node
## Mittausajo: paikkamerkkipelaaja kävelee aloitusalueella normaalisti (käy saleissa, välillä juoksee) ja raportoi takaa-ajot.
## Käyttö: godot --headless --path . debug/runs/hunt_run.tscn -- [sekunnit] [siemen]

var _player: Player
var _region: Region
var _targets: Array = []
var _ti := 0
var _last_pos := Vector3.ZERO
var _skips := 0
var _stuck_here := 0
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
	var g := 0   # the world builds over several frames now: wait for the region to finish (as debug/runs/playthrough_run.gd does)
	while (w.region == null or w.player == null or w._traveling or not Events.enemy_died.is_connected(w.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	for _i in 10:
		await get_tree().physics_frame
	_player = get_tree().get_first_node_in_group("player")
	_player.immortal = true   # mitataan käytöstä: pelaaja ei kuole (vartijan isku tappoi botin ja se jäi paikoilleen = jumi)
	_region = w.region
	for a in _region.def["cave"]["areas"]:
		var fp: Vector3 = _region.floor_at(float(a["center"][0]), float(a["center"][2]))   # tavoite salin todelliselle lattialle (y = 0 olisi toinen kerros)
		_targets.append(fp if fp.y != -INF else Vector3(a["center"][0], 0.0, a["center"][2]))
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
	Events.player_died.connect(func(c: String) -> void: print("KUOLI syy: ", c, " paikka ", _player.global_position))
	Events.took_damage.connect(func(_t: String, a: float) -> void: _stats["damage"] = float(_stats.get("damage", 0.0)) + a)
	Engine.max_fps = 0
	var m0: RID = _region.get_world_3d().navigation_map
	var pth := NavigationServer3D.map_get_path(m0, _player.global_position, NavigationServer3D.map_get_closest_point(m0, _targets[0]), true)
	print("POLKU ", _player.global_position, " -> ", _targets[0], " pisteitä ", pth.size(), " ", pth.slice(0, 6))
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	_frames += 1
	# jumivalvonta (mittausavustus): jos paikka ei vaihdu 3 s aikana, bottia siirretään 5 m reittiä pitkin eteenpäin (ryömintäkäytävien ja jyrkkien kohtien yli)
	if _frames % 180 == 0:
		if _player.global_position.distance_to(_last_pos) < 1.0:
			_skips += 1
			if _skips <= 6:
				if false: print("JUMI ", _player.global_position, " tila ", _player.state, " lattialla ", _player.is_on_floor(), " v ", _player.velocity, " lepo ", _player.resting, " kohde ", _targets[_ti % _targets.size()])
			_stuck_here += 1
			if _stuck_here >= 2:
				_ti += 1   # sama tavoite jumittaa: siirrytään seuraavaan (tavoite voi olla saavuttamattomassa kohdassa)
				_stuck_here = 0
			var m1: RID = _region.get_world_3d().navigation_map
			var pp := NavigationServer3D.map_get_path(m1, _player.global_position, NavigationServer3D.map_get_closest_point(m1, _targets[_ti % _targets.size()]), true)
			var acc := 0.0
			var prev := _player.global_position
			for q in pp:
				acc += (q as Vector3).distance_to(prev)
				prev = q
				if acc >= 5.0:
					_player.global_position = (q as Vector3) + Vector3(0, 0.3, 0)
					break
		else:
			_stuck_here = 0
		_last_pos = _player.global_position
	var map: RID = _region.get_world_3d().navigation_map
	var goal: Vector3 = _targets[_ti % _targets.size()]
	var path := NavigationServer3D.map_get_path(map, _player.global_position, NavigationServer3D.map_get_closest_point(map, goal), true)
	var dir := Vector3.ZERO
	for p in path:
		if (p as Vector3).distance_to(_player.global_position) > 1.2:
			dir = (p as Vector3) - _player.global_position
			break
	dir.y = 0.0
	if dir == Vector3.ZERO or _player.global_position.distance_to(NavigationServer3D.map_get_closest_point(map, goal)) < 5.0:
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
	print("vihollisia alueella: %d, saleja käyty läpi: %d, jumisiirtoja %d, pelaaja %s, tavoite %s" % [int(_stats["enemies"]), _ti, _skips, str(_player.global_position), str(_targets[_ti % _targets.size()])])
	for i in _player.get_slide_collision_count():
		var cc := _player.get_slide_collision(i)
		print("TÖRMÄYS ", cc.get_collider(), " ", cc.get_position(), " ", cc.get_normal())
	print("huomasi pelaajan: %d" % int(s["noticed"]))
	print("lähti perään: %d (jaksoja %d)" % [int(s["chased"]), int(s["episodes"])])
	print("kesto mediaani %.1f s, pisin %.1f s" % [float(s["dur_median"]), float(s["dur_max"])])
	print("jahdin aika %.0f s, josta jumissa/paikallaan vaikka reitti on: %.1f s = %.1f %%" % [float(s["chase_s"]), float(s["stuck_s"]), 100.0 * float(s["stuck_share"])])
	var ms: Dictionary = HuntLog.move_s
	var ss: Dictionary = HuntLog.spin_s
	var tot_m := 0.0
	var tot_s := 0.0
	for k in ms:
		tot_m += float(ms[k])
		tot_s += float(ss.get(k, 0.0))
		print("  pyöriminen tilassa %s: %.1f s / %.0f s liikettä = %.1f %%" % [k, float(ss.get(k, 0.0)), float(ms[k]), 100.0 * float(ss.get(k, 0.0)) / maxf(float(ms[k]), 0.001)])
	print("PYÖRIMINEN yhteensä: %.1f s / %.0f s liikettä = %.1f %%, jumivalvonnan siirtoja %d" % [tot_s, tot_m, 100.0 * tot_s / maxf(tot_m, 0.001), HuntLog.unstuck_n])
	var ranked: Array = HuntLog.spin_by_enemy.values()
	ranked.sort_custom(func(x, y): return float(x["s"]) > float(y["s"]))
	for k in mini(ranked.size(), 12):
		var r: Dictionary = ranked[k]
		print("  PYÖRIJÄ %s pesä %s syy %s: %.0f s, paikka %s, syyt %s" % [r["species"], r["nest"], r["reason"], r["s"], (r["pos"] as Vector3).snapped(Vector3.ONE * 0.1), str(r["causes"])])
	for k in HuntLog.spin_causes:
		print("  syy %s: %.1f s" % [k, float(HuntLog.spin_causes[k])])
	print("päättymissyyt: %s" % str(s["ends"]))
	print("jaksot läsnäolon syyn mukaan: %s" % str(s["by_reason"]))
	print("vahinkoa yhteensä: %.0f" % float(_stats.get("damage", 0.0)))
	print("osumia pelaajaan: %d" % int(_stats["hits"]))
	get_tree().quit(0)
