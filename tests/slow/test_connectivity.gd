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
	var squeezed: Dictionary = DataDB.rooms.get("squeeze", {}).get(rid, {})   # chests in a room behind a squeeze gap are reachable only by a small form (test_squeeze)
	for c in st["chests"]:
		var in_squeeze_room := false
		for room in DataDB.region_def(rid).get("treasure_rooms", []):
			if squeezed.has(str(room["id"])) and Vector2(float(room["pos"][0]) - float(c["pos"][0]), float(room["pos"][2]) - float(c["pos"][2])).length() < 12.0:
				in_squeeze_room = true
		if in_squeeze_room or c.get("streamed", false):   # open world loot: no navigation mesh out there (test_open_world checks the way to it)
			continue
		targets.append(["chest", Vector3(c["pos"][0], c["pos"][1], c["pos"][2])])
	for a in r.arrival.values():
		targets.append(["siirtymä", a])
	for n in r.get_children():   # yksisuuntaiset oikotiet (shafts): suun eteen pääsee kävellen (E toimii Transition.reach-etäisyydeltä laudoituksen takaa)
		if n is Transition and DataDB.region_def(rid).get("shafts", []).any(func(sd: Dictionary) -> bool: return sd["id"] == (n as Transition).def.get("id", "")):
			var inw: Array = (n as Transition).def.get("inward", [0, 1])
			targets.append(["oikotie", (n as Node3D).global_position + Vector3(float(inw[0]), 0, float(inw[1])).normalized() * ((n as Transition).reach - 0.4)])
	var bad: Array = []
	var skip_above := INF
	if r.forest != null:   # metsätie: laakson verkko vie tien alkuun (solaan), tiellä kävellään maastoa pitkin ilman verkkoa
		var rs := r.forest.road_world(0.0, 0.0)
		targets.append(["metsätien alku", r.floor_at(rs.x - 3.0, rs.z)])
	for t in targets:
		if (t[1] as Vector3).y > skip_above:
			continue
		var tp: Vector3 = t[1]
		if r.forest != null and r.forest.owns_world(tp.x, tp.z):
			var g := r.floor_at(tp.x, tp.z)
			if absf(g.y - tp.y) > 1.5 or r.forest.normal_world(tp.x, tp.z).y < 0.75:
				bad.append("%s %s (metsätie)" % [t[0], t[1]])
			continue
		var path := NavigationServer3D.map_get_path(map, start, t[1], true)
		if path.is_empty() or (path[path.size() - 1] as Vector3).distance_to(t[1]) > 2.5:
			bad.append("%s %s" % [t[0], t[1]])
	# kammiot ja tilat: jokin kammion sisällä oleva kävelyverkon piste on aloituspaikasta saavutettava (lattian korkeus vaihtelee, joten vain vaakaetäisyys rajataan)
	var spaces: Dictionary = DataDB.region_def(rid).get("spaces", {})
	for k in spaces:
		var hall: Array = spaces[k]["hall"]
		if _floor_reachable(r, map, start, hall):
			continue
		var rad := minf(float(hall[3]), float(hall[4]))
		var ok := false
		for off in [Vector2.ZERO, Vector2(0.5, 0), Vector2(-0.5, 0), Vector2(0, 0.5), Vector2(0, -0.5), Vector2(0.35, 0.35), Vector2(-0.35, -0.35)]:
			var q := Vector3(float(hall[0]) + off.x * rad, float(hall[1]) - 2.0, float(hall[2]) + off.y * rad)
			var c := NavigationServer3D.map_get_closest_point(map, q)
			if Vector2(c.x - float(hall[0]), c.z - float(hall[2])).length() > rad + 2.0:
				continue
			var path := NavigationServer3D.map_get_path(map, start, c, true)
			if not path.is_empty() and (path[path.size() - 1] as Vector3).distance_to(c) < 1.5:
				ok = true
				break
		if not ok:
			bad.append("tila %s (%s, %s)" % [k, str(hall[0]), str(hall[2])])
	return bad


## Kammion todellinen lattia (luolan SDF, alaspäin salin keskikorkeudelta): pinnan kohina voi laskea lattian useita metrejä salin
## suunnitellun korkeuden alle, jolloin korkeudelta hall_y - 2 haettu lähin verkkopiste osuu pääpiirteen päälle eikä lattiaan (3.12.2026, r2).
func _floor_reachable(r: Region, map: RID, start: Vector3, hall: Array) -> bool:
	var sdf: CaveSdf = (r.cave as CaveWorld).sdf
	for off in [Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4), Vector2(0.3, 0.3), Vector2(-0.3, -0.3)]:
		var f := Vector3(float(hall[0]) + off.x * float(hall[3]), float(hall[1]) + 2.0, float(hall[2]) + off.y * float(hall[4]))
		if sdf.air(f) >= 0.0:
			continue
		while sdf.air(f) < 0.0 and f.y > float(hall[1]) - 16.0:
			f.y -= 0.1
		var q := NavigationServer3D.map_get_closest_point(map, f + Vector3(0, 0.2, 0))
		if q.distance_to(f) > 1.0:
			continue
		var path := NavigationServer3D.map_get_path(map, start, q, true)
		if not path.is_empty() and (path[path.size() - 1] as Vector3).distance_to(q) < 1.5:
			return true
	return false


func _assert_reachable(rid: String) -> void:
	var bad: Array = await _check_region(rid)
	assert_eq(bad.size(), 0, "%s: saavuttamattomat pisteet: %s" % [rid, str(bad)])


# yksi testi aluetta kohden: alueen rakennus on noin 20 s, ja 120 s:n testikohtainen raja koskee yhtä aluetta
func test_r1_important_points_reachable() -> void:
	await _assert_reachable("r1")


func test_r2_important_points_reachable() -> void:
	await _assert_reachable("r2")


func test_r3_important_points_reachable() -> void:
	await _assert_reachable("r3")


func test_r4_important_points_reachable() -> void:
	await _assert_reachable("r4")


func test_r5_important_points_reachable() -> void:
	await _assert_reachable("r5")


func test_r6_important_points_reachable() -> void:
	await _assert_reachable("r6")


func test_every_region_has_a_connectivity_test() -> void:
	assert_eq(DataDB.regions["regions"].size(), 6, "alueita on 6: lisää uudelle alueelle oma testi yllä")
