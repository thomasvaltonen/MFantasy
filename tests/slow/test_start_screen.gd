extends GutTest
## Aloitusnäyttö ja intro: valikko, Jatka vain jos maailma on, varoitus uuden maailman poistosta.

const TEST_ROOT := "user://test_worlds/"


func before_each() -> void:
	Worlds.clear_selection()
	_wipe()
	GameState.world = null


func after_each() -> void:
	_wipe()
	Worlds.clear_selection()
	GameState.world = null


## Testit käyttävät omaa maailmakansiota (ei kosketa pelaajan oikeita maailmoja).
func _wipe() -> void:
	for id in Worlds.ids():
		if id.begins_with("t_"):
			Worlds.delete(id)


func _menu_texts(s: StartScreen) -> Array:
	var out := []
	for c in s._menu.get_children():
		if c is Button:
			out.append((c as Button).text)
	return out


func _make_world(id: String, world_name: String, seed_v: int) -> void:
	Worlds.select(id)
	var w := WorldState.create(seed_v, "r1")
	w.name = world_name
	w.write()
	Worlds.clear_selection()


func test_main_menu_has_play_test_settings_credits_quit() -> void:
	var s: StartScreen = load("res://ui/start_screen.tscn").instantiate()
	add_child_autofree(s)
	await get_tree().process_frame
	var title_found := false
	for label in s.find_children("*", "Label", true, false):
		if (label as Label).text == "GORBAVE":
			title_found = true
	assert_true(title_found, "aloitusnäytössä näkyy pelin nimi")
	var t := _menu_texts(s)
	assert_eq(t[0], "Play")
	assert_false("Continue" in t, "Jatka ei ole päävalikossa (se on maailmalistassa)")
	assert_false("New world" in t)
	for need in ["Settings", "Credits", "Quit"]:
		assert_true(need in t, need)
	assert_eq("Test" in t, OS.is_debug_build(), "Testaa näkyy vain kehitysversiossa")


func test_play_lists_worlds_and_delete_asks_confirmation() -> void:
	_make_world("t_a", "Koemaailma A", 3)
	_make_world("t_b", "Koemaailma B", 1)
	var s: StartScreen = load("res://ui/start_screen.tscn").instantiate()
	add_child_autofree(s)
	await get_tree().process_frame
	s._show_play()
	assert_not_null(s._panel)
	var text := ""
	for l in s._panel.find_children("*", "Label", true, false):
		text += (l as Label).text + "
"
	for b in s._panel.find_children("*", "Button", true, false):
		text += (b as Button).text + "
"   # maailman nimi on litteä nappi (klikkaus avaa muokkauksen)
	assert_true("Koemaailma A" in text, "maailman nimi näkyy")
	assert_true("Koemaailma B" in text)
	var btns: Array = []
	for b in s._panel.find_children("*", "Button", true, false):
		btns.append((b as Button).text)
	for need in ["Continue", "Delete", "New world"]:
		assert_true(need in btns, need)
	s._confirm_delete("t_a", "Koemaailma A")
	assert_not_null(s._confirm, "poisto varmistetaan")
	assert_true("t_a" in Worlds.ids(), "maailmaa ei poistettu ennen vahvistusta")
	Worlds.delete("t_a")
	assert_false("t_a" in Worlds.ids())
	assert_true("t_b" in Worlds.ids(), "toinen maailma säilyy")


func test_worlds_are_independent_saves() -> void:
	_make_world("t_x", "X", 2)
	_make_world("t_y", "Y", 5)
	Worlds.select("t_x")
	assert_eq(WorldState.read().world_seed, 2)
	Worlds.select("t_y")
	assert_eq(WorldState.read().world_seed, 5, "jokaisella maailmalla oma tallennus")
	Worlds.clear_selection()


func test_credits_panel_shows_credits_file() -> void:
	var s: StartScreen = load("res://ui/start_screen.tscn").instantiate()
	add_child_autofree(s)
	await get_tree().process_frame
	s._show_credits()
	assert_not_null(s._panel)
	var found := false
	for l in s._panel.find_children("*", "Label", true, false):
		if "CC0" in (l as Label).text:
			found = true
	assert_true(found, "Tekijät-ruudussa on pelin tekijäluettelo (CREDITS_GAME.md)")


func test_intro_requires_holding_to_skip() -> void:
	var i: Intro = load("res://ui/intro.tscn").instantiate()
	add_child_autofree(i)
	await get_tree().process_frame
	# yksi painallus ja vapautus ei ohita
	var press := InputEventKey.new()
	press.physical_keycode = KEY_SPACE
	press.pressed = true
	i._input(press)
	i._update_skip(0.2)
	var rel := InputEventKey.new()
	rel.physical_keycode = KEY_SPACE
	rel.pressed = false
	i._input(rel)
	i._update_skip(0.2)
	assert_false(i._done, "lyhyt painallus ei ohita introa")
	assert_lt(i._hold, i.SKIP_HOLD)
	assert_eq(i._label.modulate.a, 0.0)


func test_start_camera_route_stays_in_open_air() -> void:
	var def := DataDB.region_def(str(DataDB.regions["start_region"]))
	var pts := StartScreen.camera_route_points(def)
	assert_gt(pts.size(), 12, "reitti kulkee halleja ja tunneleita pitkin")
	var sdf := CaveSdf.new(def["cave"])
	var c := StartScreen.make_curve(StartScreen.refine_points(pts, sdf))
	var worst := INF
	var d := 0.0
	while d < c.get_baked_length():
		var p := c.sample_baked(d, true)
		worst = minf(worst, -float(sdf.air(p)))
		d += 0.5
	assert_gt(worst, 0.9, "kamera pysyy vähintään 0,9 m:n päässä kivestä koko reitin (pienin etäisyys %.2f m)" % worst)
