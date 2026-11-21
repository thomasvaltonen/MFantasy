extends GutTest
## Ohjaintuki (pelaaminen): Input Mapin ohjaintapahtumat ja kasvonappien LT-kerros (tools: autoload/input_setup.gd).

func _has_pad_event(action: String) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton or e is InputEventJoypadMotion:
			return true
	return false


func _pad_button(button: JoyButton, pressed: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	Input.parse_input_event(e)


func _lt(value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = JOY_AXIS_TRIGGER_LEFT
	e.axis_value = value
	Input.parse_input_event(e)


func after_each() -> void:
	Input.flush_buffered_events()
	for a in ["jump", "stash", "dodge", "threaten", "interact", "rest", "appraise", "gift", "menu", "evolve"]:
		Input.action_release(a)
	_lt(0.0)


func test_every_gameplay_action_has_a_gamepad_binding() -> void:
	# kasvonapit ja Back toimivat kerroksen kautta (ei suoria tapahtumia), muut suoraan Input Mapissa
	for a in ["move_left", "move_right", "move_forward", "move_back", "look_left", "look_right", "look_up", "look_down",
			"attack_light", "attack_heavy", "sprint", "sneak", "map", "skill_1", "skill_2", "skill_3", "skill_4", "pause", "retry"]:
		assert_true(InputMap.has_action(a) and _has_pad_event(a), "ohjainsidonta puuttuu: %s" % a)
	for b in InputSetup.FACE_LAYERS:
		assert_eq((InputSetup.FACE_LAYERS[b] as Array).size(), 2, "kaksi kerrosta painikkeelle %d" % b)


func test_face_buttons_use_base_layer_without_lt() -> void:
	_pad_button(JOY_BUTTON_X, true)
	await get_tree().process_frame
	assert_true(Input.is_action_pressed("interact"), "X: vuorovaikutus")
	assert_false(Input.is_action_pressed("rest"), "X ilman LT:tä ei lepää")
	_pad_button(JOY_BUTTON_X, false)
	await get_tree().process_frame
	assert_false(Input.is_action_pressed("interact"), "vapautus vapauttaa toiminnon")


func test_lt_selects_alternate_layer_and_releases_the_same_action() -> void:
	_lt(1.0)
	await get_tree().process_frame
	_pad_button(JOY_BUTTON_X, true)
	await get_tree().process_frame
	assert_true(Input.is_action_pressed("rest"), "LT + X: lepo")
	assert_false(Input.is_action_pressed("interact"), "LT + X ei vuorovaikuta")
	_lt(0.0)   # LT vapautetaan ennen X:ää: vapautuksen pitää silti sulkea lepo
	await get_tree().process_frame
	_pad_button(JOY_BUTTON_X, false)
	await get_tree().process_frame
	assert_false(Input.is_action_pressed("rest"), "lepo vapautuu, vaikka LT vapautui ensin")
