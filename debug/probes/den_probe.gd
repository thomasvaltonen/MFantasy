extends Node
## Pesän reaktion jäljitys (r1 n1, hautakumpu): pelaaja tuodaan pesän lähelle, yksi asukas huomaa pelaajan, ja asukkaiden tila kirjataan 1 s välein.
## Käyttö: godot --headless --path . debug/probes/den_probe.tscn -- <near|far|crypt|raise> [siemen]

var _player: Player
var _t := 0.0
var _next := 0.0
var _nest := "n1"
var _center := Vector3.ZERO
var _den: DenBarrow
var _mode := "near"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_mode = args[0] if args.size() > 0 else "near"
	var seed_v := int(args[1]) if args.size() > 1 else 1
	GameState.new_world(seed_v)
	GameState.autosave_enabled = false
	GameState.world.nest("r1", _nest)["leader_alive"] = true
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	for _k in 3000:
		if not get_tree().get_nodes_in_group("nests").filter(func(n: Node) -> bool: return n is DenBarrow).is_empty():
			break
		await get_tree().physics_frame
	for _i in 60:
		await get_tree().physics_frame
	_player = get_tree().get_first_node_in_group("player")
	_player.immortal = true
	for n in get_tree().get_nodes_in_group("nests"):
		if n is DenBarrow:
			_den = n
	_center = _den.global_position
	var rs := _residents()
	print("ASUKKAITA ", rs.size(), " pesä ", _center, " kammio ", _den.leader_home())
	var target: Enemy = null
	for e in rs:
		if not e.is_guard and not e.is_leader:
			target = e
			break
	var at := Vector3.INF
	match _mode:
		"near", "raise":
			at = NavigationServer3D.map_get_closest_point(w.region.get_world_3d().navigation_map, _center + Vector3(2.0, 0.5, -2.0))
		"far":
			at = w.region.floor_at(36.0, 2.0)   # naapurisali H
		"crypt":
			at = _den.leader_home() + Vector3(1.5, 0, 1.5)
			at = w.region.floor_near(at.x, at.z, at.y + 1.5)
	_player.global_position = at + Vector3(0, 0.5, 0)
	if _mode == "far":
		target.global_position = w.region.floor_at(33.0, 3.0) + Vector3(0, 0.3, 0)   # partioija naapurisalissa
	print("PELAAJA ", _player.global_position, " kohde ", target.monster_id)
	await get_tree().physics_frame
	HuntLog.enabled = true
	HuntLog.reset()
	target.sleeping = false
	target._find_player()
	if _mode != "crypt":
		target._notice()
	if _mode == "raise":
		await get_tree().create_timer(1.0).timeout
		for e in _residents():
			if not e.is_guard and not e.is_leader:
				e.take_hit(9999.0, _player.global_position, 0.0, true, false, false, _player)
				print("TAPETTU ", e.monster_id)
				break
	set_physics_process(true)


func _residents() -> Array:
	var out: Array = []
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e != null and e.nest_id == _nest and not e.is_dead:
			out.append(e)
	return out


func _physics_process(delta: float) -> void:
	if _player == null:
		return
	_t += delta
	if _t < _next:
		return
	_next += 1.0
	var line := "t=%2.0f full=%s roused=%.0f | " % [_t, str(_den._full), _den._roused_t]
	for e in _residents():
		var tag := "L" if e.is_leader else ("G" if e.is_guard else "r")
		line += "%s:%s %s d%.0f " % [tag, e.monster_id.substr(0, 5), Enemy.S.keys()[e.state].substr(0, 4), e.global_position.distance_to(_player.global_position)]
	if _mode == "raise":
		var rising: Array = []
		for g in _den._graves:
			rising.append(snappedf(float(g["rising"]), 0.1))
		line += " haudat " + str(rising)
	print(line)
	if int(_t) % 4 == 0:
		for e in _residents():
			if e.state == Enemy.S.CHASE and e.global_position.distance_to(_player.global_position) > 9.0:
				var path: PackedVector3Array = e.nav.get_current_navigation_path() if e.nav != null else PackedVector3Array()
				print("   KAUKANA ", e.monster_id, " ", e.global_position.snapped(Vector3(0.1, 0.1, 0.1)), " polku ", path.size(), " ", (path[path.size() - 1] if path.size() > 0 else Vector3.ZERO).snapped(Vector3(0.1, 0.1, 0.1)), " nav_path ", e._nav_path.size(), " seen ", e._seen_now)
	if _t > (20.0 if _mode == "raise" else 14.0):
		for ep in HuntLog.episodes:
			var inst: Object = instance_from_id(int(ep["id"]))
			print("JAHTI ", (inst as Enemy).monster_id if is_instance_valid(inst) else "?", " ", ep["reason"], " kesto ", snappedf(float(ep["dur"]), 0.1), " loppu ", ep["end"])
		get_tree().quit()
