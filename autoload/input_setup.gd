extends Node
## Rekisteröi toiminnot koodissa, jotta project.godot pysyy luettavana.


func _ready() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_key("sprint", KEY_SHIFT)
	_key("sneak", KEY_CTRL)   # hiipiminen on vaihtonappi: Ctrl päälle, Ctrl uudestaan pois
	_key("dodge", KEY_Q)
	_key("jump", KEY_SPACE)
	_key("stash", KEY_T)
	_key("throw", KEY_X)
	_key("gift", KEY_G)
	_key("threaten", KEY_H)
	_key("rest", KEY_Z)
	_key("retry", KEY_R)
	_key("retry", KEY_ENTER)
	_key("appraise", KEY_F)
	_key("interact", KEY_E)
	_key("evolve", KEY_V)
	_key("menu", KEY_TAB)
	_key("map", KEY_M)
	_key("skill_1", KEY_1)
	_key("skill_2", KEY_2)
	_key("skill_3", KEY_3)
	_key("skill_4", KEY_4)
	_key("skill_5", KEY_5)
	_mouse("attack_light", MOUSE_BUTTON_LEFT)
	_mouse("attack_heavy", MOUSE_BUTTON_RIGHT)
	KeyBindings.load_and_apply()   # asetuksissa muutetut näppäimet (user://keybindings.json) korvaavat oletukset

	Input.set_custom_mouse_cursor(UiStyle.make_cursor(), Input.CURSOR_ARROW, Vector2(3, 2))


func _exit_tree() -> void:
	Input.set_custom_mouse_cursor(null)


func _input(event: InputEvent) -> void:
	# Bugiraportti: "?"-merkki (F8 poistettu 25.11.); ei tekstikentässä kirjoitettaessa (nimet, bugiraportin teksti, näppäinmääritys)
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).unicode == 63:
		var fo := get_viewport().gui_get_focus_owner()
		if get_tree().root.has_node("BugPrompt") or BugPrompt.typing or KeybindList.capturing or fo is LineEdit or fo is TextEdit:
			return
		var prompt := BugPrompt.new()   # kuva otetaan ennen kenttää; peli pysähtyy, kunnes Enter tai Esc
		prompt.name = "BugPrompt"
		prompt.shot = BugReport.snapshot(get_tree())
		get_tree().root.add_child(prompt)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F11:
		Settings.toggle_fullscreen()
		get_viewport().set_input_as_handled()


func _key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventKey.new()
	e.physical_keycode = keycode
	InputMap.action_add_event(action, e)


func _mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventMouseButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)
