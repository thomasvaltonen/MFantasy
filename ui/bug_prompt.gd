class_name BugPrompt
extends CanvasLayer
## F8: peli pysähtyy ja lyhyt tekstikenttä aukeaa. Enter tallentaa raportin tekstin kanssa, Esc ilman tekstiä.

static var typing := false   # kirjoitettaessa pelin näppäinkomennot (HUD:n valikot ym.) eivät reagoi
var shot: Image
var _edit: LineEdit
var _was_paused := false
var _mouse := Input.MOUSE_MODE_VISIBLE


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_was_paused = get_tree().paused
	typing = true
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiStyle.make_theme()
	add_child(root)
	UiFx.watch(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"HudPlate"
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(640, 0)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(panel)
	UiFx.shadow(panel)
	UiFx.open.call_deferred(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := Label.new()
	title.text = "Bugiraportti"
	title.add_theme_font_override("font", UiStyle.title_font())
	title.add_theme_font_size_override("font_size", UiStyle.F_SUB)
	title.add_theme_color_override("font_color", UiStyle.GOLD)
	v.add_child(title)
	_edit = LineEdit.new()
	_edit.placeholder_text = "Kerro lyhyesti, mitä näet (Enter tallentaa, Esc tallentaa ilman tekstiä)"
	_edit.custom_minimum_size = Vector2(600, 36)
	v.add_child(_edit)
	_edit.grab_focus.call_deferred()
	_edit.text_submitted.connect(func(t: String) -> void: _finish(t))


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_finish("")


func _finish(text: String) -> void:
	var dir := BugReport.capture(get_tree(), text.strip_edges(), shot)
	Events.message.emit("[Bugiraportti tallennettu: %s]" % dir.get_file() if dir != "" else "[Bugiraportin tallennus epäonnistui.]", "system")
	typing = false
	Input.mouse_mode = _mouse
	get_tree().paused = _was_paused
	queue_free()


func _exit_tree() -> void:
	typing = false
