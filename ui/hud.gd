class_name Hud
extends CanvasLayer
## HP/MP/Stamina-palkit, kokemus, järjestelmäviestiloki, taitopalkki, taitovalikko ja kuolemaruutu.

const BAR_W := 280.0
const LOG_MAX := 8
const LOG_LIFETIME := 12.0

var player: Player
var _root: Control
var _hp_fill: ColorRect
var _hp_ghost: ColorRect
var _mp_fill: ColorRect
var _st_fill: ColorRect
var _xp_fill: ColorRect
var _level_label: Label
var _log_box: VBoxContainer
var _log_items: Array = []  # {label, age}
var _hotbar: HBoxContainer
var _hotbar_cells: Array = []
var _menu: Control
var _menu_body: VBoxContainer
var _death_panel: ColorRect
var _death_label: Label
var _dead := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiStyle.make_theme()
	add_child(_root)

	_hp_ghost = _bar(Vector2(24, 24), Vector2(BAR_W, 18), Color(0.55, 0.45, 0.1), true)
	_hp_fill = _bar(Vector2(24, 24), Vector2(BAR_W, 18), Color(0.75, 0.12, 0.12), false)
	_mp_fill = _bar(Vector2(24, 48), Vector2(BAR_W, 9), UiStyle.MANA, true)
	_st_fill = _bar(Vector2(24, 62), Vector2(BAR_W, 9), Color(0.3, 0.75, 0.3), true)
	_level_label = Label.new()
	_level_label.position = Vector2(24, 76)
	_root.add_child(_level_label)
	_xp_fill = _bar(Vector2(24, 100), Vector2(BAR_W, 4), Color(0.85, 0.75, 0.3), true)

	var help := Label.new()
	help.text = "WASD · Shift juoksu · C hiipi · Väli väistö · Hiiri iskut · F arvioi · 1–4 taidot · Tab taitovalikko · Esc hiiri"
	help.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	help.offset_top = -32
	help.offset_left = 24
	help.modulate = Color(1, 1, 1, 0.4)
	_root.add_child(help)

	_log_box = VBoxContainer.new()
	_log_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_log_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_log_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_log_box.offset_right = -24
	_log_box.offset_bottom = -48
	_log_box.alignment = BoxContainer.ALIGNMENT_END
	_log_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_log_box)

	_hotbar = HBoxContainer.new()
	_hotbar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hotbar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hotbar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hotbar.offset_bottom = -56
	_hotbar.add_theme_constant_override("separation", 8)
	_root.add_child(_hotbar)

	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.visible = false
	_root.add_child(_menu)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(1040, 640)
	_menu.add_child(panel)
	_menu_body = VBoxContainer.new()
	_menu_body.add_theme_constant_override("separation", 8)
	panel.add_child(_menu_body)

	_death_panel = ColorRect.new()
	_death_panel.color = Color(0, 0, 0, 0.0)
	_death_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_panel.visible = false
	_root.add_child(_death_panel)
	_death_label = Label.new()
	_death_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_death_label.add_theme_font_size_override("font_size", 40)
	_death_label.add_theme_color_override("font_color", UiStyle.BLOOD.lightened(0.3))
	_death_panel.add_child(_death_label)

	Events.player_died.connect(_on_player_died)
	Events.message.connect(_on_message)
	Events.message.emit("[Herää. Olet heikoin.]", "info")


func _bar(pos: Vector2, size: Vector2, color: Color, with_bg: bool) -> ColorRect:
	if with_bg:
		var bg := Panel.new()
		bg.add_theme_stylebox_override("panel", UiStyle.box(Color(0.03, 0.025, 0.02, 0.8), UiStyle.BRONZE, 1, 2))
		bg.position = pos - Vector2(2, 2)
		bg.size = size + Vector2(4, 4)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(bg)
	var r := ColorRect.new()
	r.color = color
	r.position = pos
	r.size = size
	_root.add_child(r)
	return r


# --- Järjestelmäviestit -----------------------------------------------------

func _on_message(text: String, kind: String) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	match kind:
		"skill":
			l.add_theme_color_override("font_color", Color(0.65, 0.9, 1.0))
		"levelup":
			l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
		"highlight":
			l.add_theme_color_override("font_color", Color(1.0, 0.75, 0.25))
			l.add_theme_font_size_override("font_size", 22)
		"warn":
			l.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
		_:
			l.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	_log_box.add_child(l)
	_log_items.append({"label": l, "age": 0.0})
	while _log_items.size() > LOG_MAX:
		var old: Dictionary = _log_items.pop_front()
		old["label"].queue_free()
	if kind == "highlight" or kind == "levelup":
		Fx.hitstop(0.5, 0.1)  # pieni tauko tärkeän viestin kohdalla


# --- Päivitys ---------------------------------------------------------------

func _process(delta: float) -> void:
	for it in _log_items.duplicate():
		it["age"] += delta
		var a := clampf((LOG_LIFETIME - it["age"]) / 2.0, 0.0, 1.0)
		it["label"].modulate.a = a
		if it["age"] >= LOG_LIFETIME:
			it["label"].queue_free()
			_log_items.erase(it)
	if player == null:
		return
	var v := player.vitals
	var run := GameState.run
	var hp_w := BAR_W * v.hp / v.max_hp
	_hp_fill.size.x = hp_w
	_hp_ghost.size.x = move_toward(_hp_ghost.size.x, hp_w, 60.0 * delta)
	_mp_fill.size.x = BAR_W * v.mp / maxf(v.max_mp, 0.01)
	_st_fill.size.x = BAR_W * v.stamina / v.max_stamina
	_st_fill.color = Color(0.3, 0.75, 0.3) if v.stamina > 10.0 else Color(0.8, 0.6, 0.2)
	var prog := run.progression
	_level_label.text = "Taso %d   ·   Taitopisteet %d%s" % [prog.level, prog.skill_points, "   ·   KATTO (kokemus kertyy)" if prog.at_cap() else ""]
	_xp_fill.size.x = BAR_W * (1.0 if prog.at_cap() else prog.xp / prog.xp_needed())
	_update_hotbar()
	if _dead:
		_death_panel.color.a = move_toward(_death_panel.color.a, 0.7, 0.8 * delta)


func _update_hotbar() -> void:
	var slots := player.active_slots()
	while _hotbar_cells.size() < slots.size():
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(120, 44)
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(l)
		_hotbar.add_child(p)
		_hotbar_cells.append({"panel": p, "label": l})
	for i in _hotbar_cells.size():
		var cell: Dictionary = _hotbar_cells[i]
		cell["panel"].visible = i < slots.size()
		if i < slots.size():
			var s: Dictionary = slots[i]
			cell["label"].text = "%d  %s" % [s["key"], s["name"]]
			cell["panel"].modulate = Color(1, 1, 1, 0.45) if s["cd"] > 0.0 else Color.WHITE


# --- Taitovalikko -----------------------------------------------------------

func _set_menu(open: bool) -> void:
	if _dead:
		return
	_menu.visible = open
	get_tree().paused = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		_rebuild_menu()


func _toggle_menu() -> void:
	_set_menu(not _menu.visible)


func _text(text: String, size := 16, color := UiStyle.TEXT, wrap_width := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap_width > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap_width
	return l


func _scroll(width: float) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(width, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.focus_mode = Control.FOCUS_NONE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(box)
	_columns.add_child(sc)
	return box


func _card() -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiStyle.box(UiStyle.CARD, UiStyle.CARD_BORDER, 1, 3, 10))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	_card_parent.add_child(pc)
	return v


var _columns: HBoxContainer
var _card_parent: Control


func _rebuild_menu() -> void:
	for c in _menu_body.get_children():
		c.queue_free()
	var run := GameState.run
	var sk := run.skills
	var prog := run.progression

	var header := HBoxContainer.new()
	var title := _text("TAIDOT", 30, UiStyle.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(_text("Taso %d      Taitopisteet  %d" % [prog.level, prog.skill_points], 20, UiStyle.TEXT))
	_menu_body.add_child(header)
	_menu_body.add_child(HSeparator.new())

	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override("separation", 18)
	_menu_body.add_child(_columns)

	# Vasen: omat taidot
	var left := _scroll(600)
	_card_parent = left
	left.add_child(_text("OSAAMINEN", 14, UiStyle.MUTED))
	for id in sk.owned:
		var def: Dictionary = run.defs[id]
		var lvl := sk.level(id)
		var maxl := sk.max_level(id)
		var type_fi: String = {"active": "aktiivinen", "passive": "passiivinen", "resistance": "vastustus"}[def["type"]]
		var card := _card()
		var top := HBoxContainer.new()
		var nm := _text(str(def["name"]), 20, UiStyle.GOLD)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		top.add_child(_text(type_fi, 13, UiStyle.MUTED))
		card.add_child(top)
		card.add_child(_text("%s   %d / %d" % [UiStyle.pips(mini(lvl, maxl), maxl), lvl, maxl], 14, UiStyle.BRONZE))
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(0, 7)
		pb.show_percentage = false
		pb.max_value = sk.mastery_needed(id)
		pb.value = 0.0 if lvl >= maxl else float(sk.owned[id]["mastery"])
		card.add_child(pb)
		card.add_child(_text(str(def["desc"]), 14, UiStyle.MUTED, 540))

	# Oikea: opittavissa
	var right := _scroll(380)
	_card_parent = right
	right.add_child(_text("OPITTAVISSA", 14, UiStyle.MUTED))
	var buyable := sk.buyable(run.ctx())
	if buyable.is_empty():
		right.add_child(_text("Ei uutta opittavaa juuri nyt. Lisää avautuu, kun kehityt.", 14, UiStyle.MUTED, 340))
	for id in buyable:
		var def: Dictionary = run.defs[id]
		var cost := int(def["buy"]["cost"])
		var card := _card()
		card.add_child(_text(str(def["name"]), 19, UiStyle.GOLD))
		card.add_child(_text(str(def["desc"]), 14, UiStyle.MUTED, 330))
		var btn := Button.new()
		btn.text = "Opi  ·  %d p" % cost
		btn.focus_mode = Control.FOCUS_NONE
		btn.disabled = prog.skill_points < cost
		btn.pressed.connect(_on_buy_pressed.bind(id))
		card.add_child(btn)

	_menu_body.add_child(HSeparator.new())
	_menu_body.add_child(_text("Tab tai Esc sulkee valikon", 13, UiStyle.MUTED))


func _on_buy_pressed(id: String) -> void:
	# Viivästetään uudelleenrakennus, ettei nappia vapauteta sen oman signaalin aikana.
	GameState.run.try_buy(id)
	_rebuild_menu.call_deferred()


# --- Kuolema ----------------------------------------------------------------

func _on_player_died(_cause: String) -> void:
	await get_tree().create_timer(1.0).timeout
	_dead = true
	_menu.visible = false
	get_tree().paused = false
	_death_panel.visible = true
	_death_label.text = "Kuolit.\n\nTaso %d\n\n[R] tai [Enter] yrittääksesi uudelleen" % GameState.run.progression.level


func _input(event: InputEvent) -> void:
	if _dead and event.is_action_pressed("retry"):
		get_viewport().set_input_as_handled()
		Fx.reset()
		get_tree().paused = false
		get_tree().reload_current_scene()
	elif event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_toggle_menu()
	elif _menu.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_set_menu(false)
