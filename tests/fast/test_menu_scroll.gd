extends GutTest
## Valikon uudelleenrakennus (napin painallus) säilyttää vierityskohdan: tila luetaan ennen ja palautetaan jälkeen.

func test_scroll_position_survives_a_rebuild() -> void:
	var hud := Hud.new()
	add_child_autofree(hud)
	var root := Control.new()
	add_child_autofree(root)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(200, 100)
	var box := VBoxContainer.new()
	for i in 40:
		var l := Label.new()
		l.text = "rivi %d" % i
		box.add_child(l)
	sc.add_child(box)
	root.add_child(sc)
	await get_tree().process_frame
	await get_tree().process_frame
	sc.scroll_vertical = 150
	var st: Array = hud._scroll_state(root)
	assert_eq(st, [150])
	# uudelleenrakennus: vanha poistetaan, uusi luodaan samanlaisena
	sc.queue_free()
	var sc2 := ScrollContainer.new()
	sc2.custom_minimum_size = Vector2(200, 100)
	var box2 := VBoxContainer.new()
	for i in 40:
		var l2 := Label.new()
		l2.text = "rivi %d" % i
		box2.add_child(l2)
	sc2.add_child(box2)
	root.add_child(sc2)
	await hud._restore_scroll(root, st)
	assert_eq(sc2.scroll_vertical, 150, "vierityskohta palautui")
