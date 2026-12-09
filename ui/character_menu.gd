class_name CharacterMenu
extends VBoxContainer
## Tab-valikko: välilehdet Inventaario (InventoryView) ja Taidot (SkillsView ja sen yhdistämisnäkymä MergeView). Asetukset ovat taukovalikossa.

signal tab_changed(tab: String)
signal refresh_requested

const DETAIL_FONT_SIZE := 17
const BODY_FONT_SIZE := 19

const TABS := [["inv", "Inventory"], ["skills", "Skills"], ["tasks", "Tasks"]]
const TIER_COLORS := [Color(0.72, 0.68, 0.6), Color(0.45, 0.78, 1.0), Color(1.0, 0.75, 0.3)]

## Button whose hover tooltip is a game-style item card that pops up next to the mouse.
class TipButton extends Button:
	var item_id := ""
	var hint := ""

	func _make_custom_tooltip(_for_text: String) -> Object:
		if item_id == "" or not DataDB.equipment["items"].has(item_id):
			return null
		var d: Dictionary = DataDB.equipment["items"][item_id]
		var panel := PanelContainer.new()
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		panel.add_child(box)
		var tier_col: Color = CharacterMenu.TIER_COLORS[clampi(int(d.get("tier", 1)) - 1, 0, 2)]
		var t := Label.new()
		t.text = str(d["name"])
		t.add_theme_font_size_override("font_size", 20)
		t.add_theme_color_override("font_color", tier_col)
		box.add_child(t)
		var sl := Label.new()
		sl.text = str(DataDB.equipment["slot_names"][d["slot"]])
		sl.add_theme_font_size_override("font_size", CharacterMenu.DETAIL_FONT_SIZE)
		sl.add_theme_color_override("font_color", UiStyle.MUTED)
		box.add_child(sl)
		box.add_child(CharacterMenu.effects_flow(GameState.run.equipment, item_id, CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT, 260.0))
		var ds := Label.new()
		ds.text = str(d["desc"])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.custom_minimum_size.x = 260
		ds.add_theme_font_size_override("font_size", CharacterMenu.DETAIL_FONT_SIZE)
		ds.add_theme_color_override("font_color", UiStyle.MUTED)
		box.add_child(ds)
		if hint != "":
			var h := Label.new()
			h.text = hint
			h.add_theme_font_size_override("font_size", CharacterMenu.DETAIL_FONT_SIZE)
			h.add_theme_color_override("font_color", UiStyle.GOLD)
			box.add_child(h)
		return panel


## Onko Taidot-välilehdellä auki yhdistämisnäkymä (säilyy uudelleenrakennuksissa).
static var merge_open := false

var tab := "inv"
var player: Player


func _ready() -> void:
	ProjectSettings.set_setting("gui/timers/tooltip_delay_sec", 0.12)   # item cards appear quickly
	add_theme_constant_override("separation", 8)
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build()


func _build() -> void:
	var run := GameState.run
	add_child(_header(run))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(bar)
	for t in TABS:
		var b := Button.new()
		b.theme_type_variation = &"TabButtonOn" if t[0] == tab else &"TabButton"
		b.text = t[1]
		b.custom_minimum_size = Vector2(176, 40)
		b.add_theme_font_size_override("font_size", 20)
		b.focus_mode = Control.FOCUS_NONE
		if t[0] == tab:
			b.toggle_mode = true
			b.button_pressed = true
		var id: String = t[0]
		b.pressed.connect(func() -> void:
			merge_open = false   # välilehden painaminen palaa aina sen perusnäkymään
			tab_changed.emit(id))
		bar.add_child(b)
	if tab == "skills" and merge_open:
		var sub_title := _label("Merge", 20, Noir.ACCENT)
		sub_title.name = "MergeSubtitle"
		sub_title.add_theme_font_override("font", Noir.caps_font(4, 600))
		sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(sub_title)
	add_child(_rule())
	match tab:
		"inv":
			_build_inventory()
		"tasks":
			_build_tasks()
		_:
			_build_skills()
	add_child(_rule())
	add_child(_label("%s or Esc closes the menu" % KeyBindings.key_name("menu"), CharacterMenu.DETAIL_FONT_SIZE, UiStyle.MUTED))


## Otsikkolaatikko valikon yläreunassa: olennon nimi, taso ja taitopisteet (valikon tärkein tieto, siksi oma laatikkonsa).
func _header(run: RunState) -> Control:
	var box := PanelContainer.new()
	box.name = "Header"
	box.theme_type_variation = &"Plaque"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	box.add_child(row)
	var name_l := _label(run.form_name(), UiStyle.F_TITLE, UiStyle.GOLD)
	name_l.add_theme_font_override("font", UiStyle.title_font())
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_l)
	for pair in [["Level", str(run.progression.level)], ["Skill points", str(run.progression.skill_points)]]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		var cap := _label(pair[0], CharacterMenu.DETAIL_FONT_SIZE, UiStyle.MUTED)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		col.add_child(cap)
		var val := _label(pair[1], UiStyle.F_TITLE, UiStyle.TEXT)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.custom_minimum_size.x = 96
		col.add_child(val)
		row.add_child(col)
	return box


# --- Apuja ----------------------------------------------------------------------------------

func _label(text: String, size := 16, color := UiStyle.TEXT, wrap := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wrap
	return l


func _rule() -> Control:
	var s := HSeparator.new()
	return s


# --- Tehtävät ----------------------------------------------------------------------------------

## Mitä on luvattu ja kenelle, mitä on tehty, ja ketkä ovat liittolaisia. Ei karttamerkkejä eikä sijainteja.
func _build_tasks() -> void:
	var world: WorldState = GameState.world
	var run := GameState.run
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	box.add_child(_label("In the village: %s" % Quests.rank_name(world), 20, Noir.ACCENT))
	if Community.founded(world):
		box.add_child(_label("At your fire: %s" % Community.rank_name(world), 20, Noir.ACCENT))
	var allies: Array[String] = []
	if Quests.claimed(world, "ember_food"):
		allies.append("The keepers of the old fire: rest and supplies at their camp")
	if Quests.accepted(world, "road_beast") or Quests.claimed(world, "road_beast"):
		allies.append("The hunter: a bow at your side where the beast sleeps")
	if Quests.claimed(world, "deep_fire"):
		allies.append("Blessing of the old fire: your blows bite the great ones harder")
	for a in allies:
		box.add_child(_label(a, CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT))
	var open_tasks: Array = []
	var done: Array = []
	for id in Quests.defs():
		var st := Quests.state(world, run, id)
		if st == Quests.CLAIMED:
			done.append(id)
		elif Quests.accepted(world, id):
			open_tasks.append(id)
	box.add_child(_label("Under way", 20, UiStyle.MUTED))
	if open_tasks.is_empty():
		box.add_child(_label("Nothing promised to anyone.", CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED))
	for id in open_tasks:
		var q: Dictionary = Quests.defs()[id]
		var p := Quests.progress(world, run, id)
		var tail := "done: tell the %s" % q["giver"] if int(p[0]) >= int(p[1]) else "%d / %d" % [p[0], p[1]]
		box.add_child(_label("%s  (%s)   %s" % [q["title"], q["giver"], tail], CharacterMenu.BODY_FONT_SIZE, UiStyle.TEXT))
	if not done.is_empty():
		box.add_child(_label("Done", 20, UiStyle.MUTED))
		for id in done:
			box.add_child(_label(str(Quests.defs()[id]["title"]), CharacterMenu.BODY_FONT_SIZE, UiStyle.MUTED))


# --- Inventaario ---------------------------------------------------------------------------------

func _build_inventory() -> void:
	var iv := InventoryView.new()
	iv.name = "InventoryView"
	iv.player = player
	iv.refresh_requested.connect(func() -> void: refresh_requested.emit())
	add_child(iv)


## Esineen vaikutukset omina teksteinään; jokaisen päällä hiiren vihje, joka selittää luvun merkityksen.
static func effects_flow(eq: Equipment, id: String, size: int, color: Color, width: float) -> Control:
	var flow := HFlowContainer.new()
	flow.custom_minimum_size.x = width
	flow.add_theme_constant_override("h_separation", 18)
	flow.add_theme_constant_override("v_separation", 2)
	for p in eq.describe_parts(id):
		var l := Label.new()
		l.text = str(p["text"])
		l.add_theme_font_size_override("font_size", size)
		l.add_theme_color_override("font_color", color)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.tooltip_text = str(p["help"])
		flow.add_child(l)
	return flow


# --- Taidot --------------------------------------------------------------------------------------

func _build_skills() -> void:
	if merge_open:
		var mv := MergeView.new()
		mv.name = "MergeView"
		mv.refresh_requested.connect(func() -> void: refresh_requested.emit())
		mv.back_requested.connect(func() -> void:
			merge_open = false
			refresh_requested.emit())
		add_child(mv)
		return
	var sv := SkillsView.new()
	sv.name = "SkillsView"
	sv.refresh_requested.connect(func() -> void: refresh_requested.emit())
	sv.merge_requested.connect(func() -> void:
		merge_open = true
		MergeView.selected = ""
		MergeView.picked = ""
		refresh_requested.emit())
	add_child(sv)
