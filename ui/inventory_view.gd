class_name InventoryView
extends HBoxContainer
## Inventaario-välilehti: vasemmalla hahmo ja varustepaikat, keskellä tilastot (nykyinen ja valitun esineen kanssa), oikealla reppu
## suodattimineen ja sen alla valitun esineen nauha. Napsautus valitsee, kaksoisnapsautus tai painike pukee, riisuu tai syö.

signal refresh_requested

const FILTERS := [["all", "All"], ["weapons", "Weapons"], ["armour", "Armour"], ["jewellery", "Jewellery"], ["food", "Food"]]
const FILTER_SLOTS := {"weapons": ["weapon"], "armour": ["head", "torso", "hands", "belt", "boots"], "jewellery": ["amulet", "ring"]}
const SLOT_SIZE := 92.0
const DOLL := Vector2(396, 520)
const TILE := 78.0
const COLUMNS := 7
const UP := Color("a8bc52")
const RED := Color(0.92, 0.42, 0.3)
## Muokkaimet, joissa pienempi arvo on parempi.
const LOWER_IS_BETTER := ["sprint_cost_mult", "dodge_cost_mult", "noise_mult_sneak", "noise_mult_walk", "hunger_rate_mult"]
const MAIN_ADDS := {"HP": "max_hp_add", "Stamina": "max_stamina_add", "MP": "max_mp_add"}

## Valinta ja suodatin säilyvät uudelleenrakennuksissa. kind: "" | "bag" | "worn" | "food"; key: esineen tunnus tai (worn) paikka.
static var kind := ""
static var key := ""
static var filter := "all"

var player: Player
var run: RunState
var eq: Equipment


func _ready() -> void:
	run = GameState.run
	eq = run.equipment
	add_theme_constant_override("separation", 14)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_drop_stale_selection()
	_build_equipped()
	_build_stats()
	_build_backpack()


func _drop_stale_selection() -> void:
	var ok := (kind == "bag" and key in eq.bag) or (kind == "worn" and eq.worn.has(key)) or (kind == "food" and int(run.pouch.get(key, 0)) > 0)
	if not ok:
		kind = ""
		key = ""


func select(p_kind: String, p_key: String) -> void:
	if kind == p_kind and key == p_key:
		return
	kind = p_kind
	key = p_key
	refresh_requested.emit()


## Valitun esineen toiminto (painike ja kaksoisnapsautus): pukee, riisuu tai syö.
func use_selected() -> void:
	match kind:
		"bag":
			var slot := eq.target_slot(key)
			eq.equip(key)
			kind = "worn"
			key = slot
		"worn":
			var id: String = eq.worn[key]
			eq.unequip(key)
			kind = "bag"
			key = id
		"food":
			player.eat_from_pouch(key)
		_:
			return
	refresh_requested.emit()


## Paikka, jonka valittu esine veisi (reppu) tai josta se on (puettu).
func _marked_slot() -> String:
	if kind == "bag":
		return eq.target_slot(key)
	return key if kind == "worn" else ""


# --- Apuja ------------------------------------------------------------------------------------

func _column(width: float, expand := false) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = width
	col.add_theme_constant_override("separation", 6)
	if expand:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(col)
	return col


func _section(col: Control, fill := true) -> VBoxContainer:
	var pc := PanelContainer.new()
	pc.theme_type_variation = &"Card"
	if fill:
		pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(pc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	pc.add_child(v)
	return v


func _caps(text: String, size: int, color: Color) -> Label:
	var l := SkillWidgets.label(text, size, color)
	l.add_theme_font_override("font", Noir.caps_font(2, 600))
	return l


func _tier_color(item_id: String) -> Color:
	return CharacterMenu.TIER_COLORS[clampi(int(DataDB.equipment["items"][item_id]["tier"]) - 1, 0, 2)]


## Esineruutu (kuva sellaisenaan); napsautus valitsee, kaksoisnapsautus käyttää.
func _tile(item_id: String, size: float, p_kind: String, p_key: String) -> CharacterMenu.TipButton:
	var b := CharacterMenu.TipButton.new()
	b.theme_type_variation = &"DarkButton"
	b.custom_minimum_size = Vector2(size, size)
	b.size = Vector2(size, size)
	b.focus_mode = Control.FOCUS_NONE
	if kind == p_kind and key == p_key and p_kind != "":
		b.add_theme_stylebox_override("normal", Noir.make_theme().get_stylebox("hover", "DarkButton"))
	if item_id != "":
		var ic := ItemIcon.new(item_id, size - 16.0)
		ic.position = Vector2(8, 8)
		b.add_child(ic)
		if p_kind == "food":
			b.tooltip_text = str(DataDB.items[item_id]["name"])
		else:
			b.item_id = item_id
			b.hint = "Double-click to remove" if p_kind == "worn" else "Double-click to equip"
			b.tooltip_text = str(DataDB.equipment["items"][item_id]["name"])
	if p_kind != "":
		b.pressed.connect(select.bind(p_kind, p_key))
		b.gui_input.connect(func(ev: InputEvent) -> void:
			var mb := ev as InputEventMouseButton
			if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.double_click:
				kind = p_kind
				key = p_key
				use_selected())
	return b


# --- Hahmo ja varustepaikat ---------------------------------------------------------------------

func _build_equipped() -> void:
	var col := _column(430)
	col.add_child(SkillWidgets.heading("Equipped", "%d / %d" % [eq.worn.size(), DataDB.equipment["slots"].size()]))
	var box := _section(col)
	var root := Control.new()
	root.name = "Doll"
	root.custom_minimum_size = DOLL
	root.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	root.size_flags_vertical = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	box.add_child(root)
	_preview(root, Vector2(SLOT_SIZE + 8.0, 0), Vector2(DOLL.x - SLOT_SIZE * 2.0 - 16.0, DOLL.y - SLOT_SIZE - 4.0))
	var gap := (DOLL.y - SLOT_SIZE * 4.0) / 3.0
	var left := ["head", "amulet", "ring1", "ring2"]
	var right := ["weapon", "torso", "hands", "belt"]
	for i in 4:
		_slot(root, left[i], Vector2(0.0, i * (SLOT_SIZE + gap)))
		_slot(root, right[i], Vector2(DOLL.x - SLOT_SIZE, i * (SLOT_SIZE + gap)))
	_slot(root, "boots", Vector2((DOLL.x - SLOT_SIZE) * 0.5, DOLL.y - SLOT_SIZE))


func _slot(root: Control, slot: String, pos: Vector2) -> void:
	var filled := eq.worn.has(slot)
	var id := str(eq.worn.get(slot, ""))
	var title := str(DataDB.equipment["slot_names"][slot])
	var b := _tile(id, SLOT_SIZE, "worn" if filled else "", slot)
	b.name = "Slot_" + slot
	b.position = pos
	root.add_child(b)
	if not filled:
		b.tooltip_text = "Empty slot: %s" % title
		var type := "ring" if slot.begins_with("ring") else slot
		b.pressed.connect(func() -> void:
			for f in FILTER_SLOTS:
				if type in FILTER_SLOTS[f]:
					filter = f
			refresh_requested.emit())
		var l := _caps(title, 13, UiStyle.TEXT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = pos + Vector2(0, SLOT_SIZE * 0.5 - 10.0)
		l.size = Vector2(SLOT_SIZE, 20)
		root.add_child(l)
	if slot == _marked_slot():
		var frame := Panel.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0, 0, 0, 0)
		s.border_color = Noir.ACCENT
		s.set_border_width_all(3)
		frame.add_theme_stylebox_override("panel", s)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.position = pos
		frame.size = Vector2(SLOT_SIZE, SLOT_SIZE)
		root.add_child(frame)
		if kind == "bag":
			var tag := PanelContainer.new()
			tag.name = "ReplaceTag"
			var ts := StyleBoxFlat.new()
			ts.bg_color = Noir.ACCENT_D
			ts.set_content_margin_all(1)
			tag.add_theme_stylebox_override("panel", ts)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.position = pos + Vector2(0, SLOT_SIZE - 20.0)
			tag.size = Vector2(SLOT_SIZE, 20)
			var tl := _caps("Replaced" if filled else "Goes here", 11, Noir.SEL)
			tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tag.add_child(tl)
			root.add_child(tag)


## Hahmon 3D-esikatselu (ei piirtoa ilman ikkunaa).
func _preview(root: Control, pos: Vector2, size: Vector2) -> void:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.position = pos
	svc.size = size
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(svc)
	var sv := SubViewport.new()
	sv.size = Vector2i(size)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)
	if DisplayServer.get_name() == "headless":
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.8)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.2
	sv.add_child(sun)
	var form: Dictionary = run.forms[run.form_id]
	var mid := str(form.get("model", ""))
	if mid != "" and DataDB.models.has(mid):
		# muodon oma malli sellaisenaan (ei goblin-rigin sävyä, hehkua tai osia)
		var em := EnemyModel.create(mid, Color.WHITE, 1.0)
		sv.add_child(em.root)
		em.root.rotation.y = PI + 0.35
		em.play("idle")
	else:
		var model := GoblinRig.create(Color.WHITE)
		sv.add_child(model)
		GoblinRig.apply_appearance(model, form["appearance"], Player.MODEL_SCALE)
		GoblinRig.set_posture(model, Posture.for_form(run.form_id), true)
		model.rotation.y = PI + 0.35
		var anim := GoblinRig.anim_player(model)
		if anim != null:
			anim.play("Idle")
	var cam := Camera3D.new()
	cam.fov = 34.0
	sv.add_child(cam)
	var scale_k := clampf(float(form.get("size", 1.0)), 0.6, 1.6)   # pienet ja suuret muodot mahtuvat kuvaan
	cam.look_at_from_position(Vector3(0, 0.64, 2.2 * maxf(scale_k, 1.0)), Vector3(0, 0.6, 0))
	cam.current = true


# --- Tilastot ----------------------------------------------------------------------------------

## Varusteiden muokkaimet, jos valittu esine puettaisiin (reppu) tai riisuttaisiin (puettu). Puettuja ei muuteta pysyvästi.
func _preview_worn() -> Dictionary:
	var worn := eq.worn.duplicate()
	if kind == "bag":
		worn[eq.target_slot(key)] = key
	elif kind == "worn":
		worn.erase(key)
	return worn


func _modifier_with(worn: Dictionary, mod_key: String) -> float:
	var now := eq.worn
	eq.worn = worn
	var v := eq.modifier(mod_key)
	eq.worn = now
	return v


## Rivit [nimi, nyt, esineen kanssa ("" = ei muutu), 1 parempi / -1 huonompi, selitys].
func main_rows() -> Array:
	var preview := _preview_worn()
	var helps: Dictionary = DataDB.equipment.get("stat_help", {})
	var rows: Array = []
	var values := {"HP": player.vitals.max_hp, "Stamina": player.vitals.max_stamina, "MP": player.vitals.max_mp}
	for stat_name in MAIN_ADDS:
		var now := float(values[stat_name])
		var k: String = MAIN_ADDS[stat_name]
		var then := now - eq.modifier(k) + _modifier_with(preview, k)
		var changed := int(then) != int(now)
		rows.append([stat_name, "%d" % int(now), "%d" % int(then) if changed else "", (1 if then > now else -1) if changed else 0, str(helps.get(stat_name, ""))])
	for pair in [["Attack", "attack"], ["Defense", "defense"], ["Speed", "speed"], ["Magic", "magic"]]:
		rows.append([pair[0], "%.1f" % run.stat(pair[1]), "", 0, str(helps.get(pair[0], ""))])
	return rows


func _format(mod_key: String, v: float) -> String:
	if absf(v) < 0.0001:
		return "0"
	var sign_s := "+" if v > 0.0 else "−"
	if mod_key in DataDB.equipment["pct"]:
		return "%s%d %%" % [sign_s, int(round(absf(v) * 100.0))]
	return sign_s + ("%.1f" % absf(v) if absf(v) < 1.0 and not is_equal_approx(absf(v), roundf(absf(v))) else "%d" % int(round(absf(v))))


func effect_rows() -> Array:
	var preview := _preview_worn()
	var labels: Dictionary = DataDB.equipment["labels"]
	var helps: Dictionary = DataDB.equipment.get("label_help", {})
	var rows: Array = []
	for k in labels:
		if k in MAIN_ADDS.values():
			continue
		var now := eq.modifier(k)
		var then := _modifier_with(preview, k)
		if absf(now) < 0.0001 and absf(then) < 0.0001:
			continue
		var changed := absf(then - now) > 0.0001
		var better := (then < now) if k in LOWER_IS_BETTER else (then > now)
		rows.append([str(labels[k]), _format(k, now), _format(k, then) if changed else "", (1 if better else -1) if changed else 0, str(helps.get(k, ""))])
	return rows


func _build_stats() -> void:
	var col := _column(390)
	var note := "with selected item" if kind == "bag" else ("without selected item" if kind == "worn" else "")
	col.add_child(SkillWidgets.heading("Stats", note))
	var box := _section(col)
	box.name = "Stats"
	_table(box, main_rows(), 28, 42, 15)
	box.add_child(HSeparator.new())
	box.add_child(_caps("Equipment effects", 14, UiStyle.MUTED))
	var list := VBoxContainer.new()
	SkillWidgets.scroller(box, list)
	var rows := effect_rows()
	if rows.is_empty():
		list.add_child(SkillWidgets.label("No effects from equipment.", UiStyle.F_BODY, UiStyle.MUTED))
	else:
		_table(list, rows, 20, 30, 13)


## Tasattu taulukko: nimi, nykyinen, nuoli, uusi. Muuttuva rivi sävytetään vihreäksi tai punaiseksi.
func _table(parent: Control, rows: Array, value_size: int, row_height: float, name_size: int) -> void:
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 2)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(list)
	for r in rows:
		var change: bool = r[2] != ""
		var tint: Color = UP if r[3] > 0 else RED
		var pc := PanelContainer.new()
		var s := StyleBoxFlat.new()
		s.bg_color = Color(tint.r, tint.g, tint.b, 0.1) if change else Color(0, 0, 0, 0)
		s.content_margin_left = 10
		s.content_margin_right = 10
		pc.add_theme_stylebox_override("panel", s)
		pc.custom_minimum_size.y = row_height
		pc.tooltip_text = r[4]
		list.add_child(pc)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pc.add_child(row)
		var n := _caps(r[0], name_size, UiStyle.TEXT)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		n.clip_text = true
		row.add_child(n)
		_value(row, r[1], value_size, Noir.SEL, 62)
		_value(row, ("▲" if r[3] > 0 else "▼") if change else "", int(value_size * 0.55), tint, 24)
		_value(row, r[2], value_size, tint, 66)


func _value(parent: Control, text: String, size: int, color: Color, width: float) -> void:
	var l := SkillWidgets.label(text, size, color)
	l.custom_minimum_size.x = width
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(l)


# --- Reppu ja valittu esine ----------------------------------------------------------------------

func _shows(item_id: String) -> bool:
	if filter == "all":
		return true
	return str(DataDB.equipment["items"][item_id]["slot"]) in FILTER_SLOTS.get(filter, [])


func _build_backpack() -> void:
	var col := _column(640, true)
	var foods: Array = run.pouch.keys()
	col.add_child(SkillWidgets.heading("Backpack", "%d items" % (eq.bag.size() + foods.size())))
	var box := _section(col)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	box.add_child(bar)
	for f in FILTERS:
		var b := Button.new()
		b.name = "Filter_" + f[0]
		b.theme_type_variation = &"TabButtonOn" if f[0] == filter else &"TabButton"
		b.text = f[1]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 30)
		var fid: String = f[0]
		b.pressed.connect(func() -> void:
			filter = fid
			refresh_requested.emit())
		bar.add_child(b)
	var grid := GridContainer.new()
	grid.name = "Bag"
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	SkillWidgets.scroller(box, grid)
	if filter != "food":
		for id in eq.bag:
			if _shows(id):
				grid.add_child(_tile(id, TILE, "bag", id))
	if filter in ["all", "food"]:
		for pid in foods:
			var b := _tile(str(pid), TILE, "food", str(pid))
			var count := SkillWidgets.label("x%d" % int(run.pouch[pid]), UiStyle.F_SMALL, Noir.SEL)
			count.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
			count.add_theme_constant_override("outline_size", 5)
			count.position = Vector2(TILE - 30.0, TILE - 24.0)
			b.add_child(count)
			grid.add_child(b)
	var filled := grid.get_child_count()
	for i in maxi(COLUMNS * 4 - filled, 0):
		var empty := SkillWidgets.framed_button("")
		empty.custom_minimum_size = Vector2(TILE, TILE)
		empty.modulate.a = 0.45
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.add_child(empty)
	_build_strip(col)


func _build_strip(col: Control) -> void:
	var box := _section(col, false)
	var row := HBoxContainer.new()
	row.name = "Strip"
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size.y = 92
	box.add_child(row)
	if kind == "":
		var hint := SkillWidgets.label("Click an item to see it here. Double-click to equip or eat." if eq.bag.size() + eq.worn.size() + run.pouch.size() > 0 else "The backpack is empty. Gear can be found in chests, dens, and out in the cave.", UiStyle.F_BODY, UiStyle.MUTED, 560)
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(hint)
		return
	var item_id := str(eq.worn[key]) if kind == "worn" else key
	var icon := SkillWidgets.framed_button("")
	icon.custom_minimum_size = Vector2(84, 84)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := ItemIcon.new(item_id, 68.0)
	ic.position = Vector2(8, 8)
	icon.add_child(ic)
	row.add_child(icon)
	var texts := VBoxContainer.new()
	texts.name = "Details"
	texts.add_theme_constant_override("separation", 1)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(texts)
	var action := "EQUIP"
	if kind == "food":
		var food: Dictionary = DataDB.items[item_id]
		texts.add_child(SkillWidgets.label(str(food["name"]), 20, UiStyle.GOLD))
		texts.add_child(SkillWidgets.label("Food, %d carried" % int(run.pouch[item_id]), UiStyle.F_SMALL, UiStyle.MUTED))
		var gives := "Eases hunger by %d" % int(food.get("hunger", 0))
		if float(food.get("heal", 0)) > 0.0:
			gives += ", restores %d HP" % int(food["heal"])
		texts.add_child(SkillWidgets.label(gives, UiStyle.F_BODY, UiStyle.TEXT))
		action = "EAT"
	else:
		var d: Dictionary = DataDB.equipment["items"][item_id]
		var title := HBoxContainer.new()
		title.add_theme_constant_override("separation", 12)
		title.add_child(SkillWidgets.label(str(d["name"]), 20, _tier_color(item_id)))
		var type := SkillWidgets.label(str(DataDB.equipment["slot_names"][d["slot"]]), UiStyle.F_SMALL, UiStyle.MUTED)
		type.size_flags_vertical = Control.SIZE_SHRINK_END
		title.add_child(type)
		texts.add_child(title)
		if kind == "worn":
			texts.add_child(SkillWidgets.label("Worn now", UiStyle.F_BODY, Noir.ACCENT))
			action = "REMOVE"
		else:
			var old := str(eq.worn.get(eq.target_slot(item_id), ""))
			texts.add_child(SkillWidgets.label("Replaces: %s" % str(DataDB.equipment["items"][old]["name"]) if old != "" else "Fills an empty slot", UiStyle.F_BODY, Noir.ACCENT))
		# taitotasot eivät näy tilastoissa: ne kerrotaan tässä
		for sid in d.get("skill_levels", {}):
			var l := SkillWidgets.label("Grants: %s +%d" % [str(run.defs[sid]["name"]), int(d["skill_levels"][sid])], UiStyle.F_SMALL, UP)
			texts.add_child(l)
		texts.add_child(SkillWidgets.label(str(d["desc"]), UiStyle.F_SMALL, UiStyle.TEXT, 340))
	var btn := SkillWidgets.framed_button(action, true)
	btn.name = "Action"
	btn.add_theme_font_override("font", Noir.caps_font(5, 700))
	btn.add_theme_font_size_override("font_size", 19)
	btn.custom_minimum_size = Vector2(140, 54)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(use_selected)
	row.add_child(btn)
