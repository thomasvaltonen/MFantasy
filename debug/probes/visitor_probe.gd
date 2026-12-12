extends Node
## Who comes into given rooms while the player waits at the start (docs/plans/ecology/suunnitelma_ekosysteemi.md; user 6.12.2026: the start room calm).
## Use: godot --headless --fixed-fps 60 --path . debug/probes/visitor_probe.tscn -- <region> <secs> <space,space,...> [seed]
## Prints one line per creature entering a room (time, room, species, id, state) and a count per room at the end.

var _rooms: Dictionary = {}   # space -> [centre, radius]
var _inside: Dictionary = {}
var _count: Dictionary = {}
var _t := 0.0
var _secs := 600.0
var _player: Player


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var region_id: String = args[0] if args.size() > 0 else "r1"
	_secs = float(args[1]) if args.size() > 1 else 600.0
	var spaces: PackedStringArray = (args[2] if args.size() > 2 else "A").split(",")
	var seed_v := int(args[3]) if args.size() > 3 else 1
	Intro.prologue_enabled = false
	Instinct.enabled = false
	GameState.new_world(seed_v)
	GameState.intro_pending = false
	GameState.autosave_enabled = false
	if region_id != "r1":
		GameState.world.current_region = region_id
	var world: Node = load("res://world/world.tscn").instantiate()
	add_child(world)
	while world.get("region") == null:
		await get_tree().physics_frame
	var reg: Region = world.region
	if not Events.enemy_died.is_connected(reg._on_enemy_died):
		await reg.build_finished
	_player = get_tree().get_first_node_in_group("player")
	_player.immortal = true
	for k in spaces:
		var h: Array = reg.def["spaces"][k]["hall"]
		_rooms[k] = [Vector2(float(h[0]), float(h[2])), maxf(float(h[3]), float(h[4])) + 1.0]
		_count[k] = 0
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _rooms.is_empty():
		return
	_t += delta
	_player.velocity = Vector3.ZERO
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null or e.is_dead:
			continue
		var p := Vector2(e.global_position.x, e.global_position.z)
		for k in _rooms:
			var key := "%d:%s" % [e.get_instance_id(), k]
			var inside := p.distance_to(_rooms[k][0]) < float(_rooms[k][1])
			if inside and not _inside.get(key, false):
				_count[k] = int(_count[k]) + 1
				print("VISIT %.0f s %s %s %s state=%d" % [_t, k, e.monster_id, (e.wander_id if e.wander_id != "" else e.nest_id), e.state])
			_inside[key] = inside
	if _t >= _secs:
		print("VISITS ", JSON.stringify(_count))
		get_tree().quit()

