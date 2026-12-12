extends Node
## Kehittäjätyökalu: kartoittaa lajien väliset kohtaamiset alueella (sotivat ryhmittymät, saalistaja-saalis) ja kuinka lähellä pelaajan reittiä ne tapahtuvat.
## Käyttö: godot --headless --path . debug/probes/territory_map.tscn -- <alue> [sekunnit]
## 1) STAATTINEN: jokaisen olennon liikkumasegmentti (koti -> reitin pää, +4 m) vs. muut; pari on mahdollinen kohtaus, jos segmenttien väli < sota-alue + 8 m.
## 2) HAVAITTU: ajaa maailmaa ja kirjaa, kun olento alkaa jahdata toista olentoa (sota tai saalistus), ja kuinka kaukana pelaajan reitistä se tapahtui.

const SEE_M := 30.0   ## reitin viereen: pelaaja näkee tai kuulee varmasti
const HEAR_M := 55.0  ## kauempaa vain äänenä / mahdollisesti


func _seg_dist(a0: Vector3, a1: Vector3, b0: Vector3, b1: Vector3) -> float:
	var best := INF
	for i in 11:
		var p := a0.lerp(a1, i / 10.0)
		for j in 11:
			best = minf(best, p.distance_to(b0.lerp(b1, j / 10.0)))
	return best


func _end_of(e: Enemy) -> Vector3:
	if not e.route.is_empty():
		return e.route[e.route.size() - 1]
	if e.has_anchor and e.roamer_id != "":
		return e.presence_anchor
	return e._home


func _route_dist(route: Array, p: Vector3) -> float:
	var best := INF
	for q: Vector3 in route:
		best = minf(best, Vector2(p.x - q.x, p.z - q.z).length())
	return best


func _ready() -> void:
	var rid: String = OS.get_cmdline_user_args()[0]
	var secs := float(OS.get_cmdline_user_args()[1]) if OS.get_cmdline_user_args().size() > 1 else 240.0
	GameState.new_world(99)
	GameState.new_run(1)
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
	var route: Array = []
	for t in DataDB.region_def(rid).get("transitions", []):
		var p: Array = t["pos"]
		var goal := NavigationServer3D.map_get_closest_point(map, Vector3(float(p[0]), 10.0, float(p[1])))
		var path := NavigationServer3D.map_get_path(map, start, goal, true)
		for i in path.size() - 1:
			var n := int(ceil(path[i].distance_to(path[i + 1])))
			for k in maxi(n, 1):
				route.append(path[i].lerp(path[i + 1], float(k) / maxi(n, 1)))
	print("ROUTE_POINTS ", route.size())
	var foes: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en != null and r.is_ancestor_of(en) and not en.is_dead and not en.dormant:
			foes.append(en)
	if OS.get_environment("DUMP") != "":
		for e in foes:
			print("DUMP %-16s %-8s home=%s end=%s route_d=%.0f" % [e.monster_id, e.faction_id(), str(e._home.snapped(Vector3.ONE)), str(_end_of(e).snapped(Vector3.ONE)), _route_dist(route, e._home)])
	var war_range := float(DataDB.survival["war"]["range"])
	var pairs := {}
	for i in foes.size():
		var a: Enemy = foes[i]
		var a_end: Vector3 = _end_of(a)
		for j in range(i + 1, foes.size()):
			var b: Enemy = foes[j]
			var kind := ""
			if a.faction_id() != "" and b.faction_id() != "" and a.faction_id() != b.faction_id() and Factions.at_war(a.faction_id(), b.faction_id()):
				kind = "war %s/%s" % [a.faction_id(), b.faction_id()]
			elif Ecology.is_prey_of(a.monster_id, b.monster_id) or Ecology.is_prey_of(b.monster_id, a.monster_id):
				kind = "prey"
			if kind == "":
				continue
			var b_end: Vector3 = _end_of(b)
			var d := _seg_dist(a._home, a_end, b._home, b_end)
			if d > (float(OS.get_environment("GAP_MAX")) if OS.get_environment("GAP_MAX") != "" else war_range + 8.0):
				continue
			var mid := (a._home + b._home) * 0.5
			var rd := _route_dist(route, mid)
			var key := "%s | %s x %s" % [kind, a.monster_id, b.monster_id] if a.monster_id < b.monster_id else "%s | %s x %s" % [kind, b.monster_id, a.monster_id]
			if not pairs.has(key) or float(pairs[key][0]) > rd:
				pairs[key] = [rd, d, mid]
	for k in pairs:
		var v: Array = pairs[k]
		var seen := "SEEN" if float(v[0]) <= SEE_M else ("heard" if float(v[0]) <= HEAR_M else "HIDDEN")
		print("STATIC %-6s route=%5.1f gap=%4.1f at=%s  %s" % [seen, v[0], v[1], str((v[2] as Vector3).snapped(Vector3.ONE)), k])
	# koe: pelaaja pysyy 16 m päässä parin keskipisteestä (reitin puolella), jotta lähialueen olennot eivät jäädy; jokainen pari saa SIM_S sekuntia
	var pl := Player.new()
	r.add_child(pl)
	pl.immortal = true
	pl.set_physics_process(false)
	Engine.time_scale = 4.0
	var tests: Array = []
	for k in pairs:
		tests.append([k, pairs[k][2]])
	var results := {}
	for tcase in tests:
		var mid: Vector3 = tcase[1]
		var fl := r.floor_near(mid.x, mid.z, mid.y)
		var off := Vector3(16, 0, 0)
		pl.global_position = Vector3(mid.x, mid.y, mid.z) + off
		if OS.get_environment("TELEPORT") != "":
			for e in foes:
				var en := e as Enemy
				if is_instance_valid(en) and en.roamer_id != "" and en.has_anchor and en.presence_anchor.distance_to(mid) < 22.0:
					var f2 := r.floor_near(en.presence_anchor.x, en.presence_anchor.z, en.presence_anchor.y + 1.0)
					en.global_position = f2 if f2.y != -INF else en.presence_anchor
					en.state = Enemy.S.IDLE
		var t2 := 0.0
		var first := -1.0
		while t2 < float(OS.get_environment("SIM_S") if OS.get_environment("SIM_S") != "" else "90"):
			await get_tree().physics_frame
			t2 += get_physics_process_delta_time() * Engine.time_scale
			for e in foes:
				var en := e as Enemy
				if is_instance_valid(en) and not en.is_dead and en.state == Enemy.S.HUNT and en._prey is Enemy:
					if first < 0.0:
						first = t2
			if OS.get_environment("DUMP") != "" and absf(t2 - 20.0) < 0.3:
				for e in foes:
					var en := e as Enemy
					if is_instance_valid(en) and en.monster_id == "crystal_imp" and en.global_position.distance_to(Vector3(2, 8, -56)) < 40.0:
						var nearest := 99.0
						for f in foes:
							var fo := f as Enemy
							if is_instance_valid(fo) and fo.faction_id() == "wyrm" and not fo.is_dead:
								nearest = minf(nearest, fo.global_position.distance_to(en.global_position))
						print("TRACE t=%d imp %s state=%s nearest_wyrm=%.1f frozen=%s" % [t2, str(en.global_position.snapped(Vector3.ONE)), Enemy.S.keys()[en.state], nearest, str(en._lod_frozen)])
			if first >= 0.0:
				break
		results[tcase[0]] = first
	for k in results:
		print("SIM %-8s %s" % ["FIGHT@%.0fs" % results[k] if float(results[k]) >= 0.0 else "NOTHING", k])
	# havaittu
	Engine.time_scale = 8.0
	var t := 0.0
	var episodes := {}
	var active := {}
	while t < secs:
		await get_tree().physics_frame
		t += get_physics_process_delta_time() * Engine.time_scale
		if int(t * 2) % 2 != 0:
			continue
		for e in foes:
			var en := e as Enemy
			if not is_instance_valid(en) or en.is_dead:
				continue
			var pr: Variant = en._prey
			var on := en.state == Enemy.S.HUNT and pr is Enemy
			var id := en.get_instance_id()
			if on and not active.has(id):
				var other := pr as Enemy
				var kind := "war" if en._war or Factions.at_war(en.faction_id(), other.faction_id()) else "prey"
				var key := "%s: %s -> %s" % [kind, en.monster_id, other.monster_id]
				var rd := _route_dist(route, en.global_position)
				var ep: Array = episodes.get(key, [])
				ep.append(rd)
				episodes[key] = ep
			active[id] = on
	for k in episodes:
		var ep: Array = episodes[k]
		var near := 0
		for x in ep:
			if float(x) <= SEE_M:
				near += 1
		print("OBSERVED %-44s n=%d near_route=%d min_route=%.0f" % [k, ep.size(), near, (ep.min() as float)])
	print("DONE")
	get_tree().quit()
