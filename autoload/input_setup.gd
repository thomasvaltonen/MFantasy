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
	_mouse("attack_light", MOUSE_BUTTON_LEFT)
	_mouse("attack_heavy", MOUSE_BUTTON_RIGHT)
	_setup_gamepad()


# --- Ohjain (22.11.): pelaaminen. Valikot käyttävät Godotin oletuksia (ui_accept = A, ui_cancel = B, suunnat/tikku), jotka toimivat sellaisinaan.
# Asettelu: vasen tikku liike, oikea tikku kamera, RB kevyt isku, RT raskas isku, LB juoksu (pidä), L3 hiipiminen (vaihto), R3 kartta,
# ristiohjain taidot 1-4 (ylös, oikea, alas, vasen), Back valikko, Start tauko.
# Kasvonapit (A, B, X, Y) ovat kaksikerroksiset: tavallinen kerros A hyppy, B väistö, X vuorovaikutus, Y arviointi;
# LT pohjassa A kätke, B uhkaile, X lepää, Y lahja, Back kehitys. Käännös tehdään _input:ssa (InputEventAction), jotta LT-kerros ei laukaise molempia.
const FACE_LAYERS := {
	JOY_BUTTON_A: ["jump", "stash"],
	JOY_BUTTON_B: ["dodge", "threaten"],
	JOY_BUTTON_X: ["interact", "rest"],
	JOY_BUTTON_Y: ["appraise", "gift"],
	JOY_BUTTON_BACK: ["menu", "evolve"],
}
const PAD_DEADZONE := 0.25
var _lt_held := false
var _pad_pressed := {}   # painike -> toiminto, jonka se käynnisti (vapautus samaan toimintoon)


func _setup_gamepad() -> void:
	_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_axis("look_left", JOY_AXIS_RIGHT_X, -1.0)
	_axis("look_right", JOY_AXIS_RIGHT_X, 1.0)
	_axis("look_up", JOY_AXIS_RIGHT_Y, -1.0)
	_axis("look_down", JOY_AXIS_RIGHT_Y, 1.0)
	for a in ["move_left", "move_right", "move_forward", "move_back", "look_left", "look_right", "look_up", "look_down"]:
		InputMap.action_set_deadzone(a, PAD_DEADZONE)
	_axis("attack_heavy", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	InputMap.action_set_deadzone("attack_heavy", 0.5)
	_btn("attack_light", JOY_BUTTON_RIGHT_SHOULDER)
	_btn("sprint", JOY_BUTTON_LEFT_SHOULDER)
	_btn("sneak", JOY_BUTTON_LEFT_STICK)
	_btn("map", JOY_BUTTON_RIGHT_STICK)
	_btn("skill_1", JOY_BUTTON_DPAD_UP)
	_btn("skill_2", JOY_BUTTON_DPAD_RIGHT)
	_btn("skill_3", JOY_BUTTON_DPAD_DOWN)
	_btn("skill_4", JOY_BUTTON_DPAD_LEFT)
	_btn("pause", JOY_BUTTON_START)
	_btn("retry", JOY_BUTTON_A)   # kuolemaruudusta palaaminen


func _pad_layers(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_TRIGGER_LEFT:
		_lt_held = event.axis_value > 0.5
	elif event is InputEventJoypadButton and FACE_LAYERS.has(event.button_index):
		var b: int = event.button_index
		if event.pressed:
			var act: String = FACE_LAYERS[b][1 if _lt_held else 0]
			_pad_pressed[b] = act
			_send_action(act, true)
		elif _pad_pressed.has(b):
			_send_action(_pad_pressed[b], false)
			_pad_pressed.erase(b)


func _send_action(action: String, pressed: bool) -> void:
	var a := InputEventAction.new()
	a.action = action
	a.pressed = pressed
	Input.parse_input_event(a)


func _input(event: InputEvent) -> void:
	_pad_layers(event)
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).physical_keycode == KEY_F8:
		if get_tree().root.has_node("BugPrompt"):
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


func _btn(action: String, button: JoyButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventJoypadButton.new()
	e.button_index = button
	InputMap.action_add_event(action, e)


func _axis(action: String, axis: JoyAxis, value: float) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	InputMap.action_add_event(action, e)
