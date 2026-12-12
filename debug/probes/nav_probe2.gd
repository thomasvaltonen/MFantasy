extends Node
## Kehittäjätyökalu: navigointisondi mielivaltaisille pisteille. Käyttö: godot --headless --path . debug/probes/nav_probe2.tscn -- r2 x,y,z x,y,z ...
## Jokaiselle pisteelle haetaan lattia pisteestä alaspäin (ilmaa kunnes kiveä) ja tulostetaan lähin navpiste sekä reitin pään etäisyys lähtöpisteestä.
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.new_world(99)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(args[0], false)
	for _i in 20:
		await get_tree().physics_frame
	var map: RID = r.get_world_3d().navigation_map
	NavigationServer3D.map_force_update(map)
	await get_tree().physics_frame
	var start: Vector3 = NavigationServer3D.map_get_closest_point(map, r.spawn_point())
	var sdf: CaveSdf = (r.cave as CaveWorld).sdf
	if args.size() > 1 and args[1].begins_with("col"):
		var cc := args[2].split(",")
		var line := ""
		var yy := float(cc[2])
		while yy > float(cc[1]):
			line += "." if sdf.air(Vector3(float(cc[0]), yy, float(cc[3]))) < 0.0 else "#"
			yy -= 0.5
		print("COL top ", cc[2], " ", line)
		get_tree().quit()
		return
	for i in range(1, args.size()):
		var c := args[i].split(",")
		var f := Vector3(float(c[0]), float(c[1]), float(c[2]))
		while sdf.air(f) < 0.0 and f.y > float(c[1]) - 8.0:
			f.y -= 0.1
		f.y += 0.15
		var q: Vector3 = NavigationServer3D.map_get_closest_point(map, f)
		var path := NavigationServer3D.map_get_path(map, start, q, true)
		var e: Vector3 = path[path.size() - 1] if path.size() > 0 else Vector3.INF
		print("PATHEND ", e.snapped(Vector3.ONE * 0.1))
		print("PROBE %s floor %s navd %.1f reach %.1f nav %s" % [args[i], f.snapped(Vector3.ONE * 0.1), q.distance_to(f), e.distance_to(q), q.snapped(Vector3.ONE * 0.1)])
	get_tree().quit()
