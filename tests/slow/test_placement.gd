extends GutTest
## Sijoittelu: mikään sijoitettu esine, pesän osa tai rakennelma ei leiju yli sallitun rajan eikä uppoa liian syvälle,
## ja mallien origot ovat mallin pohjassa.

const FLOAT_MAX := 0.30     # suurin sallittu leijunta lattian yläpuolella (m)
const SINK_MAX := 1.5       # uppoaminen peittyy kallioon; leijuminen (FLOAT_MAX) on se, mikä näkyy (ks. test_placement_physical.gd)


func _build(rid: String) -> Region:
	GameState.new_world(321)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(rid, false)
	return r


## Lattialla lepäävä kohde: kaikkien sen verkkojen yhteinen pohja verrattuna lattian keskiarvoon jalanjäljen viidessä pisteessä.
func _gap(r: Region, node: Node3D) -> float:
	var bb := AABB()
	var first := true
	var meshes: Array = []
	if node is MeshInstance3D:
		meshes.append(node)
	meshes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for mi in meshes:
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	if first:
		return 0.0
	var c := bb.get_center()
	var rad := clampf(minf(bb.size.x, bb.size.z) * 0.4, 0.05, 0.8)
	# Measure the terrain support plane for intentionally raised or recessed architecture.
	var bottom := bb.position.y - float(node.get_meta("ground_offset", 0.0))
	var hs := Placement.heights(Callable(r, "floor_near").bind(bottom + 1.6), c.x, c.z, rad)
	if hs.is_empty():
		return 0.0
	# esine lepää lattian korkeimmalla pisteellä jalanjäljessään (jyrkällä askelmalla se koskettaa korkeaa reunaa)
	return bottom - hs.max()


func _check(r: Region, root: Node, rid: String, label: String) -> int:
	var n := 0
	var nodes: Array = [root]
	nodes.append_array(root.find_children("*", "Node3D", true, false))
	for node in nodes:
		if not (node as Node).has_meta("grounded"):
			continue
		var gap := _gap(r, node as Node3D)
		n += 1
		assert_lt(gap, FLOAT_MAX, "%s %s: %s leijuu (%.2f m) %s paikassa %s" % [rid, label, str(node.name), gap, str(node.get_meta("item", "")), str((node as Node3D).global_position)])
		assert_gt(gap, -SINK_MAX, "%s %s: %s uppoaa liian syvälle (%.2f m)" % [rid, label, str(node.name), gap])
	return n


func test_loose_items_chests_nests_and_structures_are_grounded() -> void:
	for rid in DataDB.regions["regions"]:
		var r := _build(rid)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var checked := 0
		for p in get_tree().get_nodes_in_group("pickups"):
			if r.is_ancestor_of(p):
				checked += _check(r, p, rid, "esine")
		for c in r.get_children():
			if c is LootChest:
				checked += _check(r, c, rid, "arkku")
		for group in ["nests", "treasure_rooms", "landmarks"]:
			for node in get_tree().get_nodes_in_group(group):
				if r.is_ancestor_of(node):
					checked += _check(r, node, rid, group)
		assert_gt(checked, 5, "%s: tarkistettavia kohteita löytyi" % rid)


func test_placement_helpers() -> void:
	var flat := func(x: float, z: float) -> Vector3: return Vector3(x, 1.0, z)
	var slope := func(x: float, z: float) -> Vector3: return Vector3(x, 1.0 + x * 1.0, z)
	assert_true(Placement.fits(flat, 0.0, 0.0, 0.25))
	assert_false(Placement.fits(slope, 0.0, 0.0, 0.25), "kalteva jalanjälki hylätään")
	assert_almost_eq(Placement.rest_y(Placement.heights(flat, 0.0, 0.0, 0.25)), 1.0 - Placement.SINK, 0.001, "esine upotetaan muutaman sentin")


func test_model_origins_are_at_the_base() -> void:
	# vihollis- ja pelaajamallit: origo (jalkojen taso) on mallin pohjassa
	# FBX-eläimet (ulkoalueen maatila ja metsätie, 29.11.): luurankomallin rajauslaatikko on sidonta-asennon tilassa eikä kerro jalkojen tasoa
	var skin_aabb_exempt := ["animal_wolf", "animal_sheep"]
	for id in DataDB.models:
		if str(id) in skin_aabb_exempt:
			continue
		var em := EnemyModel.create(str(id), Color.WHITE, 1.0)
		add_child_autofree(em.root)
		await get_tree().process_frame
		var boxes: Array = []
		Props._collect_bounds(em.root, Transform3D.IDENTITY, boxes)
		if boxes.is_empty():
			continue
		var bb: AABB = boxes[0]
		for i in range(1, boxes.size()):
			bb = bb.merge(boxes[i])
		assert_gt(bb.position.y, -0.35, "%s: origo ei ole mallin alapuolella (alin %.2f)" % [id, bb.position.y])
		assert_lt(bb.position.y, 0.5, "%s: origo ei ole mallin pohjan yläpuolella (alin %.2f)" % [id, bb.position.y])


func test_building_and_nature_pieces_have_base_origin() -> void:
	var pieces := {"res://assets/village/": ["Wall_Plaster_Straight", "Wall_UnevenBrick_Straight", "Corner_Exterior_Wood", "Floor_WoodDark", "Prop_Crate", "Prop_Wagon", "Prop_WoodenFence_Single"],
		"res://assets/glTF/": ["CommonTree_1", "Pine_1", "TwistedTree_1", "DeadTree_1", "Bush_Common", "Rock_Medium_1", "Grass_Common_Tall", "Mushroom_Common"]}
	for dir in pieces:
		for name_v in pieces[dir]:
			var node := (load(dir + name_v + ".gltf") as PackedScene).instantiate() as Node3D
			add_child_autofree(node)
			var boxes: Array = []
			Props._collect_bounds(node, Transform3D.IDENTITY, boxes)
			var bb: AABB = boxes[0]
			for i in range(1, boxes.size()):
				bb = bb.merge(boxes[i])
			assert_gt(bb.position.y, -0.4, "%s: origo mallin pohjassa (alin %.2f)" % [name_v, bb.position.y])
			assert_lt(bb.position.y, 0.15, "%s: origo mallin pohjassa (alin %.2f)" % [name_v, bb.position.y])
