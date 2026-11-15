class_name Hud
extends CanvasLayer
## HP- ja Stamina-palkit sekä kuolemaruutu.

var player: Player
var _hp_fill: ColorRect
var _hp_ghost: ColorRect
var _st_fill: ColorRect
var _death_panel: Control
var _death_label: Label
var _dead := false

const BAR_W := 280.0


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_hp_ghost = _bar(root, Vector2(24, 24), Vector2(BAR_W, 18), Color(0.55, 0.45, 0.1), true)
	_hp_fill = _bar(root, Vector2(24, 24), Vector2(BAR_W, 18), Color(0.75, 0.12, 0.12), false)
	_st_fill = _bar(root, Vector2(24, 48), Vector2(BAR_W, 9), Color(0.3, 0.75, 0.3), true)

	var help := Label.new()
	help.text = "WASD liike · Shift juoksu · C hiipi · Välilyönti väistö · Hiiri vas. kevyt isku · oik. raskas isku · Esc vapauta hiiri"
	help.position = Vector2(24, 0)
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.offset_top = -32
	help.offset_left = 24
	help.modulate = Color(1, 1, 1, 0.45)
	root.add_child(help)

	_death_panel = ColorRect.new()
	_death_panel.color = Color(0, 0, 0, 0.0)
	_death_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_panel.visible = false
	root.add_child(_death_panel)
	_death_label = Label.new()
	_death_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_death_label.add_theme_font_size_override("font_size", 34)
	_death_panel.add_child(_death_label)

	Events.player_died.connect(_on_player_died)


func _bar(parent: Control, pos: Vector2, size: Vector2, color: Color, with_bg: bool) -> ColorRect:
	if with_bg:
		var bg := ColorRect.new()
		bg.color = Color(0, 0, 0, 0.55)
		bg.position = pos - Vector2(2, 2)
		bg.size = size + Vector2(4, 4)
		parent.add_child(bg)
	var r := ColorRect.new()
	r.color = color
	r.position = pos
	r.size = size
	parent.add_child(r)
	return r


func _process(delta: float) -> void:
	if player == null:
		return
	var v := player.vitals
	var hp_w := BAR_W * v.hp / v.max_hp
	_hp_fill.size.x = hp_w
	_hp_ghost.size.x = move_toward(_hp_ghost.size.x, hp_w, 60.0 * delta)
	_st_fill.size.x = BAR_W * v.stamina / v.max_stamina
	_st_fill.color = Color(0.3, 0.75, 0.3) if v.stamina > 10.0 else Color(0.8, 0.6, 0.2)
	if _dead:
		_death_panel.color.a = move_toward(_death_panel.color.a, 0.7, 0.8 * delta)


func _on_player_died(_cause: String) -> void:
	await get_tree().create_timer(1.0).timeout
	_dead = true
	_death_panel.visible = true
	_death_label.text = "Kuolit.\n\n[R] tai [Enter] yrittääksesi uudelleen"


func _unhandled_input(event: InputEvent) -> void:
	if _dead and event.is_action_pressed("retry"):
		get_viewport().set_input_as_handled()
		Fx.reset()
		get_tree().reload_current_scene()
