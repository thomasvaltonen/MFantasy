extends GutTest
## Aloitusnäyttö ja intro: valikko, Jatka vain jos maailma on, varoitus uuden maailman poistosta.

func before_each() -> void:
	Save.delete()
	WorldState.delete()
	GameState.world = null


func after_each() -> void:
	Save.delete()
	WorldState.delete()
	GameState.world = null


func _menu_texts(s: StartScreen) -> Array:
	var out := []
	for c in s._menu.get_children():
		if c is Button:
			out.append((c as Button).text)
	return out


func test_menu_without_world_has_no_continue() -> void:
	var s: StartScreen = load("res://ui/start_screen.tscn").instantiate()
	add_child_autofree(s)
	await get_tree().process_frame
	var t := _menu_texts(s)
	assert_false("Jatka" in t, "Jatka ei näy ilman maailmaa")
	for need in ["Uusi maailma", "Asetukset", "Tekijät", "Lopeta"]:
		assert_true(need in t, need)


func test_menu_with_world_shows_continue_and_warns_on_new_world() -> void:
	GameState.new_world(5)
	var s: StartScreen = load("res://ui/start_screen.tscn").instantiate()
	add_child_autofree(s)
	await get_tree().process_frame
	assert_true("Jatka" in _menu_texts(s))
	s._on_new_world()
	assert_not_null(s._confirm, "varoitus näytetään ennen poistoa")
	assert_false(Save.read().is_empty(), "maailmaa ei poistettu ennen vahvistusta")
	s._close_panels()
	assert_null(s._confirm)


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
