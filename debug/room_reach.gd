extends Node
## Kehittäjätyökalu: alueen tilojen kävelyverkkoyhteydet. Käyttö: godot --headless --path . debug/room_reach.tscn -- r2
## Tulostaa jokaisen tilan tavoitettavuuden aloituspisteestä sekä jokaisen spaces.json-yhteyden (links) toimivuuden tilasta toiseen
## (sama tilapisteen haku kuin tests/slow/test_connectivity.gd).

func _room_point(map: RID, hall: Array) -> Variant:
	var rad := minf(float(hall[3]), float(hall[4]))
	for off in [Vector2.ZERO, Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5), Vector2(0.35, 0.35), Vector2(-0.35, -0.35)]:
		var q := Vector3(float(hall[0]) + off.x * rad, float(hall[1]) - 2.0, float(hall[2]) + off.y * rad)
		var c := NavigationServer3D.map_get_closest_point(map, q)
		if Vector2(c.x - float(hall[0]), c.z - float(hall[2])).length() <= rad + 2.0:
			return c
	return null


func _connected(map: RID, a: Vector3, b: Vector3) -> bool:
	var path := NavigationServer3D.map_get_path(map, a, b, true)
	return not path.is_empty() and (path[path.size() - 1] as Vector3).distance_to(b) < 1.5


func _ready() -> void:
	var rid: String = OS.get_cmdline_user_args()[0]
	GameState.new_world(99)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(rid, false)
	for _i in 20:
		await get_tree().physics_frame
	var map: RID = r.get_world_3d().navigation_map
	NavigationServer3D.map_force_update(map)
	await get_tree().physics_frame
	var start: Vector3 = NavigationServer3D.map_get_closest_point(map, r.spawn_point())
	var spaces: Dictionary = DataDB.region_def(rid).get("spaces", {})
	var pts := {}
	var bad := []
	for k in spaces:
		var p: Variant = _room_point(map, spaces[k]["hall"])
		pts[k] = p
		if p == null:
			print("ROOM %s: ei kävelyverkkoa salissa" % k)
			bad.append(k)
		elif not _connected(map, start, p):
			print("ROOM %s: ei reittiä aloituspisteestä (verkkopiste %s)" % [k, str((p as Vector3).snapped(Vector3.ONE * 0.1))])
			bad.append(k)
	print("ROOMS %d, tavoittamatta %d: %s" % [spaces.size(), bad.size(), str(bad)])
	var sdf: CaveSdf = (r.cave as CaveWorld).sdf
	for k in bad:   # lattiatason pisteet (SDF:stä): onko kammion lattia oikeasti saavutettava
		var h: Array = spaces[k]["hall"]
		var ok := 0
		var tried := 0
		var lines := []
		for o in [Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4), Vector2(0.3, 0.3), Vector2(-0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, -0.3)]:
			var f := Vector3(float(h[0]) + o.x * float(h[3]), float(h[1]) + 2.0, float(h[2]) + o.y * float(h[4]))
			if sdf.air(f) >= 0.0:
				continue
			while sdf.air(f) < 0.0 and f.y > float(h[1]) - 16.0:
				f.y -= 0.1
			var q := NavigationServer3D.map_get_closest_point(map, f + Vector3(0, 0.2, 0))
			if q.distance_to(f) > 1.0:
				continue
			tried += 1
			if _connected(map, start, q):
				ok += 1
			lines.append("%s:%s" % [str(snappedf(f.y, 0.1)), "ok" if _connected(map, start, q) else "x"])
		print("FLOOR %s: lattiapisteitä %d, saavutettavia %d %s" % [k, tried, ok, str(lines)])
	for l in DataDB.region_def(rid).get("space_links", []):
		var a: Variant = pts.get(str(l[0]))
		var b: Variant = pts.get(str(l[1]))
		var ok: bool = a != null and b != null and _connected(map, a, b)
		print("LINK %s-%s %s: %s" % [l[0], l[1], l[2] if l.size() > 2 else "", "ok" if ok else "POIKKI"])
	get_tree().quit()
