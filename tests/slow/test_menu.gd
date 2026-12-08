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
	var id := "frenzy"
	var cost := int(run.defs[id]["buy"]["cost"])
	while run.progression.skill_points < cost and not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	var points_before := run.progression.skill_points
	assert_gte(points_before, cost)
	assert_true(id in run.skills.buyable(run.ctx()), "the purchase is unlocked")
	hud._menu_tab = "skills"
	hud._toggle_menu()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(hud._menu.visible)
	assert_true(get_tree().paused)

	var label := "Learn  %d p" % cost
	var buttons := hud._menu_body.find_children("*", "Button", true, false)
	var learn_buttons := buttons.filter(func(node: Node) -> bool: return (node as Button).text == label)
	assert_eq(learn_buttons.size(), 1, "the menu shows the purchase button")
	if learn_buttons.size() == 1:
		var learn := learn_buttons[0] as Button
		assert_false(learn.disabled)
		learn.pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		assert_true(run.skills.owns(id))
		assert_eq(run.progression.skill_points, points_before - cost)
		assert_eq(hud._menu_body.get_child_count(), 1, "the purchase rebuild leaves one menu")

	hud._toggle_menu()
	await get_tree().create_timer(0.8, true, false, true).timeout
	assert_false(hud._menu.visible)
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
	for t in ["inv", "skills"]:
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


func test_inventory_select_previews_stats_and_equips() -> void:
	var run := GameState.run
	var id := ""
	for k in DataDB.equipment["items"]:
		var d: Dictionary = DataDB.equipment["items"][k]
		if float(d.get("effects", {}).get("max_hp_add", 0.0)) > 0.0 and d["slot"] != "ring":
			id = k
			break
	run.equipment.bag.append(id)
	hud._toggle_menu()
	await get_tree().process_frame
	var iv := hud._menu_body.find_children("InventoryView", "", true, false)[0] as InventoryView
	assert_eq((hud._menu_body.find_children("Bag", "GridContainer", true, false)[0] as GridContainer).columns, InventoryView.COLUMNS)
	iv.select("bag", id)
	await get_tree().process_frame
	await get_tree().process_frame
	iv = hud._menu_body.find_children("InventoryView", "", true, false)[0] as InventoryView
	var hp: Array = iv.main_rows()[0]
	assert_gt(int(hp[2]), int(hp[1]), "HP:n esikatselu näyttää nousun")
	assert_eq(int(hp[3]), 1, "parannus")
	assert_false(run.equipment.worn.has(run.equipment.target_slot(id)), "esikatselu ei pue mitään")
	assert_eq(hud._menu_body.find_children("ReplaceTag", "", true, false).size(), 1, "kohdepaikka merkitty")
	for row in iv.effect_rows() + iv.main_rows():
		assert_gt(str(row[4]).length(), 0, "%s: selite hiirelle" % row[0])
	(hud._menu_body.find_children("Action", "Button", true, false)[0] as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(id in run.equipment.worn.values(), "painike pukee")
	iv = hud._menu_body.find_children("InventoryView", "", true, false)[0] as InventoryView
	assert_eq(int(iv.main_rows()[0][1]), int(hp[2]), "toteutunut HP vastaa esikatselua")
	hud._set_menu(false)


func test_evolution_menu_opens_even_without_directions() -> void:
	hud._try_open_evo()
	await get_tree().process_frame
	assert_true(hud._evo_menu.visible, "kehitysvalikko aukeaa aina")
	assert_gt(hud._evo_body.get_child(0).get_child_count(), 2)   # otsikko, sisältö ja painikkeet
	hud._set_evo(false)


func test_evolution_screen_previews_the_real_stats() -> void:
	var run := GameState.run
	run.form_id = "goblin_baby"
	run.form_history = ["goblin_baby"]
	run.progression.cap_override = int(run.forms["goblin_baby"]["level_cap"])
	for _i in 40:
		if run.progression.at_cap():
			break
		run.add_xp(run.progression.xp_needed() + 1.0)
	assert_true(run.can_evolve(), "tasokatossa on vaihtoehto")
	hud._try_open_evo()
	await get_tree().process_frame
	var view := hud._evo_body.find_children("EvolutionView", "", true, false)[0] as EvolutionView
	var id := EvolutionView.picked
	assert_ne(id, "", "ensimmäinen vaihtoehto on valittuna")
	assert_eq(view.find_children("Choice_" + id, "", true, false).size(), 1, "vaihtoehto on puussa")
	assert_false((view.find_children("Evolve", "Button", true, false)[0] as Button).disabled)
	var preview := run.preview_evolution(id)
	hud._set_evo(false)
	assert_true(run.evolve(id))
	for k in ["attack", "defense", "speed", "magic"]:
		assert_almost_eq(run.stat(k), float(preview[k]), 0.01, "%s: toteutunut vastaa esikatselua" % k)


func test_milestone_messages_show_a_big_banner() -> void:
	for _i in 4:
		await get_tree().process_frame   # maailman latauksen pitkä kehys ei saa kuluttaa ajastimia
	Events.message.emit("[Uusi taito saavutettu: Testi.]", "milestone")
	Events.message.emit("[Tavallinen viesti.]", "info")
	var waited := 0
	while hud._milestone_box == null and waited < 600:   # virstanpylväs näytetään viiveellä
		await get_tree().create_timer(0.05).timeout
		waited += 1
	assert_not_null(hud._milestone_box, "virstanpylväsilmoituksen laatikko syntyy")
	assert_eq(hud._milestone_box.get_child_count(), 1, "vain virstanpylväs saa ison ilmoituksen")


func test_big_announcements_take_turns_with_a_pause_between() -> void:
	for _i in 4:
		await get_tree().process_frame
	Events.message.emit("[Level up: 2. Skill points available: 1.]", "levelup")
	Events.message.emit("[Uusi taito saavutettu: Testi.]", "skill")
	var t := 0.0
	var level_seen := -1.0
	var skill_seen := -1.0
	var level_gone := -1.0
	while t < 15.0 and skill_seen < 0.0:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		var banner := hud._root.get_node_or_null("LevelBanner") != null
		var skill := hud._milestone_box != null and hud._milestone_box.get_child_count() > 0
		assert_false(banner and skill, "kaksi isoa ilmoitusta ei näy yhtä aikaa")
		if banner and level_seen < 0.0:
			level_seen = t
		if not banner and level_seen >= 0.0 and level_gone < 0.0:
			level_gone = t
		if skill and skill_seen < 0.0:
			skill_seen = t
		assert_true(hud.busy() or skill_seen >= 0.0, "ohjeet odottavat koko jonon ajan")
	assert_true(level_seen >= 0.0 and skill_seen > level_seen, "tapahtumisjärjestyksessä")
	assert_gte(skill_seen - level_gone, hud.ANNOUNCE_BREATHER_S - 0.3, "hiljainen hetki välissä")


## Tason nousu tulee aina ensin (3.12.): vaikka saman teon taito ilmoitettiin ennen sitä, ja saman hetken tavallinen viesti odottaa sen jälkeen.
func test_level_up_always_comes_first() -> void:
	for _i in 4:
		await get_tree().process_frame
	Events.message.emit("[Uusi taito saavutettu: Testi.]", "skill")
	Events.message.emit("[Tavallinen viesti samalta hetkeltä.]", "info")
	Events.message.emit("[Level up: 2. Skill points available: 1.]", "levelup")
	await get_tree().process_frame
	assert_not_null(hud._root.get_node_or_null("LevelBanner"), "tason nousu näkyy heti")
	assert_true(hud._milestone_box == null or hud._milestone_box.get_child_count() == 0, "taito odottaa")
	assert_false(hud._log_items.any(func(it: Dictionary) -> bool: return str(it["label"].text).contains("samalta hetkeltä")), "tavallinen viesti odottaa")
	var t := 0.0
	var info_seen := false
	var skill_seen := false
	while t < 15.0 and not (info_seen and skill_seen):
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		info_seen = info_seen or hud._log_items.any(func(it: Dictionary) -> bool: return is_instance_valid(it["label"]) and str(it["label"].text).contains("samalta hetkeltä"))
		skill_seen = skill_seen or (hud._milestone_box != null and hud._milestone_box.get_child_count() > 0)
	assert_true(info_seen, "tavallinen viesti näkyy tason nousun jälkeen")
	assert_true(skill_seen, "taito näkyy tason nousun jälkeen")


## Alussa evoluutio ensin (3.12.): kun vauva voi kehittyä, taitoilmoitukset odottavat eivätkä pidä HUD:ia varattuna (kehote ei viivästy).
func test_skill_news_wait_while_the_baby_can_evolve() -> void:
	for _i in 4:
		await get_tree().process_frame
	var run := GameState.run
	var form := run.form_id
	var lvl := run.progression.level
	var cap := run.progression.cap_override
	run.form_id = "goblin_baby"
	run.progression.cap_override = 2
	run.progression.level = 2
	if not run.can_evolve():
		run.form_id = form
		run.progression.cap_override = cap
		run.progression.level = lvl
		pending("vauvalla ei ole evoluutiota tässä maailmassa")
		return
	Events.message.emit("[Taito nousi tasolle 2]", "skill")
	for _i in 30:
		await get_tree().process_frame
	assert_false(hud.busy(), "taitoilmoitus ei pidä HUD:ia varattuna, kun evoluutio odottaa")
	assert_true(hud._milestone_box == null or hud._milestone_box.get_child_count() == 0, "taito odottaa evoluution jälkeen")
	run.form_id = form
	run.progression.cap_override = cap
	run.progression.level = lvl
	var t := 0.0
	var shown := false
	while t < 5.0 and not shown:
		await get_tree().create_timer(0.05).timeout
		t += 0.05
		shown = hud._milestone_box != null and hud._milestone_box.get_child_count() > 0
	assert_true(shown, "evoluution jälkeen taito näytetään")


func test_skills_tab_opens_merge_screen_and_merges() -> void:
	var run := GameState.run
	var rid := ""
	for id in run.defs:
		if run.defs[id].has("merge"):
			rid = id
			break
	for src in run.defs[rid]["merge"]["from"]:
		run.skills.grant(src, true)
		run.skills.owned[src]["level"] = int(run.defs[rid]["merge"]["level"])
	hud._menu_tab = "skills"
	hud._set_menu(true)
	await get_tree().process_frame
	var view := hud._menu_body.find_children("SkillsView", "", true, false)
	assert_eq(view.size(), 1, "uusi taitonäkymä")
	(hud._menu_body.find_children("MergeSkills", "", true, false)[0] as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(hud._menu_body.find_children("MergeView", "", true, false).size(), 1, "yhdistämisnäkymä aukeaa")
	var btn := hud._menu_body.find_children("Merge", "Button", true, false)[0] as Button
	assert_false(btn.disabled, "valmis resepti on valittuna")
	btn.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(run.skills.owns(rid), "yhdistetty taito saatiin")
	(hud._menu_body.find_children("Back", "Button", true, false)[0] as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(hud._menu_body.find_children("SkillsView", "", true, false).size(), 1, "takaisin taitoihin")
	hud._set_menu(false)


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

func test_tab_closes_every_window_and_settings_live_in_the_pause_menu() -> void:
	hud._toggle_pause()
	hud._show_pause_settings(true)
	await get_tree().process_frame
	assert_not_null(hud._pause.find_child("SettingsView", true, false), "asetukset taukovalikossa")
	hud._close_any_or_open_menu()
	assert_null(hud._pause, "Tab sulkee tauon")
	assert_false(get_tree().paused)
	GameState.world.flags["map"] = true
	hud._toggle_map()
	hud._close_any_or_open_menu()
	assert_null(hud._map, "Tab sulkee kartan")
	assert_false(hud._menu.visible, "kartan sulkeminen ei avaa valikkoa")
	hud._set_evo(true)
	hud._close_any_or_open_menu()
	assert_false(hud._evo_menu.visible, "Tab sulkee evoluutioruudun")
	hud._close_any_or_open_menu()
	assert_true(hud._menu.visible, "ilman avointa ruutua Tab avaa valikon")
	hud._close_any_or_open_menu()
	assert_false(hud._menu.visible)
