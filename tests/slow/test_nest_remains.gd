extends GutTest
## Tuhoutuneen pesän jäänteet: rakenne poissa näkyvistä, tilalla palanut laikku ja hajallaan olevia kappaleita; ei litistettyjä paloja.


func test_destroyed_nest_leaves_scattered_remains() -> void:
	GameState.new_world(7)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	var done := [false]
	r.build_finished.connect(func() -> void: done[0] = true)   # ennen rakennusta: tahdistettu rakennus lähettää signaalin heti
	r.build("r1", false)
	var guard := 0
	while not done[0] and guard < 6000:
		guard += 1
		await get_tree().physics_frame
	var nests := get_tree().get_nodes_in_group("nests")
	assert_gt(nests.size(), 0)
	for n in nests:
		var nest := n as Nest
		if not r.is_ancestor_of(nest):
			continue
		nest.show_destroyed()
		var rem := nest.get_node_or_null("Remains")
		assert_not_null(rem, "jäänteet syntyivät: " + str(nest.nest_id))
		if rem != null:
			assert_gte((rem as Node).get_child_count(), 3, "laikku ja kappaleita")
		for pn in nest._pulse_nodes():
			assert_false((pn as Node3D).visible, "rakenne ei näy tuhon jälkeen")
