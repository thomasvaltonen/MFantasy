extends Node
## Kehittäjätyökalu: r5:n tornin navigointisondi (lähin navpiste ramppien ja kehien pisteissä). Käyttö: godot --headless --path . debug/probes/nav_probe.tscn
func _ready() -> void:
	GameState.new_world(99)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build("r5", false)
	for _i in 20:
		await get_tree().physics_frame
	var map: RID = r.get_world_3d().navigation_map
	NavigationServer3D.map_force_update(map)
	await get_tree().physics_frame
	var start: Vector3 = NavigationServer3D.map_get_closest_point(map, r.spawn_point())
	var sdf: CaveSdf = (r.cave as CaveWorld).sdf
	var pts: Array = []
	for k in 2:
		for i in 25:
			var t := i / 24.0
			var rr := 15.0 if k == 0 else 11.0
			var a := PI * t + (0.0 if k == 0 else PI)
			var y := (9.0 + 10.0 * t) if k == 0 else (19.0 + 11.0 * t)
			var c := Vector3(cos(a) * rr, y, sin(a) * rr)
			var f := c
			while sdf.air(f) < 0.0 and f.y > c.y - 6.0:
				f.y -= 0.1
			var h := 0.0
			var g := f
			g.y += 0.15
			while sdf.air(g) < 0.0 and h < 8.0:
				g.y += 0.1
				h += 0.1
			f.y += 0.15
			pts.append(["R%d t=%.2f" % [k + 1, t], f])
	for xz in [Vector2(11, 0), Vector2(9, 0), Vector2(7, 0), Vector2(4, 0), Vector2(0, 0), Vector2(-5, 3), Vector2(-9, 0)]:
		var f2 := Vector3(xz.x, 30.0, xz.y)
		while sdf.air(f2) < 0.0 and f2.y > 18.0:
			f2.y -= 0.1
		f2.y += 0.15
		pts.append(["hall %s" % xz, f2])
	for zz in [-2.0, 0.0]:
		print("slice z=", zz)
		var yy := 32.0
		while yy >= 16.0:
			var row := "%4.0f " % yy
			var xx := -4.0
			while xx <= 16.0:
				row += "." if sdf.air(Vector3(xx, yy, zz)) < 0.0 else "#"
				xx += 0.5
			print("SL ", row)
			yy -= 0.5
	for p in pts:
		var q: Vector3 = NavigationServer3D.map_get_closest_point(map, p[1])
		var path := NavigationServer3D.map_get_path(map, start, p[1], true)
		var e: Vector3 = path[path.size() - 1] if path.size() > 0 else Vector3.INF
		print("%s floor %s navd %.1f reach %.1f nav %s" % [p[0], p[1].snapped(Vector3.ONE * 0.1), q.distance_to(p[1]), e.distance_to(p[1]), q.snapped(Vector3.ONE * 0.1)])
	get_tree().quit()
