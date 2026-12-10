class_name DialoguePanel
extends PanelContainer
## Dialogue window (noir theme, standard window panel): speaker, text, numbered choices (click or keys 1-9, Esc leaves). The world keeps running while it is open (the player's controls are held, see
## Player._talking); being hit or dying closes it. `pause_game` is for callers that need the old pause.

signal closed

const GROUP := "dialogue_open"

var dialogue: Dialogue
var _box: VBoxContainer


static func open(parent: Control, dialogue_id: String, speaker_name: String = "", pause_game: bool = false) -> DialoguePanel:
	var p := DialoguePanel.new()
	p.dialogue = Dialogue.new(dialogue_id)
	if speaker_name == "":
		speaker_name = p.dialogue.speaker()
	p.name = "DialoguePanel"
	p.add_to_group(GROUP)
	Events.took_damage.connect(p._on_took_damage)
	Events.player_died.connect(p._on_player_died)
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -360.0
	p.offset_right = 360.0
	p.offset_bottom = -64.0
	p.offset_top = -64.0
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	parent.add_child(p)
	p._build(speaker_name)
	UiFx.open_safe.call_deferred(p)
	if pause_game:
		parent.get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	p.set_meta("pause_game", pause_game)
	return p


func _on_took_damage(_type: String, _amount: float) -> void:
	close()


func _on_player_died(_cause: String) -> void:
	close()


func _build(speaker_name: String) -> void:
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", UiStyle.SP2)
	add_child(_box)
	_refresh(speaker_name)


func _refresh(speaker_name: String = "") -> void:
	if speaker_name == "" and _box.get_child_count() > 0:
		speaker_name = (_box.get_child(0) as Label).text
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	var who := Label.new()
	who.text = speaker_name
	who.theme_type_variation = &"TitleLabel"
	who.add_theme_font_size_override("font_size", UiStyle.F_SUB)
	who.add_theme_color_override("font_color", UiStyle.GOLD)
	_box.add_child(who)
	_box.add_child(HSeparator.new())
	var t := Label.new()
	t.text = dialogue.text()
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size.x = 680
	t.add_theme_font_size_override("font_size", UiStyle.F_BODY)
	t.add_theme_color_override("font_color", UiStyle.TEXT)
	_box.add_child(t)
	t.modulate.a = 0.0   # each new line arrives; the choices are usable at once
	t.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).tween_property(t, "modulate:a", 1.0, 0.2)
	Sfx.play("talk", 0.1, 0.0, 0.75 + float(absi(hash(speaker_name)) % 60) / 100.0)   # every speaker has their own pitch
	var ch := dialogue.choices()
	if ch.is_empty():
		var b := Button.new()
		b.text = "[Esc] Leave"
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(close)
		_box.add_child(b)
		return
	for i in ch.size():
		var b := Button.new()
		b.text = "%d. %s" % [i + 1, str(ch[i]["text"])]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(_pick.bind(i))
		_box.add_child(b)


func _pick(i: int) -> void:
	dialogue.choose(i)
	if dialogue.ended:
		close()
	else:
		_refresh()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var k := (event as InputEventKey).keycode
	if k == KEY_ESCAPE or event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		close()
	elif k >= KEY_1 and k <= KEY_9:
		get_viewport().set_input_as_handled()
		Sfx.play("ui_click", 0.05)
		_pick(k - KEY_1)


func close() -> void:
	if not is_inside_tree():
		return
	if bool(get_meta("pause_game", false)):
		get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Sfx.play("ui_close")
	closed.emit()
	queue_free()
