class_name KeybindList
extends VBoxContainer
## Näppäinasetukset: lista toiminnoista ja niiden näppäimistä. Napsauta näppäintä ja paina uutta näppäintä tai hiiren painiketta; Esc peruu.
## Kiinteät näppäimet (Esc, ?, F11) näytetään vain luettavina. Sama lista on aloitusnäytön ja pelin asetuksissa.

static var capturing := false   # kuuntelun aikana pelin pikanäppäimet (HUD) eivät reagoi

var _pairs := 1
var _listening := ""
var _buttons: Dictionary = {}
var _note: Label


func _init(pairs := 1) -> void:
	_pairs = pairs


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var grid := GridContainer.new()
	grid.columns = _pairs * 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 2)
	add_child(grid)
	for id in KeyBindings.action_ids():
		var l := Label.new()
		l.text = KeyBindings.label_of(id)
		l.theme_type_variation = &"SettingsText"
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		grid.add_child(l)
		var b := Button.new()
		b.theme_type_variation = &"SettingsButton"
		b.custom_minimum_size = Vector2(150, 32)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_color_override("font_color", Noir.TEXT)   # näppäin luettavana (valinta: hover/kuuntelu hiillosrivinä)
		var a: String = id
		b.pressed.connect(func() -> void: _start(a))
		grid.add_child(b)
		_buttons[id] = b
	if _pairs > 1 and KeyBindings.action_ids().size() % _pairs != 0:
		for _i in (_pairs - KeyBindings.action_ids().size() % _pairs) * 2:
			grid.add_child(Control.new())
	var fixed := GridContainer.new()
	fixed.columns = _pairs * 2
	fixed.add_theme_constant_override("h_separation", 24)
	fixed.add_theme_constant_override("v_separation", 2)
	add_child(fixed)
	for f in KeyBindings.FIXED:
		var fl := Label.new()
		fl.text = str(f[1])
		fl.theme_type_variation = &"SettingsText"
		fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fixed.add_child(fl)
		var fk := Label.new()
		fk.text = str(f[0])
		fk.theme_type_variation = &"SettingsText"
		fk.custom_minimum_size = Vector2(150, 0)
		fk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fixed.add_child(fk)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 24)
	add_child(foot)
	var reset := Button.new()
	reset.text = "Restore defaults"
	reset.theme_type_variation = &"SettingsButton"
	reset.focus_mode = Control.FOCUS_NONE
	reset.pressed.connect(func() -> void:
		_stop()
		KeyBindings.reset_all()
		_note.text = "Default keys restored."
		_refresh())
	foot.add_child(reset)
	_note = Label.new()
	_note.theme_type_variation = &"SettingsText"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(_note)
	_refresh()


func _exit_tree() -> void:
	capturing = false


func _refresh() -> void:
	for id in _buttons:
		var b: Button = _buttons[id]
		b.text = "Press a key…" if id == _listening else KeyBindings.key_name(id)


func _start(action: String) -> void:
	_listening = action
	capturing = true
	_note.text = "Press a new key or mouse button. Esc cancels."
	_refresh()


func _stop() -> void:
	_listening = ""
	capturing = false
	_refresh()


func _input(event: InputEvent) -> void:
	if _listening == "":
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_note.text = ""
		_stop()
		return
	var b := KeyBindings.binding_from_event(event)
	if b.is_empty():
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
			get_viewport().set_input_as_handled()   # varattu näppäin (?, F11) tai tuntematon painike: ei muuteta
		return
	get_viewport().set_input_as_handled()
	var swapped := KeyBindings.rebind(_listening, b)
	_note.text = "That key was bound to another action (%s): the actions swapped places." % swapped if swapped != "" else ""
	_stop()
