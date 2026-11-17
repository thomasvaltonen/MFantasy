extends GutTest
## Rekvisiitta on valmiita malleja (data/props.json): jokainen rooli latautuu ja on pohjaorigoinen; primitiivejä (pallo, kartio, laatikko)
## sallitaan vain puuttuvissa rooleissa, ja ne on merkitty `placeholder`-metalla (raportoidaan käyttäjälle teknisenä kuvauksena).

const PRIMS := ["SphereMesh", "CylinderMesh", "BoxMesh", "PrismMesh", "CapsuleMesh", "TorusMesh"]


func test_every_role_loads_and_has_a_base_origin_and_sane_size() -> void:
	var rng := RandomNumberGenerator.new()
	for role in PropKit.roles():
		for _i in 4:
			var n := PropKit.make(role, rng, 1.0, "height")
			add_child_autofree(n)
			var bb := Placement.bounds_of(n)
			assert_gt(bb.size.y, 0.05, "%s: malli näkyy" % role)
			assert_almost_eq(bb.position.y, 0.0, 0.02, "%s: origo on pohjassa" % role)
			assert_almost_eq(bb.size.y, 1.0, 0.05, "%s: koko metreinä" % role)
			assert_true(n.has_meta("radius"), "%s: säde" % role)


func test_missing_roles_are_listed_with_technical_descriptions() -> void:
	assert_gt((DataDB.props["missing"] as Dictionary).size(), 0)
	for k in DataDB.props["missing"]:
		assert_true(str(DataDB.props["missing"][k]).length() > 20, "%s: tekninen kuvaus" % k)


func test_no_unmarked_primitives_in_nests_landmarks_pickups_and_chests() -> void:
	GameState.new_world(321)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build("r1", false)
	for _i in 3:
		await get_tree().physics_frame
	var bad: Array = []
	var groups := ["nests", "landmarks", "pickups"]
	var roots: Array = []
	for g in groups:
		for n in get_tree().get_nodes_in_group(g):
			if r.is_ancestor_of(n):
				roots.append(n)
	for c in r.get_children():
		if c is LootChest:
			roots.append(c)
	var seen := {}
	for root in roots:
		for mi in (root as Node).find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh != null and m.mesh.get_class() in PRIMS and not m.has_meta("placeholder"):
				bad.append("%s/%s (%s)" % [root.name, m.name, m.mesh.get_class()])
			if m.has_meta("placeholder"):
				seen[m.get_meta("placeholder")] = true
				assert_true(DataDB.props["missing"].has(m.get_meta("placeholder")))
	assert_eq(bad.size(), 0, "merkitsemättömiä primitiivejä: %s" % str(bad.slice(0, 8)))
