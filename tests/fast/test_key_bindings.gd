extends GutTest
## Näppäinasetukset: oletukset, uudelleenmääritys, vaihto ristiriidassa, tallennus ja palautus (core/key_bindings.gd).

func before_each() -> void:
	KeyBindings.path_override = "user://test_keybindings.json"
	KeyBindings.reset_all()


func after_each() -> void:
	KeyBindings.reset_all()
	if FileAccess.file_exists("user://test_keybindings.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_keybindings.json"))
	KeyBindings.path_override = ""


func _key_event(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	return e


func _action_has_key(action: String, code: Key) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode == code:
			return true
	return false


func test_every_action_has_a_default_and_an_input_map_event() -> void:
	for id in KeyBindings.action_ids():
		assert_true(InputMap.has_action(id), "toiminto puuttuu: %s" % id)
		assert_false(KeyBindings.default_of(id).is_empty(), "oletus puuttuu: %s" % id)
		assert_ne(KeyBindings.key_name(id), "?", "nimi puuttuu: %s" % id)


func test_rebind_replaces_the_old_key_and_persists() -> void:
	var swapped := KeyBindings.rebind("interact", KeyBindings.binding_from_event(_key_event(KEY_B)))
	assert_eq(swapped, "", "vapaa näppäin ei vaihda mitään")
	assert_true(_action_has_key("interact", KEY_B))
	assert_false(_action_has_key("interact", KEY_E), "vanha näppäin poistuu")
	KeyBindings.load_and_apply()   # uudelleenlataus levyltä
	assert_true(_action_has_key("interact", KEY_B), "sidonta säilyy tallennuksessa")


func test_conflict_swaps_the_two_actions() -> void:
	var swapped := KeyBindings.rebind("interact", {"key": KEY_T})   # T oli "Stash"
	assert_eq(swapped, KeyBindings.label_of("stash"))
	assert_true(_action_has_key("interact", KEY_T))
	assert_true(_action_has_key("stash", KEY_E), "Kätke sai Syö / avaa -toiminnon vanhan näppäimen")


func test_reserved_keys_and_releases_are_not_bindable() -> void:
	assert_true(KeyBindings.binding_from_event(_key_event(KEY_ESCAPE)).is_empty())
	assert_true(KeyBindings.binding_from_event(_key_event(KEY_QUESTION)).is_empty())
	var up := _key_event(KEY_B)
	up.pressed = false
	assert_true(KeyBindings.binding_from_event(up).is_empty(), "vapautus ei kelpaa")


func test_mouse_binding_and_reset() -> void:
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_MIDDLE
	mb.pressed = true
	KeyBindings.rebind("dodge", KeyBindings.binding_from_event(mb))
	assert_eq(KeyBindings.key_name("dodge"), "Mouse middle")
	KeyBindings.reset_all()
	assert_true(_action_has_key("dodge", KEY_Q), "palautus asettaa oletuksen")
	assert_true(KeyBindings.is_default("dodge"))


func test_prompt_text_follows_the_chosen_keys() -> void:
	KeyBindings.rebind("interact", {"key": KEY_B})
	assert_eq(KeyBindings.localize("[E] Syö: Kiviaines   [T] Ota talteen"), "[B] Syö: Kiviaines   [T] Ota talteen")
