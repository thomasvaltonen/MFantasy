class_name KeyBindings
extends RefCounted
## Pelaajan muutettavat näppäinsidonnat (asetukset): oletukset, tallennus (user://keybindings.json) ja Input Mapin päivitys.
## Jokaisella toiminnolla on yksi näppäin tai hiiren painike. Jos valittu näppäin on jo toisella toiminnolla, toiminnot vaihtavat paikkaa.
## Kiinteät (ei muutettavissa): Esc (tauko, peruu), ? (bugiraportti), F11 (koko näyttö), R / Enter (kuolemaruudusta palaaminen).

const PATH := "user://keybindings.json"
static var path_override := ""

## [toiminto, nimi, oletus]; oletus on {"key": physical Key} tai {"mouse": MouseButton}
const ACTIONS := [
	["move_forward", "Forward", {"key": KEY_W}],
	["move_back", "Backward", {"key": KEY_S}],
	["move_left", "Left", {"key": KEY_A}],
	["move_right", "Right", {"key": KEY_D}],
	["sprint", "Run", {"key": KEY_SHIFT}],
	["sneak", "Sneak (toggle)", {"key": KEY_CTRL}],
	["jump", "Jump", {"key": KEY_SPACE}],
	["dodge", "Dodge", {"key": KEY_Q}],
	["attack_light", "Light attack", {"mouse": MOUSE_BUTTON_LEFT}],
	["attack_heavy", "Heavy attack", {"mouse": MOUSE_BUTTON_RIGHT}],
	["skill_1", "Skill 1", {"key": KEY_1}],
	["skill_2", "Skill 2", {"key": KEY_2}],
	["skill_3", "Skill 3", {"key": KEY_3}],
	["skill_4", "Skill 4", {"key": KEY_4}],
	["skill_5", "Skill 5", {"key": KEY_5}],
	["interact", "Eat / open", {"key": KEY_E}],
	["appraise", "Inspect", {"key": KEY_F}],
	["rest", "Rest", {"key": KEY_Z}],
	["zoom", "Inspect (hold)", {"key": KEY_C}],
	["stash", "Stash", {"key": KEY_T}],
	["throw", "Throw stone", {"key": KEY_X}],
	["gift", "Gift", {"key": KEY_G}],
	["threaten", "Threaten", {"key": KEY_H}],
	["hood", "Hood (on/off)", {"key": KEY_J}],
	["evolve", "Evolve", {"key": KEY_V}],
	["map", "Map", {"key": KEY_M}],
	["menu", "Menu", {"key": KEY_TAB}],
]
## Kiinteät näppäimet (näytetään asetuksissa vain luettavina): [näppäin, toiminto]
const FIXED := [["Esc", "Pause and cancel"], ["?", "Bug report"], ["F11", "Fullscreen"], ["R / Enter", "Restart after death"]]
const RESERVED := [KEY_ESCAPE, KEY_QUESTION, KEY_F11]

static var _custom: Dictionary = {}   # toiminto -> {"key": int} | {"mouse": int}
static var _loaded := false


static func _path() -> String:
	return path_override if path_override != "" else PATH


static func action_ids() -> Array:
	var out: Array = []
	for a in ACTIONS:
		out.append(a[0])
	return out


static func label_of(action: String) -> String:
	for a in ACTIONS:
		if a[0] == action:
			return a[1]
	return action


static func default_of(action: String) -> Dictionary:
	for a in ACTIONS:
		if a[0] == action:
			return a[2]
	return {}


## Tallennetut sidonnat levyltä ja Input Mapiin (kutsutaan käynnistyksessä, kun toiminnot on luotu).
static func load_and_apply() -> void:
	_custom = {}
	if FileAccess.file_exists(_path()):
		var f := FileAccess.open(_path(), FileAccess.READ)
		var parsed: Variant = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			for k in parsed:
				var b: Variant = parsed[k]
				if b is Dictionary and (b.has("key") or b.has("mouse")) and action_ids().has(str(k)):
					_custom[str(k)] = {"key": int(b["key"])} if b.has("key") else {"mouse": int(b["mouse"])}
	_loaded = true
	apply()


static func _ensure_loaded() -> void:
	if not _loaded:
		load_and_apply()


static func binding_of(action: String) -> Dictionary:
	_ensure_loaded()
	return _custom.get(action, default_of(action))


static func apply() -> void:
	for id in action_ids():
		_apply_action(id)


static func _apply_action(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for e in InputMap.action_get_events(action):
		if e is InputEventKey or e is InputEventMouseButton:
			InputMap.action_erase_event(action, e)
	var b := binding_of(action)
	if b.has("key"):
		var ek := InputEventKey.new()
		ek.physical_keycode = b["key"]
		InputMap.action_add_event(action, ek)
	elif b.has("mouse"):
		var em := InputEventMouseButton.new()
		em.button_index = b["mouse"]
		InputMap.action_add_event(action, em)


static func _save() -> void:
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_custom, "  "))


## Tapahtumasta sidonta tai tyhjä sanakirja, jos tapahtuma ei kelpaa sidonnaksi (varatut näppäimet, vapautus, kiertokelaus).
static func binding_from_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey and event.pressed and not event.echo:
		var code := int(event.physical_keycode) if int(event.physical_keycode) != 0 else int(event.keycode)
		if code == 0 or RESERVED.has(code):
			return {}
		return {"key": code}
	if event is InputEventMouseButton and event.pressed:
		var bi := int(event.button_index)
		if bi in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_XBUTTON1, MOUSE_BUTTON_XBUTTON2]:
			return {"mouse": bi}
	return {}


## Vaihtaa toiminnon sidonnan. Jos sidonta oli toisella toiminnolla, se saa tämän toiminnon vanhan sidonnan. Palauttaa vaihdetun toiminnon nimen (tai "").
static func rebind(action: String, b: Dictionary) -> String:
	_ensure_loaded()
	if b.is_empty() or not action_ids().has(action):
		return ""
	var old := binding_of(action)
	var swapped := ""
	for other in action_ids():
		if other != action and binding_of(other) == b:
			_custom[other] = old
			_apply_action(other)
			swapped = label_of(other)
	_custom[action] = b
	_apply_action(action)
	_save()
	return swapped


static func reset(action: String) -> void:
	_ensure_loaded()
	_custom.erase(action)
	apply()
	_save()


static func reset_all() -> void:
	_custom = {}
	_loaded = true
	apply()
	_save()


static func is_default(action: String) -> bool:
	return binding_of(action) == default_of(action)


static func binding_text(b: Dictionary) -> String:
	if b.has("mouse"):
		match int(b["mouse"]):
			MOUSE_BUTTON_LEFT: return "Mouse left"
			MOUSE_BUTTON_RIGHT: return "Mouse right"
			MOUSE_BUTTON_MIDDLE: return "Mouse middle"
			MOUSE_BUTTON_XBUTTON1: return "Mouse side 1"
			MOUSE_BUTTON_XBUTTON2: return "Mouse side 2"
		return "Mouse"
	if b.has("key"):
		var code := int(b["key"])
		if code == KEY_SPACE:
			return "Space"
		var layout := DisplayServer.keyboard_get_keycode_from_physical(code as Key) if DisplayServer.get_name() != "headless" else 0
		var s := OS.get_keycode_string((layout if int(layout) != 0 else code) as Key)
		return s if s != "" else "?"
	return "?"


static func key_name(action: String) -> String:
	return binding_text(binding_of(action))


## Lyhyt nimi (enintään 4 merkkiä) pieneen ruutuun, esim. pikapalkin näppäinruutu.
const SHORT_KEYS := {
	KEY_SPACE: "SPC", KEY_SHIFT: "SHFT", KEY_CTRL: "CTRL", KEY_ALT: "ALT", KEY_META: "WIN", KEY_MENU: "MENU",
	KEY_TAB: "TAB", KEY_ENTER: "ENT", KEY_BACKSPACE: "BKSP", KEY_CAPSLOCK: "CAPS", KEY_INSERT: "INS", KEY_DELETE: "DEL",
	KEY_HOME: "HOME", KEY_END: "END", KEY_PAGEUP: "PGUP", KEY_PAGEDOWN: "PGDN",
	KEY_UP: "UP", KEY_DOWN: "DOWN", KEY_LEFT: "LEFT", KEY_RIGHT: "RGHT",
	KEY_NUMLOCK: "NUM", KEY_SCROLLLOCK: "SCRL", KEY_PAUSE: "PAUS", KEY_PRINT: "PRT",
	KEY_KP_0: "N0", KEY_KP_1: "N1", KEY_KP_2: "N2", KEY_KP_3: "N3", KEY_KP_4: "N4", KEY_KP_5: "N5", KEY_KP_6: "N6", KEY_KP_7: "N7", KEY_KP_8: "N8", KEY_KP_9: "N9",
	KEY_KP_ADD: "N+", KEY_KP_SUBTRACT: "N-", KEY_KP_MULTIPLY: "N*", KEY_KP_DIVIDE: "N/", KEY_KP_PERIOD: "N.", KEY_KP_ENTER: "NENT",
}
const SHORT_MOUSE := {MOUSE_BUTTON_LEFT: "LMB", MOUSE_BUTTON_RIGHT: "RMB", MOUSE_BUTTON_MIDDLE: "MMB", MOUSE_BUTTON_XBUTTON1: "M4", MOUSE_BUTTON_XBUTTON2: "M5"}


static func short_text(b: Dictionary) -> String:
	if b.has("mouse"):
		return str(SHORT_MOUSE.get(int(b["mouse"]), "MB"))
	if not b.has("key"):
		return "?"
	var code := int(b["key"])
	if SHORT_KEYS.has(code):
		return SHORT_KEYS[code]
	if DisplayServer.get_name() != "headless":
		var layout := int(DisplayServer.keyboard_get_keycode_from_physical(code as Key))
		if layout != 0:
			code = layout   # näppäimistöasettelun mukainen merkki
	if code > KEY_SPACE and code < KEY_SPECIAL:
		return String.chr(code).to_upper()   # merkkinäppäimet merkkinä ("-" eikä "Minus")
	var s := OS.get_keycode_string(code as Key)
	return s.left(4).to_upper() if s != "" else "?"


static func short_name(action: String) -> String:
	return short_text(binding_of(action))


## "[E]"-tyyppiset vihjeet (kehotteet) muutetaan seuraamaan valittuja näppäimiä: "[E] Syö" -> "[X] Syö", jos syönti on siirretty X:ään.
static func localize(text: String) -> String:
	if not text.contains("["):
		return text
	var out := text
	for a in ACTIONS:
		var d := binding_text(a[2])
		var cur := key_name(a[0])
		if d != cur and out.contains("[" + d + "]") and d.length() <= 3:
			out = out.replace("[" + d + "]", "[" + cur + "]")
	return out
