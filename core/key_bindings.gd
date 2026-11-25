class_name KeyBindings
extends RefCounted
## Pelaajan muutettavat näppäinsidonnat (asetukset): oletukset, tallennus (user://keybindings.json) ja Input Mapin päivitys.
## Jokaisella toiminnolla on yksi näppäin tai hiiren painike. Jos valittu näppäin on jo toisella toiminnolla, toiminnot vaihtavat paikkaa.
## Kiinteät (ei muutettavissa): Esc (tauko, peruu), ? (bugiraportti), F11 (koko näyttö), R / Enter (kuolemaruudusta palaaminen).

const PATH := "user://keybindings.json"
static var path_override := ""

## [toiminto, nimi, oletus]; oletus on {"key": physical Key} tai {"mouse": MouseButton}
const ACTIONS := [
	["move_forward", "Eteen", {"key": KEY_W}],
	["move_back", "Taakse", {"key": KEY_S}],
	["move_left", "Vasemmalle", {"key": KEY_A}],
	["move_right", "Oikealle", {"key": KEY_D}],
	["sprint", "Juoksu", {"key": KEY_SHIFT}],
	["sneak", "Hiipiminen (vaihto)", {"key": KEY_CTRL}],
	["jump", "Hyppy", {"key": KEY_SPACE}],
	["dodge", "Väistö", {"key": KEY_Q}],
	["attack_light", "Kevyt isku", {"mouse": MOUSE_BUTTON_LEFT}],
	["attack_heavy", "Raskas isku", {"mouse": MOUSE_BUTTON_RIGHT}],
	["skill_1", "Taito 1", {"key": KEY_1}],
	["skill_2", "Taito 2", {"key": KEY_2}],
	["skill_3", "Taito 3", {"key": KEY_3}],
	["skill_4", "Taito 4", {"key": KEY_4}],
	["interact", "Syö / avaa", {"key": KEY_E}],
	["appraise", "Arvioi", {"key": KEY_F}],
	["rest", "Lepää", {"key": KEY_Z}],
	["zoom", "Tarkka katselu (pidä)", {"key": KEY_C}],
	["stash", "Kätke", {"key": KEY_T}],
	["gift", "Lahja", {"key": KEY_G}],
	["threaten", "Uhkaile", {"key": KEY_H}],
	["evolve", "Kehity", {"key": KEY_V}],
	["map", "Kartta", {"key": KEY_M}],
	["menu", "Valikko", {"key": KEY_TAB}],
]
## Kiinteät näppäimet (näytetään asetuksissa vain luettavina): [näppäin, toiminto]
const FIXED := [["Esc", "Tauko ja peruminen"], ["?", "Bugiraportti"], ["F11", "Koko näyttö"], ["R / Enter", "Paluu lepopaikkaan kuoleman jälkeen"]]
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
			MOUSE_BUTTON_LEFT: return "Hiiri vas."
			MOUSE_BUTTON_RIGHT: return "Hiiri oik."
			MOUSE_BUTTON_MIDDLE: return "Hiiri keski"
			MOUSE_BUTTON_XBUTTON1: return "Hiiri sivu 1"
			MOUSE_BUTTON_XBUTTON2: return "Hiiri sivu 2"
		return "Hiiri"
	if b.has("key"):
		var code := int(b["key"])
		if code == KEY_SPACE:
			return "Väli"
		var layout := DisplayServer.keyboard_get_keycode_from_physical(code as Key) if DisplayServer.get_name() != "headless" else 0
		var s := OS.get_keycode_string((layout if int(layout) != 0 else code) as Key)
		return s if s != "" else "?"
	return "?"


static func key_name(action: String) -> String:
	return binding_text(binding_of(action))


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
