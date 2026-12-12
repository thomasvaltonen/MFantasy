extends Node
## Pitkä kävelyajo kaatumisten toistamiseen (moottorin kaatumiset c0000005/c0000374): pelaaja kävelee oikeassa pelissä (fysiikka, navigointi, piirto, vihollisten tekoäly)
## ja alue vaihtuu säännöllisesti taustalämmityksineen. Aja IKKUNALLISENA (piirto mukana): godot --path . debug/runs/soak_run.tscn -- [sekunnit] [alueenvaihtoväli s] [siemen]
## Tuloste tiedostoon: user://logs/soak.log (tyhjennetään jokaisen rivin jälkeen). Jos prosessi kuolee, viimeinen rivi kertoo tilanteen.

var _w: World
var _player: Player
var _targets: Array = []
var _ti := 0
var _frames := 0
var _secs := 900.0
var _swap_s := 90.0
var _next_swap := 0.0
var _order: Array = []
var _oi := 0
var _swaps := 0
var _f: FileAccess
var _busy := false
var _last_pos := Vector3.ZERO


func _say(s: String) -> void:
	var line := "[%7.1f s] %s" % [float(_frames) / 60.0, s]
	print(line)
	if _f != null:
		_f.store_line(line)
		_f.flush()


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_secs = float(args[0]) if args.size() > 0 else 900.0
	_swap_s = float(args[1]) if args.size() > 1 else 90.0
	var seed_v := int(args[2]) if args.size() > 2 else 1
	DirAccess.make_dir_recursive_absolute("user://logs")
	_f = FileAccess.open("user://logs/soak.log", FileAccess.WRITE)
	GameState.new_world(seed_v)
	GameState.autosave_enabled = false
	_w = load("res://world/world.tscn").instantiate()
	add_child(_w)
	for _i in 10:
		await get_tree().physics_frame
	_player = get_tree().get_first_node_in_group("player")
	_player.immortal = true
	_order = DataDB.regions["regions"].keys()
	_order.sort()
	_oi = _order.find(GameState.world.current_region)
	_collect_targets()
	_purge_caches()
	_w._warm_neighbors()
	_next_swap = _swap_s
	Engine.max_fps = 0
	_say("alku alue %s, %d tavoitetta" % [GameState.world.current_region, _targets.size()])


## Poistaa muiden alueiden luolavälimuistit, jotta taustalämmitys generoi ne uudelleen kävelyn aikana (kaatumisten todennäköisin tilanne: ensimmäinen käynnistys uuden version jälkeen).
func _purge_caches() -> void:
	var cur := "region_" + GameState.world.current_region + "_"
	var dir := DirAccess.open("user://caves")
	if dir == null:
		return
	for fn in dir.get_files():
		if not fn.begins_with(cur):
			dir.remove(fn)


func _collect_targets() -> void:
	_targets.clear()
	_ti = 0
	var reg: Region = _w.region
	for a in reg.def["cave"].get("areas", []):
		var fp: Vector3 = reg.floor_at(float(a["center"][0]), float(a["center"][2]))
		if fp.y != -INF:
			_targets.append(fp)
	if _targets.is_empty():
		_targets.append(_player.global_position)


func _swap_region() -> void:
	_busy = true
	_oi = (_oi + 1) % _order.size()
	var target: String = _order[_oi]
	_say("alueenvaihto -> %s (vaihto %d)" % [target, _swaps + 1])
	var old := _w.region
	var d: Dictionary = DataDB.region_def(target)
	if _w._warm_thread != null and _w._warm_thread.is_alive() and not CaveWorld.is_cached(d["cave"], "region_" + target):
		while _w._warm_thread.is_alive():
			await get_tree().process_frame
	_w.remove_child(old)
	old.free()
	_w._enter_region(target, "")
	_swaps += 1
	for _i in 5:
		await get_tree().physics_frame
	_collect_targets()
	_purge_caches()
	_w._warm_neighbors()
	_busy = false


func _physics_process(_delta: float) -> void:
	if _player == null or _busy:
		return
	_frames += 1
	GameState.run.hunger = 100.0   # ei nälkäkuolemaa kesken ajon
	if _frames % 600 == 0:
		_say("alue %s paikka %s elossa vihollisia %d muisti %.0f Mt" % [GameState.world.current_region, str(_player.global_position), get_tree().get_nodes_in_group("enemies").size(), OS.get_static_memory_usage() / 1048576.0])
	if float(_frames) / 60.0 >= _secs:
		_say("VALMIS ilman kaatumista, alueenvaihtoja %d" % _swaps)
		get_tree().quit(0)
		return
	if float(_frames) / 60.0 >= _next_swap:
		_next_swap += _swap_s
		_swap_region()
		return
	if _frames % 180 == 0:
		if _player.global_position.distance_to(_last_pos) < 1.0:
			_ti += 1
		_last_pos = _player.global_position
	var map: RID = _w.region.get_world_3d().navigation_map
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
			Input.action_press("sprint")
		else:
			Input.action_release("sprint")
