extends GutTest

var room: Node3D
var hud: Hud


func before_each() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for c in room.get_children():
		if c is Hud:
			hud = c


func after_each() -> void:
	get_tree().paused = false
	Fx.reset()


func test_menu_open_buy_and_close_does_not_hang() -> void:
	var run := GameState.run
	run.add_xp(run.progression.xp_needed() * 3.0)
	assert_gt(run.progression.skill_points, 1)
	hud._toggle_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(hud._menu.visible)
	var ids := run.skills.buyable(run.ctx())
	assert_gt(ids.size(), 0)
	for id in ids:
		run.try_buy(id)
		hud._rebuild_menu()
		for i in 5:
			await get_tree().process_frame
	hud._toggle_menu()
	await get_tree().create_timer(0.8, true, false, true).timeout
	assert_false(get_tree().paused)
	assert_eq(Engine.time_scale, 1.0, "time_scale ei saa jäädä jumiin")


func _action(name: String) -> InputEventAction:
	var e := InputEventAction.new()
	e.action = name
	e.pressed = true
	return e


func test_tab_toggles_even_when_button_has_focus() -> void:
	var run := GameState.run
	run.add_xp(run.progression.xp_needed() * 3.0)
	hud._input(_action("menu"))
	assert_true(hud._menu.visible)
	assert_true(get_tree().paused)
	# Napin klikkaus ei saa estää sulkemista
	var btn := Button.new()
	hud._menu.add_child(btn)
	btn.grab_focus()
	hud._input(_action("menu"))
	assert_false(hud._menu.visible)
	assert_false(get_tree().paused)


func test_escape_closes_menu() -> void:
	hud._input(_action("menu"))
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	hud._input(esc)
	assert_false(hud._menu.visible)
	assert_false(get_tree().paused)


func test_pause_menu_opens_and_closes_with_escape() -> void:
	hud._toggle_pause()
	assert_not_null(hud._pause)
	assert_true(get_tree().paused)
	hud._close_pause()
	assert_null(hud._pause)
	assert_false(get_tree().paused)


func test_tabs_build_and_skill_upgrade_costs_points() -> void:
	var run := GameState.run
	run.add_xp(run.progression.xp_needed() * 4.0)
	for t in ["inv", "skills", "settings"]:
		hud._menu_tab = t
		hud._set_menu(true)
		await get_tree().process_frame
		await get_tree().process_frame
		assert_true(hud._menu.visible, t)
		assert_gt(hud._menu_body.get_child_count(), 0, t)
		hud._set_menu(false)
	run.progression.skill_points = 3
	assert_true(run.skills.owns("appraisal"))
	var lvl := run.skills.level("appraisal")
	assert_true(run.try_upgrade("appraisal"))
	assert_eq(run.skills.level("appraisal"), lvl + 1)
	assert_eq(run.progression.skill_points, 3 - lvl, "hinta = nykyinen taso")
	run.progression.skill_points = 0
	assert_false(run.try_upgrade("appraisal"), "ilman pisteitä ei kehity")


func test_menu_rebuild_leaves_only_one_content_at_a_time() -> void:
	hud._toggle_menu()
	await get_tree().process_frame
	hud._rebuild_menu_inner()
	assert_eq(hud._menu_body.get_child_count(), 1, "uudelleenrakennuksen jälkeen vain uusi sisältö (ei venähdystä)")


func test_inventory_hover_shows_item_details_with_tooltips() -> void:
	var run := GameState.run
	var id := str(DataDB.equipment["items"].keys()[0])
	run.equipment.bag.append(id)
	hud._toggle_menu()
	await get_tree().process_frame
	var cm := hud._menu_body.get_child(0) as CharacterMenu
	cm._show_item(id)
	assert_gt(cm._detail.get_child_count(), 2, "esineen tiedot sivulaatikossa")
	var flows := cm._detail.find_children("*", "HFlowContainer", true, false)
	assert_gt(flows.size(), 0)
	for l in (flows[0] as Node).get_children():
		assert_gt((l as Label).tooltip_text.length(), 0, "luvun vihje")


func test_evolution_menu_opens_even_without_directions() -> void:
	hud._try_open_evo()
	await get_tree().process_frame
	assert_true(hud._evo_menu.visible, "kehitysvalikko aukeaa aina")
	assert_gt(hud._evo_body.get_child_count(), 2)
	hud._set_evo(false)


func test_milestone_messages_show_a_big_banner() -> void:
	Events.message.emit("[Taso nousi: 2. Taitopisteitä käytettävissä: 1.]", "levelup")
	Events.message.emit("[Uusi taito saavutettu: Testi.]", "milestone")
	Events.message.emit("[Tavallinen viesti.]", "info")
	assert_not_null(hud._milestone_box, "virstanpylväsilmoituksen laatikko syntyy")
	assert_eq(hud._milestone_box.get_child_count(), 2, "vain tason nousu ja uusi taito saavat ison ilmoituksen")


func test_map_arrow_points_where_the_player_faces() -> void:
	GameState.world.flags["map"] = true
	for f in [0.0, 1.0, 2.5, -1.7]:
		hud.player.facing = f
		hud._toggle_map()
		await get_tree().process_frame
		var mv := hud._map.find_children("*", "MapView", true, false)[0] as MapView
		var fw := hud.player.forward()
		assert_almost_eq(mv.player_dir.x, fw.x, 0.001, "nuolen x, kulma %.1f" % f)
		assert_almost_eq(mv.player_dir.y, fw.z, 0.001, "nuolen z, kulma %.1f" % f)
		hud._toggle_map()
		await get_tree().process_frame
