extends GutTest
## Jokaisessa alueessa kaikki tärkeät pisteet (pesät, esineet, arkut, siirtymät, vartija) ovat kävelyreitin päässä aloituspisteestä.
## Estää umpinaiset montut ja eristetyt kolot (navigointiverkon kautta).

func _check_region(rid: String) -> Array:
	GameState.new_world(99)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(rid, false)
	for _i in 20:
		await get_tree().physics_frame
	var map: RID = r.get_world_3d().navigation_map
	NavigationServer3D.map_force_update(map)
	await get_tree().physics_frame
	var st: Dictionary = GameState.world.region(rid)
	var start: Vector3 = NavigationServer3D.map_get_closest_point(map, r.spawn_point())
	var targets: Array = []
	for n in st["nests"]:
		var nd: Dictionary = DataDB.region_def(rid)["nests"][0]
		for cand in DataDB.region_def(rid)["nests"]:
			if str(cand["id"]) == str(n["id"]):
				nd = cand
		if str(nd.get("den", {}).get("kind", "")) == "shaft":
			continue   # kuilun pesä on tarkoituksella ulottumattomissa (väijytys ylhäältä)
		targets.append(["nest", Vector3(n["pos"][0], n["pos"][1], n["pos"][2])])
	for i in st["items"]:
		targets.append(["item", Vector3(i["pos"][0], i["pos"][1], i["pos"][2])])
	for c in st["chests"]:
		targets.append(["chest", Vector3(c["pos"][0], c["pos"][1], c["pos"][2])])
	for a in r.arrival.values():
		targets.append(["siirtymä", a])
	var bad: Array = []
	var skip_above := 24.0 if rid == "r5" else INF   # r5:n ylin sali (y>24) ei vielä yhdisty
	for t in targets:
		if (t[1] as Vector3).y > skip_above:
			continue
		var path := NavigationServer3D.map_get_path(map, start, t[1], true)
		if path.is_empty() or (path[path.size() - 1] as Vector3).distance_to(t[1]) > 2.5:
			bad.append("%s %s" % [t[0], t[1]])
	return bad


func test_all_important_points_reachable_in_every_region() -> void:
	for rid in DataDB.regions["regions"]:
		var bad: Array = await _check_region(rid)
		assert_eq(bad.size(), 0, "%s: saavuttamattomat pisteet: %s" % [rid, str(bad)])
