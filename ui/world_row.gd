class_name WorldRow
extends PanelContainer
## Yksi maailma omassa laatikossaan (Pelaa-valikko). Hiiri laatikon päällä: laatikko korostuu ja nimen viereen tulee kynäkuvake.
## Klikkaus nimeen avaa nimen muokattavaksi paikallaan: Enter tallentaa, Esc peruu, tyhjää nimeä ei hyväksytä. Erillistä nimeämisikkunaa ei ole.

signal continue_pressed
signal delete_pressed

var world_id := ""
var world_name := ""
var last_played := ""
var _name_btn: Button
var _edit: LineEdit
var _pencil: Control
var _info: Label
var _hover := false
var editing := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_apply_style()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	_name_btn = Button.new()   # litteä nappi: klikkaus nimeen avaa muokkauksen
	_name_btn.flat = true
	_name_btn.text = world_name
	_name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name_btn.focus_mode = Control.FOCUS_NONE
	_name_btn.mouse_default_cursor_shape = Control.CURSOR_IBEAM
	_name_btn.add_theme_font_size_override("font_size", 20)
	_name_btn.add_theme_color_override("font_color", UiStyle.TEXT)
	_name_btn.add_theme_color_override("font_hover_color", UiStyle.GOLD)
	_name_btn.pressed.connect(begin_edit)
	left.add_child(_name_btn)
	_pencil = PencilIcon.new()
	_pencil.visible = false
	left.add_child(_pencil)
	_edit = LineEdit.new()
	_edit.visible = false
	_edit.max_length = 40
	_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_edit.custom_minimum_size = Vector2(0, 40)
	_edit.text_submitted.connect(func(_t: String) -> void: commit())
	_edit.gui_input.connect(_on_edit_input)
	left.add_child(_edit)
	_info = Label.new()
	_info.text = last_played
	_info.add_theme_color_override("font_color", UiStyle.MUTED)
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_info)
	var cont := Button.new()
	cont.text = "Jatka"
	cont.custom_minimum_size = Vector2(110, 40)
	cont.pressed.connect(func() -> void: continue_pressed.emit())
	row.add_child(cont)
	var del := Button.new()
	del.text = "Poista"
	del.custom_minimum_size = Vector2(110, 40)
	del.pressed.connect(func() -> void: delete_pressed.emit())
	row.add_child(del)
	mouse_entered.connect(func() -> void: _set_hover(true))
	mouse_exited.connect(func() -> void: _set_hover(false))


func continue_button() -> Button:
	return find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text == "Jatka")[0]


func _set_hover(v: bool) -> void:
	_hover = v
	_pencil.visible = v and not editing
	_apply_style()


func _apply_style() -> void:
	var s := UiStyle.box(Color(0.16, 0.12, 0.09, 1.0) if _hover or editing else Color(0.10, 0.08, 0.07, 1.0), UiStyle.GOLD if _hover or editing else UiStyle.CARD_BORDER, 2 if _hover or editing else 1, 6, 8)
	add_theme_stylebox_override("panel", s)


func begin_edit() -> void:
	if editing:
		return
	editing = true
	_name_btn.visible = false
	_pencil.visible = false
	_edit.text = world_name
	_edit.visible = true
	_edit.grab_focus()
	_edit.select_all()
	_apply_style()


func commit() -> void:
	var n := _edit.text.strip_edges().left(40)
	if n == "":
		_edit.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))   # tyhjää nimeä ei hyväksytä: kenttä pysyy auki
		_edit.placeholder_text = "Nimi ei voi olla tyhjä"
		return
	_edit.remove_theme_color_override("font_color")
	if n != world_name and Worlds.rename(world_id, n):
		world_name = n
	_end_edit()


func cancel() -> void:
	_edit.remove_theme_color_override("font_color")
	_end_edit()


func _end_edit() -> void:
	editing = false
	_edit.visible = false
	_name_btn.text = world_name
	_name_btn.visible = true
	_pencil.visible = _hover
	_apply_style()


func _on_edit_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and (ev as InputEventKey).keycode == KEY_ESCAPE:
		cancel()
		_edit.accept_event()


## Pieni kynäkuvake (piirretty, ei fonttiriippuvainen).
class PencilIcon extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(22, 22)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER

	func _draw() -> void:
		var body := PackedVector2Array([Vector2(15, 3), Vector2(19, 7), Vector2(8, 18), Vector2(3.5, 19.5), Vector2(5, 15)])
		draw_colored_polygon(body, UiStyle.GOLD)
		draw_polyline(PackedVector2Array([Vector2(15, 3), Vector2(19, 7), Vector2(8, 18), Vector2(3.5, 19.5), Vector2(5, 15), Vector2(15, 3)]), Color(0.2, 0.12, 0.05), 1.2)
		draw_line(Vector2(12.5, 5.5), Vector2(16.5, 9.5), Color(0.2, 0.12, 0.05), 1.2)
