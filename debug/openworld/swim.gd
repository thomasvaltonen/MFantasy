extends Node
## Headless: start the game far out (as a loaded save would), then swim out of each kind of open water.
const SCALE := 4.0

func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = false
	GameState.spawn_random = false
	GameState.world.current_region = "r6"
	DataDB.openworld["encounters"] = {}
	var far := Vector2(510, -400)
	GameState.player_start_override = Vector3(far.x, 40.0, far.y)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	var s: OpenSurface = w.region.surface
	var p := w.player
	for _i in 200:
		await get_tree().physics_frame
	print("LOAD far start: height above ground %.2f" % (p.global_position.y - s.layout.height(p.global_position.x, p.global_position.z)))
	Engine.time_scale = SCALE
	Engine.physics_ticks_per_second = int(60 * SCALE)
	Engine.max_physics_steps_per_frame = 32
	var waters: Array = []
	for l in s.layout.data["lakes"]:
		waters.append(["lake", OpenLayout._v2(l["c"])])
	for r in s.layout.rivers:
		var pts: PackedVector2Array = r["points"]
		for k in [pts.size() / 4, pts.size() / 2, pts.size() * 3 / 4]:
			waters.append(["river", pts[k]])
	waters.append(["fen", OpenLayout._v2(s.layout.data["fen"]["c"])])
	for z in [-300.0, 70.0, 450.0]:
		waters.append(["sea", Vector2(s.layout.coast_x(z) + 25.0, z)])
	for case in waters:
		var from: Vector2 = case[1]
		# nearest dry ground, searched in rings
		var shore := Vector2.INF
		for ring in range(1, 80):
			for k in 32:
				var q: Vector2 = from + Vector2.from_angle(TAU * k / 32.0) * ring * 2.0
				if s.layout.height(q.x, q.y) > s.layout.water_y + 0.8:
					shore = q
					break
			if shore != Vector2.INF:
				break
		var depth := s.layout.water_y - s.layout.height(from.x, from.y)
		p.global_position = Vector3(from.x, maxf(s.layout.water_y, s.layout.height(from.x, from.y)) + 0.1, from.y)
		p.velocity = Vector3.ZERO
		s.ensure_ground(p.global_position)
		for _i in 40:
			await get_tree().physics_frame
		var swam := p.swimming
		var goal := shore + (shore - from).normalized() * 4.0
		var frames := 0
		Input.action_press("move_forward")
		while frames < 60 * 90:
			frames += 1
			await get_tree().physics_frame
			p.vitals.hp = p.vitals.max_hp
			p.vitals.stamina = p.vitals.max_stamina
			var here := Vector2(p.global_position.x, p.global_position.z)
			var dir := (goal - here).normalized()
			p._yaw = atan2(-dir.x, -dir.y)
			if here.distance_to(goal) < 2.0:
				break
		Input.action_release("move_forward")
		var end := Vector2(p.global_position.x, p.global_position.z)
		print("SWIM %s at %s depth %.1f swimming %s -> %s left %.1f m, above water %.2f" % [case[0], from.round(), depth, swam,
			"OUT" if p.global_position.y > s.layout.water_y - 0.1 and end.distance_to(goal) < 3.0 else "STUCK", end.distance_to(goal), p.global_position.y - s.layout.water_y])
	get_tree().quit()
