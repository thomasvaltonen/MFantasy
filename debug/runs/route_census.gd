extends Node
## Kehittäjätyökalu: ketkä olennot ovat alueen läpikulkureitin varrella. Käyttö: godot --headless --path . debug/runs/route_census.tscn -- r2
## Reitti = kävelyverkon polku saapumispisteestä jokaiseen siirtymään (ROUTE_ONLY=<siirtymä> rajaa yhteen). Tulostaa olennot, joiden etäisyys reittiin on alle näkömatkan + 4 m.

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
	var route: Array[Vector3] = []
	for t in DataDB.region_def(rid).get("transitions", []):
		if OS.get_environment("ROUTE_ONLY") != "" and str(t["id"]) != OS.get_environment("ROUTE_ONLY"):
			continue   # vain yksi reitti (esim. ROUTE_ONLY=to_r6: luolasta ulos)
		var p: Array = t["pos"]
		var goal := NavigationServer3D.map_get_closest_point(map, Vector3(float(p[0]), 10.0, float(p[1])))
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		print("ROUTE ", t["id"], " pisteitä ", path.size(), " pituus ", _len(path), " loppu ", goal)
		if OS.get_environment("ROUTE_PTS") != "":
			print("  ", Array(path).map(func(v: Vector3) -> Vector3: return v.round()))
		for i in path.size() - 1:
			var a: Vector3 = path[i]
			var b: Vector3 = path[i + 1]
			var n := int(ceil(a.distance_to(b) / 1.0))
			for k in n:
				route.append(a.lerp(b, float(k) / n))
	var total := 0
	var near := 0
	var spaces: Dictionary = DataDB.region_def(rid).get("spaces", {})
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or not r.is_ancestor_of(en):
			continue
		total += 1
		var best := INF
		for q in route:
			best = minf(best, en.global_position.distance_to(q))
		var m: Dictionary = DataDB.monsters[en.monster_id]
		var sight := float(m.get("sight_range", 12))
		var sp := ""
		var sd := INF
		for k in spaces:
			var h: Array = spaces[k]["hall"]
			var d := Vector2(float(h[0]) - en.global_position.x, float(h[2]) - en.global_position.z).length()
			if d < sd:
				sd = d
				sp = k
		var tag := "NEAR" if best < sight + 4.0 else "far "
		if best < sight + 4.0:
			near += 1
		print("%s %-16s hp %4d dmg %3d chase %.1f sight %2d dist %5.1f tila %s rooli %s pos %s" % [tag, en.monster_id, int(m.get("max_hp", 0)), int(m.get("damage", 0)), float(m.get("chase_speed", 0)), int(sight), best, sp, str(en.get_meta("tribe_role", en.get_meta("role", ""))), str(en.global_position.round())])
	print("CENSUS yhteensä ", total, " reitin varrella ", near)
	get_tree().quit()


func _len(p: PackedVector3Array) -> float:
	var s := 0.0
	for i in p.size() - 1:
		s += p[i].distance_to(p[i + 1])
	return s
