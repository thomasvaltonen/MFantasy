extends GutTest
## Sijoittelu fysiikkaa vasten: kaikki lattialla lepäävät kohteet mitataan oikeaa törmäyspintaa (ei SDF:ää) vasten,
## myös ajonaikaiset sijoitukset (pudotukset, aarrekasat) ja ulkoalueen kohteet.

const FLOAT_MAX := 0.25
const SINK_MAX := 1.0       # uppoaminen on piilossa kalliossa; leijuminen (FLOAT_MAX) on se, mikä näkyy
var _own: Array = []


func _build(rid: String) -> Region:
	GameState.new_world(321)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(rid, false)
	return r


func _is_terrain(c: Object) -> bool:
	var n := c as Node
	if n != null and n.get_parent() is ForestRoute:   # metsätien ja kylän maasto (paloittain rakennettu törmäys, ei CaveWorldin alla)
		return (n.get_parent() as ForestRoute)._terrain_bodies.values().has(n)
	return n != null and n.get_parent() != null and n.get_parent().get_parent() is CaveWorld


func _bottom(node: Node3D) -> Variant:
	var bb := AABB()
	var first := true
	var meshes: Array = []
	if node is MeshInstance3D:
		meshes.append(node)
	meshes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for mi in meshes:
		var m := mi as MeshInstance3D
		if m.mesh == null or not m.visible:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	return null if first else bb


## Lattian korkeus törmäyspintaa vasten jalanjäljen viidessä pisteessä (korkein = kohde lepää sen varassa).
func _phys_floor(r: Region, bb: AABB, max_rad: float = 0.8) -> float:
	var space := r.get_world_3d().direct_space_state
	var c := bb.get_center()
	var rad := clampf(minf(bb.size.x, bb.size.z) * 0.4, 0.05, max_rad)
	var best := -INF
	for p in Placement.footprint(c.x, c.z, rad):
		var from := Vector3(p.x, bb.position.y + 0.9, p.y)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -9.0, 0), 1)
		var ex: Array[RID] = []
		for o in _own:
			ex.append(o)
		q.exclude = ex
		var hit := space.intersect_ray(q)
		var guard := 0
		while not hit.is_empty() and not _is_terrain(hit["collider"]) and guard < 12:
			ex.append(hit["rid"])
			q.exclude = ex
			hit = space.intersect_ray(q)
			guard += 1
		if not hit.is_empty():
			best = maxf(best, (hit["position"] as Vector3).y)
	return best


func _check(r: Region, node: Node3D, label: String, out: Array, max_rad: float = 0.8) -> void:
	if node.is_inside_tree() and not node.is_visible_in_tree():
		return   # piilotettu osa (ei lattiaa alla, esim. rauniosalin puuttuva laatta): ei näy eikä lepää missään
	_own = []
	for b in [node] + node.find_children("*", "CollisionObject3D", true, false):
		if b is CollisionObject3D:
			_own.append((b as CollisionObject3D).get_rid())
	var bb: Variant = _bottom(node)
	if bb == null:
		return
	# Compare the support plane for pieces that are deliberately recessed or raised.
	bb.position.y -= float(node.get_meta("ground_offset", 0.0))
	var fl := _phys_floor(r, bb, max_rad)
	if fl == -INF:
		if (bb as AABB).size.length() < 0.8:
			return   # pienen osan alla ei törmäyspintaa (kuilun reuna): ei mitattavissa
		out.append("%s %s %s %s: lattiaa ei löydy törmäyspinnasta" % [label, node.name, str(node.global_position), str(bb)])
		return
	var gap: float = (bb as AABB).position.y - fl
	if gap > FLOAT_MAX or gap < -SINK_MAX:
		out.append("%s %s (%s) rako %.2f m %s %s %s" % [label, node.name, str(node.get_meta("item", "")), gap, str(node.get_path()), str(node.get_meta("prop_role", "")), str(Placement.bounds_of(node))])


func test_everything_rests_on_the_real_collision_surface() -> void:
	var bad: Array = []
	var total := 0
	for rid in DataDB.regions["regions"]:
		print("FYSIIKKA alue %s: rakennetaan..." % rid)   # edistymistuloste: jumivalvonta erottaa hitauden jumista
		var r := _build(rid)
		for _i in 3:
			await get_tree().physics_frame
		print("FYSIIKKA alue %s: rakennettu, tarkistetaan (%d kohdetta tähän asti)" % [rid, total])
		for p in get_tree().get_nodes_in_group("pickups"):
			if r.is_ancestor_of(p):
				_check(r, p, rid + " esine", bad)
				total += 1
		for c in r.get_children():
			if c is LootChest:
				_check(r, c, rid + " arkku", bad)
				total += 1
		# kaikki alueen alla olevat lattialla lepäävät (grounded) solmut, myös jäljet ja pesien vyöhykkeiden esineet
		for node in r.find_children("*", "Node3D", true, false):
			if node.has_meta("grounded") and not (node is Light3D) and not (node is CollisionObject3D) and not node.is_in_group("pickups"):
				_check(r, node as Node3D, rid + " kaikki", bad)
				total += 1
		for group in ["landmarks", "nests"]:
			for node in get_tree().get_nodes_in_group(group):
				if r.is_ancestor_of(node):
					for ch in node.find_children("*", "Node3D", true, false):
						if ch.has_meta("grounded") and not (ch is Light3D) and not (ch is CollisionObject3D):
							_check(r, ch as Node3D, rid + " " + group, bad)
							total += 1
	print("FYSIIKKA: tarkistettu %d, virheitä %d" % [total, bad.size()])
	for b in bad.slice(0, 400):
		print("  ", b)
	assert_eq(bad.size(), 0, "leijuvat/uppoavat: %s" % str(bad.slice(0, 10)))


func test_outdoor_village_props_rest_on_the_ground() -> void:
	var r := _build("r6")
	for _i in 3:
		await get_tree().physics_frame
	var bad: Array = []
	var total := 0
	var pieces: Array = []
	for ch in r.outdoor.get_children():
		if ch is OwnCamp:
			pieces.append_array(ch.get_children())   # oman leirin säiliö: tarkistetaan sen osat, ei koko leiriä yhtenä kappaleena
		else:
			pieces.append(ch)
	for ch in pieces:
		if ch is Inn or (ch is Villager and (ch as Villager).keeper):
			continue   # majatalon sokkeli on tarkoituksella rinteen sisässä ja isäntä seisoo sen omalla lattialla (sisäänpääsy: test_village)
		if ch is Node3D and not (ch is MultiMeshInstance3D) and not (ch is CollisionObject3D) and not (ch is Light3D) and not ch.has_meta("backdrop"):
			_check(r, ch as Node3D, "ulko", bad, 2.5)
			total += 1
	print("ULKO: tarkistettu %d, virheitä %d" % [total, bad.size()])
	for b in bad.slice(0, 400):
		print("  ", b)
	assert_gt(total, 10, "ulkoalueen kohteita löytyi")
	assert_eq(bad.size(), 0, "leijuvat/uppoavat: %s" % str(bad.slice(0, 10)))


func test_runtime_spawned_caches_and_drops_rest_on_the_ground() -> void:
	var r := _build("r1")
	for _i in 3:
		await get_tree().physics_frame
	var bad: Array = []
	var st := GameState.world.region("r1")
	for n in st["nests"]:
		var p := Vector3(n["pos"][0], n["pos"][1], n["pos"][2])
		for nd in DataDB.region_def("r1")["nests"]:
			if str(nd["id"]) == str(n["id"]) and str(nd.get("den", {}).get("kind", "")) == "shaft":
				var b: Array = nd["den"]["base"]   # kuilun pesä on ulottumattomissa: aarre putoaa kuilun juurelle (reward_point)
				p = Vector3(float(b[0]), float(nd["den"]["base_y"]), float(b[1]))
		r.spawn_cache(p + Vector3(0.0, 0.0, 1.8), [{"kind": "item", "id": "mineral", "count": 1}], "t")
		r.spawn_cache(p + Vector3(2.5, 3.0, -2.0), [{"kind": "item", "id": "mineral", "count": 1}], "t")   # ilmassa (esim. pomo kuolee kesken hypyn)
		Pickup.spawn_persistent(r, "r1", "mineral", p + Vector3(1.0, 2.2, 1.0))
		Pickup.spawn_persistent(r, "r1", "mineral", p + Vector3(-1.5, 0.1, 2.0))
	for _i in 4:
		await get_tree().physics_frame
	for c in r.get_children():
		if c is LootChest:
			_check(r, c, "r1 arkku", bad)
	for p in get_tree().get_nodes_in_group("pickups"):
		if r.is_ancestor_of(p):
			_check(r, p, "r1 esine", bad)
	print("AJONAIKAINEN: virheitä %d" % bad.size())
	for b in bad.slice(0, 400):
		print("  ", b)
	assert_eq(bad.size(), 0, "leijuvat/uppoavat: %s" % str(bad.slice(0, 10)))
