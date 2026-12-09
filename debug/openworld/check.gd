extends Node
## Load r6 and report the open world: build times, structures, road grades, supported ground, bridges.
func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	var t0 := Time.get_ticks_msec()
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	print("BUILD_MS ", Time.get_ticks_msec() - t0)
	var s: OpenSurface = w.region.surface
	var t1 := Time.get_ticks_msec()
	while not s.far_ready():
		await get_tree().process_frame
	print("FAR_MS ", Time.get_ticks_msec() - t1, " base ", s.layout.base, " strip ", w.region.forest.position)
	for r in s.layout.roads:
		var pts: PackedVector3Array = r["points"]
		var length := 0.0
		var worst := 0.0
		var wet := 0.0
		var at := Vector2.ZERO
		var prev := Vector3.ZERO
		var first := true
		for i in pts.size() - 1:
			var a := Vector2(pts[i].x, pts[i].z)
			var b := Vector2(pts[i + 1].x, pts[i + 1].z)
			var n := int(ceil(a.distance_to(b) / 2.0))
			for k in n:
				var q := a.lerp(b, float(k) / n)
				var g := w.region.floor_at(q.x, q.y)
				if not first:
					var d := Vector2(g.x - prev.x, g.z - prev.z).length()
					length += d
					var grade := absf(g.y - prev.y) / maxf(d, 0.1)
					if grade > worst:
						worst = grade
						at = q
					if g.y < s.layout.water_y:
						wet += d
				prev = g
				first = false
		print("ROAD %s len %.0f worst_grade %.2f at %s wet %.0f" % [r["id"], length, worst, at.snapped(Vector2.ONE), wet])
	for br in s.layout.bridges:
		print("BRIDGE ", br)
	print("STATS ", s.stats)
	get_tree().quit()
