class_name HudFeel
extends Control
## The HUD's answers to what the player does: a refused action blinks what was missing, a used skill pops, a skill that is
## ready again says so, and big moments get a flash and a title. Sits above the HUD so it also shows while the HUD is hidden.

var hud: Hud
var _ready_state: Array = []
var _card: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Fx.denied.connect(_on_denied)
	Fx.used.connect(_on_used)
	Fx.flash.connect(_on_flash)
	Fx.title.connect(_on_title)


func _process(_delta: float) -> void:
	for i in hud._hotbar_cells.size():
		var cell: Dictionary = hud._hotbar_cells[i]
		var cooling: bool = (cell["dim"] as Control).visible
		if i >= _ready_state.size():
			_ready_state.append(cooling)
		elif _ready_state[i] and not cooling and (cell["root"] as Control).visible:
			_pop(cell["panel"], Color(1.6, 1.4, 0.8))
			Sfx.play("skill_ready", 0.2)
		_ready_state[i] = cooling


## what: "stamina", "mp" or "slot:<n>" (a skill still cooling down).
func _on_denied(what: String) -> void:
	Sfx.play("denied", 0.35)
	if what == "stamina" and hud._st_fill != null:
		_blink(hud._st_fill.get_parent() as Control)
	elif what == "mp" and hud._mp_fill != null:
		_blink(hud._mp_fill.get_parent() as Control)
	elif what.begins_with("slot:"):
		var i := int(what.substr(5))
		if i < hud._hotbar_cells.size():
			_blink(hud._hotbar_cells[i]["panel"] as Control)


func _on_used(slot: int) -> void:
	if slot < hud._hotbar_cells.size():
		_pop(hud._hotbar_cells[slot]["panel"], Color(1.4, 1.3, 1.1))


func _blink(c: Control) -> void:
	if c == null:
		return
	# a red wash on top, not a tint: an empty bar is black and a tint would not show on it
	var wash := ColorRect.new()
	wash.name = "wash"
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.color = Color(0.95, 0.2, 0.12, 0.8)
	c.add_child(wash)
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tw := wash.create_tween()
	tw.tween_property(wash, "color:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(wash.queue_free)


func _pop(c: Control, tint: Color) -> void:
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(1.18, 1.18)
	c.self_modulate = tint
	var tw := c.create_tween().set_parallel()
	tw.tween_property(c, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "self_modulate", Color.WHITE, 0.3)


func _on_flash(color: Color, alpha: float) -> void:
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color(color.r, color.g, color.b, alpha)
	add_child(veil)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var tw := veil.create_tween()
	tw.tween_property(veil, "color:a", 0.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(veil.queue_free)


## A name across the upper third: arriving somewhere, becoming something.
func _on_title(text: String, sub: String) -> void:
	if _card != null and is_instance_valid(_card):
		_card.queue_free()
	_card = VBoxContainer.new()
	_card.theme = Noir.make_theme()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for row in [[text, 46, UiStyle.GOLD], [sub, 20, UiStyle.TEXT]]:
		if str(row[0]) == "":
			continue
		var band := BandLabel.new(int(row[1]), row[2], 0.5)
		band.text = str(row[0])
		band.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		band.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_card.add_child(band)
	add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_card.position.y = size.y * 0.2
	_card.modulate.a = 0.0
	var tw := _card.create_tween()
	tw.tween_property(_card, "modulate:a", 1.0, 0.35)
	tw.tween_interval(2.2)
	tw.tween_property(_card, "modulate:a", 0.0, 0.7)
	tw.tween_callback(_card.queue_free)
