extends Node
## Developer tool: how fast and how visibly a tribe answers when it is roused. Prints, every 3 s, how many members move, their states and the nearest one's distance to the alarm spot.
## godot --headless --path . debug/runs/den_response.tscn -- <region> <tribe> [player_dist_from_leader] [seconds]

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rid: String = a[0] if a.size() > 0 else "r2"
	var gid: String = a[1] if a.size() > 1 else "g1"
	var pdist := float(a[2]) if a.size() > 2 else 25.0
	var secs := float(a[3]) if a.size() > 3 else 45.0
	GameState.new_world(4321)
	GameState.world.current_region = rid
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child(room)
	for _i in 90:
		await get_tree().physics_frame
	var reg: Region = room.region
	var watch: TribeWatch = reg._tribe_watches[gid]
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	var lp: Vector3 = watch.leader.global_position if watch.leader != null else watch.rooms[0]
	var spot := lp
	var best := lp
	for i in 24:
		var at: Vector3 = lp + Vector3(pdist, 0, 0).rotated(Vector3.UP, TAU * i / 24.0)
		var f := reg.floor_near(at.x, at.z, lp.y + 2.0)
		if f.y != -INF and absf(f.y - lp.y) < 3.0:
			best = f
			break
	player.global_position = best + Vector3(0, 0.3, 0)
	spot = best
	print("tribe %s reaction=%s members=%d leader=%s player=%s" % [gid, watch.reaction, watch.members.size(), str(lp), str(best)])
	var live: Array = watch.members.values().filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead)
	print("  before: ", _summary(live, spot))
	watch.mind.culprit_seen(spot, GameState.world.game_hours)
	watch._react()
	var t := 0.0
	while t < secs:
		for _i in 180:
			await get_tree().physics_frame
		t += 3.0
		var others := ""
		for k in reg._tribe_watches:
			others += " %s=%s" % [k, TribeMind.PHASE_NAMES[(reg._tribe_watches[k] as TribeWatch).mind.phase]]
		print("  t=%2.0f phase=%s %s |%s" % [t, TribeMind.PHASE_NAMES[watch.mind.phase], _summary(live, spot), others])
	get_tree().quit()


func _summary(live: Array, spot: Vector3) -> String:
	var moving := 0
	var states := {}
	var near := INF
	for o in live:
		var e := o as Enemy
		if not is_instance_valid(e) or e.is_dead:
			continue
		if Vector2(e.velocity.x, e.velocity.z).length() > 0.4:
			moving += 1
		var k: String = Enemy.S.keys()[e.state]
		states[k] = int(states.get(k, 0)) + 1
		near = minf(near, e.global_position.distance_to(spot))
	return "moving=%d/%d nearest=%.0fm states=%s" % [moving, live.size(), near, str(states)]
