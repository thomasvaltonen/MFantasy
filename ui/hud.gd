class_name Hud
extends CanvasLayer
## HP/MP/Stamina-palkit, kokemus, järjestelmäviestiloki, taitopalkki, taitovalikko ja kuolemaruutu.

const BAR_W := 240.0   # palkin sisäleveys (noir-HUD)
const BAR_H := 18.0   # palkin korkeus kehyksineen (paksu: täyttöväri erottuu kehyksestä)
const BAR_FRAME := 3.0
const LOG_MAX := 5   # per column; the oldest leaves from the top
const LOG_FONT := 21
const LOG_FONT_BIG := 24
const LOG_WIDTH := 460.0
const XP_FEED_WIDTH := 170.0
const XP_FEED_FONT := 18
const LOG_LIFETIME := 12.0

var player: Player
var _help_dodge := false
var _root: Control
var _hp_fill: Control
var _hp_ghost: Control
var _mp_fill: Control
var _st_fill: Control
var _xp_fill: Control
var _water_veil: ColorRect
var _level_label: Label
var _level_num: Label
var _points_label: Label
var _cap_label: Label
var _log_box: VBoxContainer
var _xp_feed: VBoxContainer   # XP gains, above the level, title and XP bar in the bottom-left corner
var _quiet_t := 0.0   ## aika siitä, kun ruudulla viimeksi oli jotain luettavaa (vihjeet odottavat hiljaista hetkeä)
var _bottom_center: VBoxContainer
var _top_center: VBoxContainer
var _hp_text: Label
var _mp_text: Label
var _st_text: Label
var _hunger_text: Label
var _xp_text: Label
var _ghost_wait := 0.6
var _log_items: Array = []  # {label, age}
const CORNER_X := 48   # palkkien etäisyys näytön reunasta
const CORNER_Y := 40
var _hotbar: HBoxContainer
var _hotbar_cells: Array = []
var _menu: Control
var _menu_body: VBoxContainer
var _death_panel: ColorRect
var _death_label: PanelContainer
var _death_box: VBoxContainer
var _restarting := false
var _death_backdrop: ColorRect
var _dead := false
var _crosshair: Crosshair
var _aim_t := 0.0
var _target: Enemy
var _target_t := 0.0
var _target_panel: PanelContainer
var _target_name: Label
var _target_bar: ProgressBar
var _target_hp: Label
var _appraise_panel: PanelContainer
var _doubt_panel: PanelContainer
var _doubt_label: Label
var _doubt_bar: ProgressBar
var _appraise_box: VBoxContainer
var _appraise_t := 0.0
var _hunger_fill: Control
var _air_row: Control
var _air_fill: Control
var _zone_label: BandLabel
var _victory := false
var _prompt: BandLabel
var _sound_caption: BandLabel
var _sound_caption_time := 0.0
var _evo_menu: Control
var _evo_body: VBoxContainer


func _ready() -> void:
	var hints := Hints.new()   # luontevat vihjeet lokiin (data/hints.json)
	hints.hud = self
	add_child(hints)
	var instinct := Instinct.new()   # first encounter and the body's reaction to danger
	instinct.hud = self
	add_child(instinct)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.loot_opened.connect(_open_loot)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiStyle.make_theme()
	add_child(_root)
	UiFx.watch(_root)
	Events.evolution_phase.connect(_on_evolution_phase)
	_water_veil = ColorRect.new()   # veden alla sinivihreä sävy (kamera vesipinnan alapuolella)
	_water_veil.color = Color(0.05, 0.25, 0.3, 0.38)
	_water_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_water_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water_veil.visible = false
	add_child(_water_veil)
	add_child(HurtEdge.new())
	var answers := HudFeel.new()
	answers.hud = self
	add_child.call_deferred(answers)   # last, so flashes and titles lie over the rest of the HUD

	# Tilalaatta: kaikki rivit ovat saman VBoxContainerin lapsia, joten ne eivät voi mennä päällekkäin
	var plate := PanelContainer.new()
	plate.theme = Noir.make_theme()
	plate.theme_type_variation = &"HudBare"
	plate.set_anchors_preset(Control.PRESET_TOP_LEFT)
	plate.offset_left = CORNER_X   # ilmaa näytön kulmiin
	plate.offset_top = CORNER_Y
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.name = "StatPlate"
	_root.add_child(plate)
	var sv := VBoxContainer.new()   # yläplaatta
	sv.add_theme_constant_override("separation", 6)
	plate.add_child(sv)
	var plate_b := PanelContainer.new()
	plate_b.theme = Noir.make_theme()
	plate_b.theme_type_variation = &"HudBare"
	plate_b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	plate_b.grow_vertical = Control.GROW_DIRECTION_BEGIN
	plate_b.offset_left = CORNER_X
	plate_b.offset_bottom = -CORNER_Y
	plate_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_b.name = "VitalsPlate"
	_root.add_child(plate_b)
	var sb := VBoxContainer.new()   # alaplaatta
	sb.add_theme_constant_override("separation", 6)
	plate_b.add_child(sb)
	# Yläkulma: HP, MP, ST ja Nälkä; alakulma: taso, titteli, taitopisteet ja XP (käyttäjän linja 25.11.)
	var hp_row := _noir_row(sv, "HP", Noir.HP_LABEL, Noir.HP_BAR, true)
	_hp_ghost = hp_row["ghost"]
	_hp_fill = hp_row["fill"]
	_hp_text = hp_row["text"]
	var mp_row := _noir_row(sv, "MP", Noir.MP_LABEL, Noir.MP_BAR)
	_mp_fill = mp_row["fill"]
	_mp_text = mp_row["text"]
	var st_row := _noir_row(sv, "ST", Noir.ST_LABEL, Noir.ST_BAR)
	_st_fill = st_row["fill"]
	_st_text = st_row["text"]
	var hu_row := _noir_row(sv, "Hunger", Noir.ST_LABEL, Noir.FOOD_BAR)
	_hunger_fill = hu_row["fill"]
	_hunger_text = hu_row["text"]
	var air_row := _noir_row(sv, "Air", Noir.MP_LABEL, Color("5aa0b8"))   # happi: näkyy vain veden alla tai ilman palautuessa
	_air_row = air_row["row"]
	_air_fill = air_row["fill"]
	_air_row.visible = false
	# Taso (hiillosoranssi: väri vain merkityksellä), muoto ja taitopisteet: keskeiset tiedot, siksi isot ja kirkkaat; kaksi riviä
	var lv := HBoxContainer.new()
	lv.add_theme_constant_override("separation", 14)
	sb.add_child(lv)
	_level_num = Label.new()
	_level_num.theme_type_variation = &"HudAccent"
	_level_num.add_theme_font_size_override("font_size", 22)
	lv.add_child(_level_num)
	_level_label = Label.new()
	_level_label.theme_type_variation = &"HudNum"
	_level_label.add_theme_font_size_override("font_size", 19)
	_level_label.add_theme_color_override("font_color", Noir.SEL)
	lv.add_child(_level_label)
	var lv2 := HBoxContainer.new()
	lv2.add_theme_constant_override("separation", 14)
	sb.add_child(lv2)
	_evo_plate = BandLabel.new(24, Color("ffb45a"), 0.75)
	_evo_plate.name = "EvolutionReady"
	_evo_plate.hide_when_empty = false
	_evo_plate.label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_evo_plate.label.add_theme_constant_override("outline_size", 5)
	_evo_plate.visible = false
	sb.add_child(_evo_plate)
	sb.move_child(_evo_plate, 0)
	_points_label = Label.new()
	_points_label.theme_type_variation = &"HudNum"
	_points_label.add_theme_font_size_override("font_size", 16)
	_points_label.add_theme_color_override("font_color", Noir.TEXT)
	lv2.add_child(_points_label)
	_cap_label = Label.new()
	_cap_label.theme_type_variation = &"HudNum"
	_cap_label.add_theme_font_size_override("font_size", 16)
	_cap_label.text = "Cap (experience accumulates)"
	lv2.add_child(_cap_label)
	var xp_row := _noir_row(sb, "XP", Noir.XP_LABEL, Noir.XP_BAR)
	_xp_fill = xp_row["fill"]
	_xp_text = xp_row["text"]
	_xp_feed = VBoxContainer.new()
	_xp_feed.name = "XpFeed"
	_xp_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sb.add_child(_xp_feed)
	sb.move_child(_xp_feed, 0)
	# Alakeskusta: kehote ja pikanäppäimet samassa pystykontainerissa
	_bottom_center = VBoxContainer.new()
	_bottom_center.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bottom_center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bottom_center.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom_center.offset_bottom = -48
	_bottom_center.add_theme_constant_override("separation", 12)
	_bottom_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_center.name = "BottomCenter"
	_root.add_child(_bottom_center)
	# Ylhäältä keskeltä: pomo, kohde ja arvioinnin tulos pinossa
	_top_center = VBoxContainer.new()
	_top_center.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_top_center.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_top_center.offset_top = 14
	_top_center.add_theme_constant_override("separation", 8)
	_top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_center.name = "TopCenter"
	_root.add_child(_top_center)
	_sound_caption = BandLabel.new(UiStyle.F_BODY, UiStyle.TEXT, 0.78)
	_sound_caption.use_notice_text_size()
	_sound_caption.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_sound_caption.text = ""
	_bottom_center.add_child(_sound_caption)
	Events.sound_caption.connect(_show_sound_caption)
	_prompt = BandLabel.new(UiStyle.F_SUB, UiStyle.GOLD)
	_prompt.use_notice_text_size()
	_prompt.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bottom_center.add_child(_prompt)
	_zone_label = BandLabel.new(UiStyle.F_BODY, UiStyle.BRONZE.lightened(0.45))
	_zone_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_zone_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_zone_label.offset_top = 16
	_zone_label.offset_right = -20
	_zone_label.name = "ZoneLabel"
	_root.add_child(_zone_label)


	_log_box = VBoxContainer.new()
	_log_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_log_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_log_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_log_box.offset_right = -24
	_log_box.offset_bottom = -48
	_log_box.alignment = BoxContainer.ALIGNMENT_END
	_log_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log_box.name = "LogBox"
	_root.add_child(_log_box)

	_hotbar = HBoxContainer.new()
	_hotbar.theme = Noir.make_theme()
	_hotbar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_hotbar.add_theme_constant_override("separation", 8)
	_bottom_center.add_child(_hotbar)

	_crosshair = Crosshair.new()
	_root.add_child(_crosshair)

	# Kohdekehys: viimeksi osuttu vihollinen
	_target_panel = PanelContainer.new()
	_target_panel.theme_type_variation = &"HudPlate"
	_target_panel.custom_minimum_size = Vector2(300, 0)
	_target_panel.visible = false
	_target_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_center.add_child(_target_panel)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 4)
	_target_panel.add_child(tv)
	_target_name = Label.new()
	_target_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_name.add_theme_font_size_override("font_size", UiStyle.F_BODY)
	_target_name.add_theme_color_override("font_color", UiStyle.GOLD)
	tv.add_child(_target_name)
	_target_bar = ProgressBar.new()
	_target_bar.show_percentage = false
	_target_bar.custom_minimum_size = Vector2(0, 9)
	_target_bar.max_value = 1.0
	_target_bar.theme_type_variation = &"BloodBar"
	tv.add_child(_target_bar)
	_target_hp = Label.new()
	_target_hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_hp.add_theme_font_size_override("font_size", UiStyle.F_SMALL)
	_target_hp.add_theme_color_override("font_color", UiStyle.MUTED)
	tv.add_child(_target_hp)

	# Kylän epäily (V3): näkyy, kun joku ihmisistä katsoo ja miettii (VillageWatch.doubt); hälytyksessä punainen teksti
	_doubt_panel = PanelContainer.new()
	_doubt_panel.theme_type_variation = &"HudPlate"
	_doubt_panel.custom_minimum_size = Vector2(240, 0)
	_doubt_panel.visible = false
	_doubt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_doubt_panel.name = "DoubtPanel"
	_top_center.add_child(_doubt_panel)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4)
	_doubt_panel.add_child(dv)
	_doubt_label = Label.new()
	_doubt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_doubt_label.add_theme_font_size_override("font_size", UiStyle.F_SMALL)
	_doubt_label.add_theme_color_override("font_color", UiStyle.GOLD)
	dv.add_child(_doubt_label)
	_doubt_bar = ProgressBar.new()
	_doubt_bar.show_percentage = false
	_doubt_bar.custom_minimum_size = Vector2(0, 7)
	_doubt_bar.max_value = 1.0
	dv.add_child(_doubt_bar)

	# Arvioinnin tulos: läpinäkyvä laatikko ylhäällä, hieman keskustan yläpuolella
	_appraise_panel = PanelContainer.new()
	_appraise_panel.visible = false
	_appraise_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_center.add_child(_appraise_panel)
	_appraise_box = VBoxContainer.new()
	_appraise_box.add_theme_constant_override("separation", 4)
	_appraise_panel.add_child(_appraise_box)

	_menu = Control.new()
	_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.visible = false
	_root.add_child(_menu)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.66)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_menu.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = MENU_SIZE
	_menu.add_child(panel)
	_menu.visibility_changed.connect(func() -> void:
		if _menu.visible:
			UiFx.open(panel))
	_menu_body = VBoxContainer.new()
	_menu_body.add_theme_constant_override("separation", 8)
	panel.add_child(_menu_body)

	_evo_menu = Control.new()
	_evo_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	_evo_menu.visible = false
	_root.add_child(_evo_menu)
	var evo_dim := ColorRect.new()
	evo_dim.color = Color(0, 0, 0, 0.7)
	evo_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_evo_menu.add_child(evo_dim)
	var evo_panel := PanelContainer.new()
	evo_panel.set_anchors_preset(Control.PRESET_CENTER)
	evo_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	evo_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	evo_panel.custom_minimum_size = MENU_SIZE   # sama koko kuin Tab-valikko
	_evo_menu.add_child(evo_panel)
	_evo_menu.visibility_changed.connect(func() -> void:
		if _evo_menu.visible:
			UiFx.open(evo_panel))
	_evo_body = VBoxContainer.new()
	_evo_body.add_theme_constant_override("separation", 12)
	_evo_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	evo_panel.add_child(_evo_body)

	_death_panel = ColorRect.new()
	_death_panel.color = Color(0, 0, 0, 0.0)
	_death_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_death_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_panel.visible = false
	_root.add_child(_death_panel)
	_death_label = PanelContainer.new()
	_death_label.custom_minimum_size = Vector2(640, 0)
	_death_label.set_anchors_preset(Control.PRESET_CENTER)
	_death_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_death_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	_death_box = VBoxContainer.new()
	_death_box.add_theme_constant_override("separation", UiStyle.SP3)
	_death_label.add_child(_death_box)
	_death_backdrop = Noir.backdrop(0.94)
	_death_backdrop.modulate.a = 0.0
	_death_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death_panel.add_child(_death_backdrop)
	_death_panel.add_child(_death_label)

	Events.player_died.connect(_on_player_died)
	Events.dialogue_requested.connect(_on_dialogue_requested)
	Events.run_won.connect(_on_victory)
	Events.message.connect(_on_message)
	Events.enemy_hit.connect(_on_enemy_hit)
	Events.appraisal_report.connect(_on_appraisal_report)


## Modaalin (valikko, kehitys, loot, kartta, tauko, kuolema) ollessa auki HUD:n lohkot piilotetaan, jotta ne eivät peitä valikkoa tai ole sen alla.
func modal_open() -> bool:
	return _menu.visible or _evo_menu.visible or _dead or (_loot != null and is_instance_valid(_loot)) or (_map != null and is_instance_valid(_map)) or (_pause != null and is_instance_valid(_pause))


func _apply_modal_visibility() -> void:
	var show_hud := not modal_open()
	for n in ["StatPlate", "TopCenter", "BottomCenter", "LogBox", "ZoneLabel", "MilestoneBox", "LevelBanner", "LevelFlash", "Urgent"]:
		var c := _root.get_node_or_null(n) as Control
		if c != null:
			c.visible = show_hud
	if _xp_feed != null:
		_xp_feed.visible = show_hud


## Palkin täyttö: valkoinen liukuma-tekstuuri (ylhäältä tummuva), väri self_modulate-värityksellä; leveyttä muutetaan `size.x`:llä.
static func _noir_fill(color: Color) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/noir_bar.png") as Texture2D
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.self_modulate = color
	t.size = Vector2(BAR_W, BAR_H - 2.0 * BAR_FRAME)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Yksi tilarivi: tunniste vasemmalla (oma väri), ohut palkki (1 px kehys, tumma ura), arvo oikealla ("92 / 100"). Palauttaa solmut sanakirjassa.
func _noir_row(parent: Control, label: String, label_color: Color, bar_color: Color, ghost := false) -> Dictionary:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var l := Label.new()
	l.text = label
	l.theme_type_variation = &"HudCaps"
	l.add_theme_color_override("font_color", label_color)
	l.custom_minimum_size.x = 64   # "Hunger" mahtuu
	l.add_theme_font_size_override("font_size", 13)
	row.add_child(l)
	var track := PanelContainer.new()
	track.theme_type_variation = &"BarTrack"
	track.custom_minimum_size = Vector2(BAR_W + 2.0 * BAR_FRAME, BAR_H)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(track)
	var clip := Control.new()
	clip.clip_contents = true
	clip.custom_minimum_size = Vector2(BAR_W, BAR_H - 2.0 * BAR_FRAME)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(clip)
	var out := {}
	if ghost:
		var g := _noir_fill(Color(0.78, 0.46, 0.3, 0.85))   # menetetty HP jää hetkeksi näkyviin
		clip.add_child(g)
		out["ghost"] = g
	var f := _noir_fill(bar_color)
	clip.add_child(f)
	out["fill"] = f
	var v := Label.new()
	v.theme_type_variation = &"HudNum"
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.custom_minimum_size.x = 84
	v.add_theme_font_size_override("font_size", 15)
	v.add_theme_color_override("font_color", Noir.TEXT)
	row.add_child(v)
	out["text"] = v
	out["row"] = row
	return out


# --- Järjestelmäviestit -----------------------------------------------------

func _on_message(text: String, kind: String) -> void:
	text = UiStyle.no_stops(text)
	# Oikean alakulman loki on harvinainen, jotta sitä luetaan: rutiinit ("quiet") jäävät pois, ja evoluution valmiudella on oma pysyvä kehote.
	if kind == "quiet" or kind == "evolve_ready":
		return
	if kind != "saved":
		spoke()
	if kind == "urgent":
		_show_urgent(text)
		return
	if kind == "saved":
		_show_saved()
		return
	if kind == "levelup":
		_level_first(text)
		return
	if kind == "milestone" or kind == "skill":
		_announce_q.append({"kind": kind, "text": text})   # isot hetket jonoon: yksi kerrallaan, hiljainen hetki välissä
		return
	# The two message columns have no cooldown (user 11.12.): a line shows the moment it is sent. XP alone waits while a menu has the game paused.
	if kind == "xp" and get_tree().paused:
		_pending_log.append([text, kind])
		return
	_post_message(text, kind)


## Tason nousu tulee aina ensin (käyttäjän linja 3.12.): se ohittaa jonon ja hiljaisen hetken, jotta teko, josta taso nousi, saa suoran
## signaalin. Ruudulla jo oleva virstanpylväs palaa jonoon tason nousun jälkeen; muut samaan aikaan tulleet viestit odottavat.
func _level_first(text: String) -> void:
	if _root.get_node_or_null("LevelBanner") != null:
		_announce_q.push_front({"kind": "levelup", "text": text})   # edellinen tason nousu on vielä ruudulla
		return
	if _milestone_box != null:
		for plate in _milestone_box.get_children():
			_announce_q.push_front({"kind": "milestone", "text": "[" + str((plate as BandLabel).text) + "]"})
			_milestone_box.remove_child(plate)
			plate.queue_free()
		for t in _milestone_waiting:
			_announce_q.append({"kind": "milestone", "text": str(t)})
		_milestone_waiting.clear()
	_breather_t = 0.0
	_post_message(text, "levelup")
	_breather_t = ANNOUNCE_BREATHER_S


var _pending_log: Array = []   ## XP lines waiting for a paused menu to close.


func _level_pending() -> bool:
	if _root.get_node_or_null("LevelBanner") != null:
		return true
	return _announce_q.any(func(a: Dictionary) -> bool: return a["kind"] == "levelup")


func _post_message(text: String, kind: String) -> void:
	spoke()   # viivästetyt virstanpylväät tulevat tänne vasta näkyessään
	# Tasot ja virstanpylväät näytetään vain ruudun keskellä, XP-palkinnot vain tason ja XP-palkin yläpuolella vasemmassa alakulmassa;
	# muut tärkeät viestit kevyenä nauhana oikeassa alakulmassa (väri vain merkityksellä).
	if kind == "levelup" or kind == "milestone":
		if kind == "levelup":
			_celebrate_level()
		else:
			_show_milestone(text)
		Sfx.play("ui_reward", 0.5)
		Fx.hitstop(0.5, 0.1)  # pieni tauko tärkeän viestin kohdalla
		return
	for it in _log_items:
		if kind != "xp" and it["label"].text == text:   # sama viesti uudestaan: vanha jää näkyviin pidempään, ei toista riviä
			it["age"] = 0.0
			return
	var important := kind == "highlight" or kind == "warn"
	var color := UiStyle.TEXT
	if kind == "hint":
		color = Color(0.72, 0.84, 0.95)   # vihje: viileä sävy erottaa sen tapahtumaviesteistä
	if kind == "warn":
		color = Color(1.0, 0.5, 0.42)
	elif important:
		color = UiStyle.GOLD
	var xp := kind == "xp"
	var plate := BandLabel.new(XP_FEED_FONT if xp else (LOG_FONT_BIG if important else LOG_FONT), color, 0.62, XP_FEED_WIDTH if xp else LOG_WIDTH)
	if xp:
		plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN   # not stretched to the width of the bars below
	plate.use_notice_text_size()
	plate.hide_when_empty = false
	plate.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if xp else HORIZONTAL_ALIGNMENT_RIGHT
	plate.text = text
	(_xp_feed if xp else _log_box).add_child(plate)
	_log_items.append({"label": plate, "age": -8.0 if kind == "hint" else 0.0, "frame": Engine.get_process_frames(), "kind": kind})   # vihje ehditään lukea
	var column := _log_items.filter(func(it: Dictionary) -> bool: return (str(it.get("kind", "")) == "xp") == xp)
	while column.size() > LOG_MAX:
		var old: Dictionary = column.pop_front()
		_log_items.erase(old)
		old["label"].queue_free()
	if kind == "highlight":
		Sfx.play("ui_reward", 0.5)
		Fx.hitstop(0.5, 0.1)


## Jokin teksti on juuri ruudulla.
func spoke() -> void:
	_quiet_t = 0.0


## Onko ruudulla juuri iso ilmoitus (tason nousu, virstanpylväs, hätäviesti), odottaako jonossa seuraava tai onko menossa hiljainen
## hetki ilmoitusten välissä: ohjeet, vihjeet ja evoluutiokehote odottavat, jottei kaikki tule yhtä aikaa.
func busy() -> bool:
	return _showing_big() or (not _announce_q.is_empty() and not _queue_held()) or _breather_t > 0.0


## Alussa evoluutio ensin (käyttäjän linja 3.12.): kun vauva voi kehittyä, jonossa odottavat taidot ja virstanpylväät eivät työnnä
## evoluutiokehotetta myöhemmäksi, vaan näytetään evoluution jälkeen. Tason nousu menee silti aina ensin.
func _evolve_first() -> bool:
	var run: RunState = GameState.run
	return run != null and run.form_id == "goblin_baby" and run.can_evolve()


func _queue_held() -> bool:
	return _evolve_first() and not _announce_q.any(func(a: Dictionary) -> bool: return a["kind"] == "levelup")


func _showing_big() -> bool:
	if _root.get_node_or_null("LevelBanner") != null:
		return true
	if _milestone_box != null and _milestone_box.get_child_count() > 0:
		return true
	var urgent := _root.get_node_or_null("Urgent") as Control
	return urgent != null and urgent.visible and urgent.modulate.a > 0.05


func quiet_for() -> float:
	return _quiet_t


## Virstanpylväs (tason nousu, uusi taito, kartan löytyminen): iso ilmoitus ruudun yläkolmanneksessa, erottuu tavallisesta viestistä.
func _show_milestone(text: String) -> void:
	text = UiStyle.no_stops(text)
	if _milestone_box == null:
		_milestone_box = VBoxContainer.new()
		_milestone_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_milestone_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_milestone_box.offset_top = 290
		_milestone_box.add_theme_constant_override("separation", 6)
		_milestone_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_milestone_box.name = "MilestoneBox"
		_root.add_child(_milestone_box)
	if _milestone_box.get_child_count() > 0:
		_milestone_waiting.append(text)   # yksi ilmoitus kerrallaan: taistelussa tulleet eivät pinoudu ruudun keskelle
		return
	var plain := text.trim_prefix("[").trim_suffix("]").trim_suffix(".")
	var plate := BandLabel.new(30, Noir.SEL, 0.78)
	plate.hide_when_empty = false
	plate.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	plate.label.add_theme_constant_override("outline_size", 4)
	plate.text = plain
	plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plate.modulate.a = 0.0
	_milestone_box.add_child(plate)
	var tw := plate.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(plate, "modulate:a", 1.0, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.2 if not _milestone_waiting.is_empty() else 3.4)
	tw.tween_property(plate, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		_milestone_box.remove_child(plate)
		plate.queue_free()
		if not _milestone_waiting.is_empty():
			_show_milestone(str(_milestone_waiting.pop_front())))


var _milestone_waiting: Array = []
var _milestone_box: VBoxContainer


## Ilmoitusjono: isot hetket (tason nousu, uusi taito, virstanpylväs) näytetään yksi kerrallaan tapahtumisjärjestyksessä, ja jokaisen jälkeen
## on hiljainen hetki (`ANNOUNCE_BREATHER_S`). Hätäviesti ohittaa jonon ja pysäyttää sen näkyessään. Evoluutiokehote tulee vasta jonon jälkeen.
const ANNOUNCE_BREATHER_S := 0.75
var _announce_q: Array = []
var _breather_t := 0.0


func _flush_pending_log() -> void:
	if _pending_log.is_empty() or get_tree().paused:
		return
	for m in _pending_log:
		_post_message(str(m[0]), str(m[1]))
	_pending_log.clear()


func _update_announcements(delta: float) -> void:
	_flush_pending_log()   # before the big announcements: their cooldown does not hold the columns
	if _showing_big():
		_breather_t = ANNOUNCE_BREATHER_S
		return
	if _breather_t > 0.0:
		_breather_t -= delta
		return
	if not _announce_q.is_empty() and not _queue_held():
		var a: Dictionary = _announce_q.pop_front()
		_post_message(str(a["text"]), "levelup" if a["kind"] == "levelup" else "milestone")
		_breather_t = ANNOUNCE_BREATHER_S


## Tason nousu: iso kultainen teksti ruudun yläosassa, lyhyt kultainen välähdys koko näytöllä ja tasoluvun sykäys vasemmassa alakulmassa.
func _celebrate_level() -> void:
	var run: RunState = GameState.run
	if run == null:
		return
	var flash := ColorRect.new()
	flash.name = "LevelFlash"
	flash.color = Color(1.0, 0.78, 0.35, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(flash)
	var ft := flash.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	ft.tween_property(flash, "color:a", 0.28, 0.12)
	ft.tween_property(flash, "color:a", 0.0, 0.7)
	ft.tween_callback(flash.queue_free)
	var old := _root.get_node_or_null("LevelBanner")
	if old != null:
		old.name = "LevelBannerOld"
		old.queue_free()
	var box := VBoxContainer.new()
	box.name = "LevelBanner"
	box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.offset_top = 150
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	_root.add_child(box)
	for part in [["LEVEL UP", 64], ["Level %d  ·  skill points %d" % [run.progression.level, run.progression.skill_points], 26]]:
		var plate := BandLabel.new(int(part[1]), Color("ffd27a"), 0.7)
		plate.hide_when_empty = false
		plate.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plate.label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
		plate.label.add_theme_constant_override("outline_size", 8 if int(part[1]) > 40 else 4)
		plate.text = str(part[0])
		plate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(plate)
	box.modulate.a = 0.0
	var tw := box.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(box, "modulate:a", 1.0, 0.18)
	tw.tween_interval(3.0)
	tw.tween_property(box, "modulate:a", 0.0, 0.9)
	tw.tween_callback(box.queue_free)
	_level_num.pivot_offset = _level_num.size * 0.5
	var pt := _level_num.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	for _i in 3:
		pt.tween_property(_level_num, "scale", Vector2(1.18, 1.18), 0.18).set_ease(Tween.EASE_OUT)
		pt.tween_property(_level_num, "scale", Vector2.ONE, 0.25)


## Kylän epäilymittari: täyttyy, kun ihmiset katsovat; hälytyksen aikana teksti kertoo, että vartijat etsivät.
func _update_doubt() -> void:
	var w := get_tree().get_first_node_in_group("village_watch") as VillageWatch
	if w == null or (w.doubt < 0.03 and not w.alarmed):
		_doubt_panel.visible = false
		return
	_doubt_panel.visible = true
	_doubt_bar.value = 1.0 if w.alarmed else w.doubt
	_doubt_label.text = "THE VILLAGE IS ROUSED" if w.alarmed else ("SOMEONE IS STARING" if w.doubt > 0.6 else "WATCHED")
	_doubt_label.add_theme_color_override("font_color", Color("ff7a5a") if w.alarmed or w.doubt > 0.6 else UiStyle.GOLD)


var _hold_bar: ProgressBar


## Pitotoiminnon etenemispalkki tähtäimen alla.
func _update_hold_bar() -> void:
	var p := player.hold_progress() if player != null else -1.0
	if _hold_bar == null:
		if p < 0.0:
			return
		_hold_bar = ProgressBar.new()
		_hold_bar.show_percentage = false
		_hold_bar.max_value = 1.0
		_hold_bar.step = 0.0
		_hold_bar.set_anchors_preset(Control.PRESET_CENTER)
		_hold_bar.offset_left = -110.0
		_hold_bar.offset_right = 110.0
		_hold_bar.offset_top = 46.0
		_hold_bar.offset_bottom = 54.0
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0, 0, 0, 0.65)
		var fg := StyleBoxFlat.new()
		fg.bg_color = Color("ffb45a")
		_hold_bar.add_theme_stylebox_override("background", bg)
		_hold_bar.add_theme_stylebox_override("fill", fg)
		_root.add_child(_hold_bar)
	_hold_bar.visible = p >= 0.0
	if p >= 0.0:
		_hold_bar.value = p


## Pieni "Saved" yläoikealle, häipyy pois.
func _show_saved() -> void:
	var l := Label.new()
	l.name = "SavedNote"
	l.text = "Saved"
	l.theme_type_variation = &"HudNum"
	l.add_theme_font_size_override("font_size", 16)
	l.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.offset_left = -90.0
	l.offset_right = -30.0
	l.offset_top = 96.0
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(l)
	var tw := l.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


## Evoluutio mahdollinen: pysyvä sykkivä kehote tasorivin yläpuolella, kunnes evoluutio aloitetaan.
var _evo_plate: BandLabel
var _evo_check_t := 0.0
var _evo_wait := 0.0


func _update_evolution_hint(delta: float) -> void:
	if _evo_plate == null:
		return
	_evo_check_t -= delta
	if _evo_check_t <= 0.0:
		_evo_check_t = 0.5
		var run: RunState = GameState.run
		var ready := run != null and player != null and player.evolving == "" and run.can_evolve() and not GameState.hold_evolution_prompt
		if not ready or (not _evo_plate.visible and busy()):
			_evo_wait = 0.0   # kehote odottaa ilmoitusjonon ja sen jälkeisen hiljaisen hetken
		elif not _evo_plate.visible:
			_evo_wait += 0.5
		ready = ready and (_evo_plate.visible or _evo_wait >= 1.0)
		if ready:
			_evo_plate.text = "▲  EVOLUTION READY  ·  press %s" % KeyBindings.key_name("evolve")
		_evo_plate.visible = ready
	if _evo_plate.visible:
		_evo_plate.modulate.a = 0.7 + 0.3 * sin(Time.get_ticks_msec() / 1000.0 * 4.0)


## Kiireellinen kehote (esim. hukkumisvaara pelin alussa): iso teksti keskellä näyttöä, sykkii hetken, jotta uusi pelaaja huomaa sen heti.
func _show_urgent(text: String) -> void:
	var plate := BandLabel.new(54, Color("ff8a66"), 0.82)
	plate.name = "Urgent"
	plate.hide_when_empty = false
	plate.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plate.label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	plate.label.add_theme_constant_override("outline_size", 8)
	plate.text = text.trim_prefix("[").trim_suffix("]")
	plate.set_anchors_preset(Control.PRESET_CENTER)
	plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plate.grow_vertical = Control.GROW_DIRECTION_BOTH
	plate.offset_top = -140.0   # hieman keskikohdan yläpuolella, jottei tähtäin jää tekstin päälle
	plate.offset_bottom = -140.0
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.modulate.a = 0.0
	_root.add_child(plate)
	var tw := plate.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(plate, "modulate:a", 1.0, 0.2)
	for _i in 5:
		tw.tween_property(plate, "modulate:a", 0.55, 0.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(plate, "modulate:a", 1.0, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(plate, "modulate:a", 0.0, 0.8)
	tw.tween_callback(plate.queue_free)
	Sfx.play("breath_heavy", 0.0, -4.0)


# --- Päivitys ---------------------------------------------------------------

func _show_sound_caption(text: String, duration: float) -> void:
	if get_tree().paused:
		return
	_sound_caption.text = text
	_sound_caption_time = duration


func _process(delta: float) -> void:
	_apply_modal_visibility()
	if not get_tree().paused:
		_update_announcements(delta)
		if _sound_caption_time > 0.0:
			_sound_caption_time = maxf(0.0, _sound_caption_time - delta)
			if _sound_caption_time == 0.0 or Settings.get_value("sound_captions") < 0.5:
				_sound_caption_time = 0.0
				_sound_caption.text = ""
		_quiet_t += delta
		if Instinct.speaking or (_appraise_panel != null and _appraise_panel.visible) or _root.get_node_or_null("LevelBanner") != null:
			spoke()
	var cam := get_viewport().get_camera_3d()
	_water_veil.visible = cam != null and Region.water_level_at(get_tree(), cam.global_position) > cam.global_position.y
	if player != null and not _help_dodge and player.dodge_known():
		_help_dodge = true   # väistön näppäin kerrotaan, kun väistö on ansaittu
		Events.message.emit("[Dodge: %s]" % KeyBindings.key_name("dodge"), "info")
	_clock_t -= delta
	if _clock_t <= 0.0:
		_clock_t = 2.0
		_update_clock()
	for it in _log_items.duplicate():
		it["age"] += delta
		var a := clampf((LOG_LIFETIME - it["age"]) / 2.0, 0.0, 1.0)
		it["label"].modulate.a = a
		if it["age"] >= LOG_LIFETIME:
			it["label"].queue_free()
			_log_items.erase(it)
	if player == null:
		return
	_update_evolution_hint(delta)
	_update_hold_bar()
	_update_doubt()
	var v := player.vitals
	var run := GameState.run
	var hp_w := BAR_W * v.hp / v.max_hp
	_hp_fill.size.x = hp_w
	if _hp_ghost.size.x > hp_w:
		_ghost_wait = maxf(_ghost_wait - delta, 0.0)
		if _ghost_wait <= 0.0:
			_hp_ghost.size.x = lerpf(_hp_ghost.size.x, hp_w, 1.0 - exp(-5.0 * delta))
	else:
		_hp_ghost.size.x = hp_w
		_ghost_wait = 0.6
	_mp_fill.size.x = BAR_W * v.mp / maxf(v.max_mp, 0.01)
	_st_fill.size.x = BAR_W * v.stamina / v.max_stamina
	_st_fill.self_modulate = Noir.ST_BAR if v.stamina > 10.0 else Color("8a5a1c")
	var prog := run.progression
	_level_num.text = "LEVEL %d" % prog.level
	_level_label.text = run.form_name()
	_points_label.text = "Skill points %d" % prog.skill_points
	_cap_label.visible = prog.at_cap()
	_hunger_fill.size.x = BAR_W * run.hunger_fraction()
	_air_row.visible = player.air < 0.995
	_air_fill.size.x = BAR_W * player.air
	_air_fill.self_modulate = Color("5aa0b8") if player.air > float(DataDB.balance["player"]["air"]["warn_frac"]) else Color("c0452a")
	_hp_text.text = "%d / %d" % [ceili(v.hp), ceili(v.max_hp)]   # same rounding for both numbers: hp never reads above max, and 0 means dead
	_mp_text.text = "%d / %d" % [int(v.mp), int(v.max_mp)]
	_st_text.text = "%d / %d" % [int(v.stamina), int(v.max_stamina)]
	_xp_text.text = "" if prog.at_cap() else "%d / %d" % [int(prog.xp), int(prog.xp_needed())]
	_hunger_text.text = "" if not run.is_hungry() else "HUNGER"
	_hunger_text.add_theme_color_override("font_color", Noir.WARN)
	_hunger_fill.self_modulate = Noir.FOOD_BAR if not run.is_hungry() else Color("a0402a")
	_prompt.text = KeyBindings.localize(player.interact_prompt())
	_xp_fill.size.x = BAR_W * (1.0 if prog.at_cap() else clampf(prog.xp / prog.xp_needed(), 0.0, 1.0))
	_update_hotbar()
	_update_aim(delta)
	_update_target(delta)
	_update_appraise(delta)
	if _dead:
		_death_panel.color.a = move_toward(_death_panel.color.a, 0.7, 0.8 * delta)
		_death_backdrop.modulate.a = clampf(_death_panel.color.a / 0.7, 0.0, 1.0)


func _update_hotbar() -> void:
	var slots := player.active_slots()
	while _hotbar_cells.size() < slots.size():
		# Taitoruutu: viistetty neliö ja sen yläpuolella erillinen näppäinruutu; nimi vihjeenä, jäähtymisaika tummennuksen päällä
		var p := PanelContainer.new()
		p.theme_type_variation = &"Slot"
		p.custom_minimum_size = Vector2(60, 60)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := Control.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(box)
		var icon := SkillIcon.new("", 52.0)
		icon.position = Vector2(2, 2)
		box.add_child(icon)
		var dim := ColorRect.new()
		dim.color = Color(0, 0, 0, 0.6)
		dim.set_anchors_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dim.visible = false
		box.add_child(dim)
		var name_l := Label.new()   # taidon nimi himmeänä alalaidassa (ikoneita ei vielä ole)
		name_l.theme_type_variation = &"HudNum"
		name_l.add_theme_font_size_override("font_size", 11)
		name_l.add_theme_color_override("font_color", Noir.MUTED)
		name_l.visible = false   # nimi vain vihjeenä (ikoni kertoo taidon)
		name_l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		name_l.offset_top = -16
		name_l.offset_bottom = -1
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		name_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(name_l)
		var cd_l := Label.new()     # jäähtymisaika isona keskellä
		cd_l.theme_type_variation = &"HudNum"
		cd_l.add_theme_font_size_override("font_size", 22)
		cd_l.add_theme_color_override("font_color", Noir.SEL)
		cd_l.set_anchors_preset(Control.PRESET_FULL_RECT)
		cd_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cd_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cd_l)
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key_box := PanelContainer.new()
		key_box.name = "KeyBox"
		key_box.theme_type_variation = &"Slot"   # sama viistetty ruutu kuin taidolla
		key_box.custom_minimum_size = Vector2(60, 24)
		key_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var key_l := Label.new()
		key_l.theme_type_variation = &"HudNum"
		key_l.add_theme_font_size_override("font_size", 14)
		key_l.add_theme_color_override("font_color", Noir.SEL)
		key_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_l.clip_text = true
		key_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_box.add_child(key_l)
		column.add_child(key_box)
		column.add_child(p)
		_hotbar.add_child(column)
		_hotbar_cells.append({"root": column, "panel": p, "label": name_l, "key": key_l, "dim": dim, "cd": cd_l, "icon": icon})
	for i in _hotbar_cells.size():
		var cell: Dictionary = _hotbar_cells[i]
		cell["root"].visible = i < slots.size()
		if i < slots.size():
			var s: Dictionary = slots[i]
			cell["label"].text = str(s["name"])
			cell["panel"].tooltip_text = str(s["name"])
			cell["panel"].mouse_filter = Control.MOUSE_FILTER_PASS
			if (cell["icon"] as SkillIcon).skill_id != str(s["id"]):
				(cell["icon"] as SkillIcon).skill_id = str(s["id"])
				(cell["icon"] as SkillIcon).queue_redraw()
			cell["key"].text = KeyBindings.short_name("skill_%d" % int(s["key"]))   # pelaajan valitsema näppäin
			var frac := float(s["cd"])   # jäljellä oleva osuus 0..1
			var secs := frac * float(GameState.run.defs[s["id"]]["active"]["cooldown"])
			cell["dim"].visible = frac > 0.0
			cell["cd"].text = str(ceili(secs)) if frac > 0.0 else ""


# --- Tähtäin, kohdekehys ja Arviointi --------------------------------------

func _update_aim(delta: float) -> void:
	_aim_t -= delta
	if _aim_t > 0.0:
		return
	_aim_t = 0.1
	_crosshair.hot = player.state != Player.State.DEAD and player.aimed_enemy() != null


func _on_enemy_hit(e: Node) -> void:
	_target = e as Enemy
	_target_t = 5.0


func _update_target(delta: float) -> void:
	_target_t -= delta
	if _target_t <= 0.0 or _target == null or not is_instance_valid(_target) or _target.is_dead:
		_target_panel.visible = false
		return
	var run := GameState.run
	var known := run.discovered.has(_target.monster_id)
	_target_panel.visible = true
	_target_panel.modulate.a = clampf(_target_t / 1.0, 0.0, 1.0)
	_target_name.text = str(_target.cfg["name"]) if known else "???"
	_target_bar.value = clampf(_target.hp / _target.max_hp, 0.0, 1.0)
	_target_hp.text = "%d / %d" % [ceili(maxf(_target.hp, 0.0)), ceili(_target.max_hp)] if player.mod("appraisal_level") >= 2.0 and known else ""
	_target_hp.visible = _target_hp.text != ""


func _on_appraisal_report(lines: Array) -> void:
	for c in _appraise_box.get_children():
		c.queue_free()
	for i in lines.size():
		if i >= 1 and str(lines[i]).contains("·"):   # "a · b · c" -> erilliset tekstit omissa tiloissaan
			var pr := UiStyle.parts_row(str(lines[i]), UiStyle.F_BODY, UiStyle.TEXT if i < 3 else UiStyle.MUTED, 420.0, true)
			_appraise_box.add_child(pr)
			continue
		var l := Label.new()
		l.text = str(lines[i])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if i == 0:
			l.add_theme_font_override("font", UiStyle.title_font())
			l.add_theme_font_size_override("font_size", UiStyle.F_SUB)
			l.add_theme_color_override("font_color", UiStyle.GOLD)
		else:
			l.add_theme_font_size_override("font_size", UiStyle.F_BODY)
			l.add_theme_color_override("font_color", UiStyle.TEXT if i < 3 else UiStyle.MUTED.lightened(0.25))
			if i >= 3:
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.custom_minimum_size.x = 420
		_appraise_box.add_child(l)
		if i == 0 and lines.size() > 1:
			var sep := HSeparator.new()
			_appraise_box.add_child(sep)
	_appraise_panel.visible = true
	_appraise_panel.modulate.a = 1.0
	_appraise_t = 7.0


func _update_appraise(delta: float) -> void:
	if not _appraise_panel.visible:
		return
	_appraise_t -= delta
	_appraise_panel.modulate.a = clampf(_appraise_t / 1.2, 0.0, 1.0)
	if _appraise_t <= 0.0:
		_appraise_panel.visible = false


# --- Taitovalikko -----------------------------------------------------------

func _set_menu(open: bool) -> void:
	if _dead:
		return
	if not open and _menu.visible:
		Sfx.play("ui_close")
	_menu.visible = open
	get_tree().paused = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		CharacterMenu.merge_open = false   # avattaessa aina tavallinen näkymä
		InventoryView.kind = ""
		InventoryView.key = ""
		_rebuild_menu()


var _map: Control = null
var debug_map_def: Dictionary = {}   # vain kehitystyökaluille: korvaa kartan sisällön paikkamerkillä


func _toggle_map() -> void:
	if _map != null and is_instance_valid(_map):
		Sfx.play("ui_close")
		_map.queue_free()
		_map = null
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if _menu.visible or _evo_menu.visible or (_loot != null and is_instance_valid(_loot)):
		return
	if debug_map_def.is_empty() and not MapScreen.has_any_map():
		Sfx.play("ui_error")
		Events.message.emit("[You have no map.]", "warn")
		return
	_map = Control.new()
	_map.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.add_child(_map)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map.add_child(dim)
	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.custom_minimum_size = Vector2(1000, 780)
	_map.add_child(card)
	UiFx.open_safe.call_deferred(card)
	Sfx.play("parchment_unroll", 0.3)
	var ms := MapScreen.new()
	ms.player = player
	ms.debug_def = debug_map_def
	card.add_child(ms)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Tab (näppäin "menu") sulkee minkä tahansa avoimen ruudun; jos mitään ei ole auki, se avaa hahmovalikon.
func _close_any_or_open_menu() -> void:
	if _pause != null and is_instance_valid(_pause):
		_close_pause()
	elif _map != null and is_instance_valid(_map):
		_toggle_map()
	elif _evo_menu.visible:
		_set_evo(false)
	elif _loot != null and is_instance_valid(_loot):
		_close_loot()
	else:
		_toggle_menu()


func _toggle_menu() -> void:
	if _evo_menu.visible:
		return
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
	pc.theme_type_variation = &"Card"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	pc.add_child(v)
	_card_parent.add_child(pc)
	return v


## Erotinviiva: teeman jakaja (Fantasy Borders).
func _rule() -> Control:
	return HSeparator.new()


## Otsikon perässä jatkuva jakaja.
func _line() -> Control:
	var r := HSeparator.new()
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r


func _section(text: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var t := _text(text.to_upper(), UiStyle.F_BODY, UiStyle.BRONZE.lightened(0.15))
	t.add_theme_font_override("font", UiStyle.title_font())
	h.add_child(t)
	h.add_child(_line())
	return h


var _columns: HBoxContainer
var _card_parent: Control


var _menu_tab := "inv"
const MENU_SIZE := Vector2(1520, 868)   # Tab-valikko täyttää suurimman osan ruudusta (pohjaruutu vähintään 1600 x 900)


func _rebuild_menu() -> void:
	var st := _scroll_state(_menu_body)
	_rebuild_menu_inner()
	_restore_scroll(_menu_body, st)


func _rebuild_menu_inner() -> void:
	for c in _menu_body.get_children():
		_menu_body.remove_child(c)   # heti pois: vanha ja uusi sisältö eivät ole yhtä aikaa (ei venähdystä eikä tärähdystä)
		c.queue_free()
	var cm := CharacterMenu.new()
	cm.tab = _menu_tab
	cm.player = player
	cm.tab_changed.connect(func(t: String) -> void:
		_menu_tab = t
		_rebuild_menu.call_deferred())
	cm.refresh_requested.connect(func() -> void: _rebuild_menu.call_deferred())
	_menu_body.add_child(cm)


# --- Evoluutioruutu -----------------------------------------------------------



func _set_evo(open: bool) -> void:
	if _dead:
		return
	if not open and _evo_menu.visible:
		Sfx.play("ui_close")
	_evo_menu.visible = open
	get_tree().paused = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if open:
		EvolutionView.picked = ""
		_rebuild_evo()


## Evoluution näkymä: valoesityksen ajaksi paneelit piiloon.
func _on_evolution_phase(phase: String) -> void:
	match phase:
		"show":
			_set_evo(false)
			_root.visible = false
		"end", "interrupted":
			_root.visible = true


func _try_open_evo() -> void:
	var run := GameState.run
	if player != null and player.evolving != "":
		return   # evoluutio on käynnissä eikä sitä voi perua
	if _menu.visible:
		return
	if _evo_menu.visible:
		_set_evo(false)
		return
	_set_evo(true)   # aukeaa aina; ikkuna kertoo tilan (taso ei katossa / ei kehityssuuntia)


func _rebuild_evo() -> void:
	var st := _scroll_state(_evo_body)
	_rebuild_evo_inner()
	_restore_scroll(_evo_body, st)


func _rebuild_evo_inner() -> void:
	for c in _evo_body.get_children():
		_evo_body.remove_child(c)   # heti pois: vanha ja uusi sisältö eivät ole yhtä aikaa (ei venähdystä eikä tärähdystä)
		c.queue_free()
	var view := EvolutionView.new()
	view.name = "EvolutionView"
	view.player = player
	view.evolve_requested.connect(_on_evolve_pressed)
	view.postpone_requested.connect(func() -> void: _set_evo(false))
	view.refresh_requested.connect(func() -> void: _rebuild_evo.call_deferred())
	_evo_body.add_child(view)


func _on_evolve_pressed(id: String) -> void:
	_set_evo(false)
	# evoluutio on lepohetki: se kestää ja pelaaja on puolustuskyvytön (Player.start_evolution)
	if player == null or not player.start_evolution(id):
		Events.message.emit("[Evolution cannot begin here. Find a quiet place.]", "warn")


# --- Kuolema ----------------------------------------------------------------

func _end_screen(title: String, lines: Array, prompt: String) -> void:
	_dead = true
	_menu.visible = false
	_evo_menu.visible = false
	_close_pause()
	if _map != null and is_instance_valid(_map):
		_toggle_map()
	if _loot != null and is_instance_valid(_loot):
		_close_loot()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for c in _death_box.get_children():
		c.queue_free()
	var t := _text(title, UiStyle.F_TITLE, UiStyle.GOLD)
	t.theme_type_variation = &"TitleLabel"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_box.add_child(t)
	_death_box.add_child(HSeparator.new())
	for i in lines.size():
		var sz := UiStyle.F_BODY if i < 2 else UiStyle.F_SMALL
		var col := UiStyle.TEXT if i < 2 else UiStyle.MUTED
		if lines[i] is Array:   # useampi erillinen teksti samalla rivillä: jokaisella oma tila (ei erotinmerkkiä)
			var hb := HBoxContainer.new()
			hb.alignment = BoxContainer.ALIGNMENT_CENTER
			hb.add_theme_constant_override("separation", 32)
			for part in lines[i]:
				hb.add_child(_text(str(part), sz, col))
			_death_box.add_child(hb)
			continue
		var l := _text(str(lines[i]), sz, col, 560.0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_death_box.add_child(l)
	var p := _text(prompt, UiStyle.F_SUB, UiStyle.GOLD)
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_death_box.add_child(p)
	if title == "You died.":
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 24)
		for it in [["Return" if GameState.has_checkpoint() else "Start over", _restart_now], ["Main menu", _to_main_menu], ["Quit", _quit_game]]:
			var b := Button.new()
			b.text = it[0]
			b.pressed.connect(it[1])
			row.add_child(b)
		_death_box.add_child(row)
	_death_panel.visible = true
	UiFx.open_safe.call_deferred(_death_label)


## Aloittaa alusta heti: latausnäyttö näytetään ennen raskasta scenen vaihtoa (odotetaan kaksi kehystä, jotta se ehtii ruudulle).
func _restart_now() -> void:
	if _restarting:
		return
	_restarting = true
	_death_panel.visible = false
	GameState.restart_after_death()
	Fx.reset()
	LoadingScreen.show_on(get_tree().root)   # peittää scenen vaihdon; world.gd häivyttää sen, kun alue on valmis
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().reload_current_scene()


var _dialogue: DialoguePanel = null


## A talkable figure was used: open the dialogue window (one at a time; the game keeps running while it is open).
func _on_dialogue_requested(dialogue_id: String, speaker_name: String) -> void:
	if _dead or (_dialogue != null and is_instance_valid(_dialogue)):
		return
	_dialogue = DialoguePanel.open(_root, dialogue_id, speaker_name)


func _on_player_died(cause: String) -> void:
	await get_tree().create_timer(1.0).timeout
	var run := GameState.run
	var cp := GameState.has_checkpoint()
	var after := "You wake as you were at the last noon. What happened since then is lost." if cp else "No noon has passed yet. Everything starts over, and you begin again in the pool."
	_end_screen("You died.", [[run.form_name(), "Level %d" % run.progression.level, _region_name], cause, after], "[R] or [Enter] to return" if cp else "[R] or [Enter] to start over")


## Voitto ei lopeta peliä eikä palauta lepopaikkaan: pelaaja jatkaa samasta kohdasta (loppukaari ja paluu ulkomaailmasta ovat vielä toteuttamatta).
func _on_victory() -> void:
	_victory = true
	await get_tree().create_timer(1.5).timeout
	var run := GameState.run
	Events.message.emit("[The depths are conquered. You are %s, level %d. %d min have passed. The game continues.]" % [run.form_name(), run.progression.level, int(GameState.run_seconds() / 60.0)], "highlight")


func _input(event: InputEvent) -> void:
	if _dialogue != null and is_instance_valid(_dialogue):
		return   # the dialogue window handles its own keys (1-9, Esc)
	if BugPrompt.typing or KeybindList.capturing:
		return   # bugiraportin tekstikenttä tai näppäimen uudelleenmääritys on auki: pelin näppäimet (V, Tab, M, Esc...) eivät toimi
	if _dead and event.is_action_pressed("retry"):
		get_viewport().set_input_as_handled()
		_restart_now()
	elif event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_close_any_or_open_menu()
	elif _pause != null and is_instance_valid(_pause):
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			if _pause_settings != null:
				_show_pause_settings(false)
			else:
				_close_pause()   # tauolla muut näppäimet eivät avaa ikkunoita taukovalikon päälle
	elif event.is_action_pressed("map") and not _dead:
		get_viewport().set_input_as_handled()
		_toggle_map()
	elif _map != null and is_instance_valid(_map) and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_toggle_map()
	elif event.is_action_pressed("evolve"):
		get_viewport().set_input_as_handled()
		_try_open_evo()
	elif _evo_menu.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_set_evo(false)
	elif _menu.visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_set_menu(false)
	elif _loot != null and is_instance_valid(_loot) and event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.is_action_pressed("interact")):
		get_viewport().set_input_as_handled()
		_close_loot()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and not _dead:
		get_viewport().set_input_as_handled()
		_toggle_pause()


var _region_name := ""
var _clock_t := 0.0


func set_region_name(region_name: String) -> void:
	_region_name = region_name
	_update_clock()


func _update_clock() -> void:
	if GameState.world == null:
		_zone_label.text = _region_name
		return
	var h := Ecology.hour_of(GameState.world.play_seconds)
	_zone_label.text = "%s\n%s" % [_region_name, "Night" if Ecology.is_night(h) else ("Morning" if h < 11.0 else ("Day" if h < 18.0 else "Evening"))]


# --- Taukovalikko (Esc) ---------------------------------------------------------------------

var _pause: Control
var _pause_panel: Control
var _pause_settings: Control


## Asetukset taukovalikon sisällä: valikko piiloon ja asetusruutu tilalle; Esc palaa valikkoon.
func _show_pause_settings(open: bool) -> void:
	if _pause == null or not is_instance_valid(_pause):
		return
	_pause_panel.visible = not open
	if _pause_settings != null:
		_pause_settings.queue_free()
		_pause_settings = null
	if not open:
		return
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(1100, 760)
	_pause.add_child(panel)
	_pause_settings = panel
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title := Label.new()
	title.text = "SETTINGS"
	title.theme_type_variation = &"SettingsHeading"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var view := SettingsView.new()
	view.name = "SettingsView"
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(view)
	var back := Button.new()
	back.text = "BACK"
	back.theme_type_variation = &"SettingsButton"
	back.focus_mode = Control.FOCUS_ALL
	back.mouse_entered.connect(back.grab_focus)
	back.pressed.connect(func() -> void: _show_pause_settings(false))
	v.add_child(back)


func _toggle_pause() -> void:
	if _pause != null and is_instance_valid(_pause):
		_close_pause()
		return
	if _menu.visible or _evo_menu.visible:
		return
	_pause = Control.new()
	_pause.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause.process_mode = Node.PROCESS_MODE_ALWAYS
	_pause.theme = Noir.make_theme()   # uusi ulkoasu (noir): tekstirivit, ei nappeja
	_root.add_child(_pause)
	var dim := Noir.backdrop(0.86)   # tauko: lähes musta, hento kohina ja kajo
	_pause.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(420, 0)
	_pause.add_child(panel)
	_pause_panel = panel
	_pause_settings = null
	UiFx.open_safe.call_deferred(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	var title := Label.new()
	title.text = "PAUSE"
	title.theme_type_variation = &"Title"
	title.add_theme_font_size_override("font_size", 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var orn := Noir.ornament()
	orn.custom_minimum_size.y = 20
	v.add_child(orn)
	for entry in [["CONTINUE", _close_pause], ["SETTINGS", _show_pause_settings.bind(true)], ["MAIN MENU", _to_main_menu], ["QUIT", _quit_game]]:
		var b := Button.new()
		b.text = entry[0]
		b.theme_type_variation = &"SettingsButton"
		b.custom_minimum_size.y = 42
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_entered.connect(b.grab_focus)   # hiiri ja ohjain näyttävät valinnan samalla tavalla
		b.pressed.connect(entry[1])
		v.add_child(b)
	var hint := Label.new()
	hint.text = "Esc or %s returns to the game" % KeyBindings.key_name("menu")
	hint.theme_type_variation = &"Hint"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 18)
	var hs := MarginContainer.new()
	hs.add_theme_constant_override("margin_top", 14)
	hs.add_child(hint)
	v.add_child(hs)
	(v.get_child(2) as Button).grab_focus.call_deferred()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _close_pause() -> void:
	if _pause != null and is_instance_valid(_pause):
		Sfx.play("ui_close")
	if _pause != null and is_instance_valid(_pause):
		_pause.queue_free()
	_pause = null
	_pause_panel = null
	_pause_settings = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _to_main_menu() -> void:
	GameState.save_if_safe()
	_close_pause()
	Fx.reset()
	get_tree().paused = false
	GameState.world = null  # Jatka lataa maailman levyltä
	get_tree().change_scene_to_file("res://ui/start_screen.tscn")


func _quit_game() -> void:
	GameState.save_if_safe()
	get_tree().quit()





# --- Aarreruutu (arkku, pesän ja vartijan aarre) ------------------------------------------------------

var _loot: Control
var _loot_box: LootChest


func _open_loot(box: Node) -> void:
	if _dead or _menu.visible or _evo_menu.visible:
		return
	_loot_box = box as LootChest
	_rebuild_loot()
	for ch in _loot.get_children():
		if ch is PanelContainer:
			UiFx.open_safe.call_deferred(ch)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _rebuild_loot() -> void:
	var st := _scroll_state(_loot)
	_rebuild_loot_inner()
	_restore_scroll(_loot, st)


func _rebuild_loot_inner() -> void:
	if _loot != null and is_instance_valid(_loot):
		_loot.queue_free()
	_loot = Control.new()
	_loot.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loot.process_mode = Node.PROCESS_MODE_ALWAYS
	_root.add_child(_loot)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loot.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(640, 460)
	_loot.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var title := _text(_loot_box.label, UiStyle.F_TITLE, UiStyle.GOLD)
	title.add_theme_font_override("font", UiStyle.title_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	v.add_child(_rule())
	var items: Array = _loot_box.contents()
	if items.is_empty():
		var empty := _text("Empty.", UiStyle.F_BODY, UiStyle.MUTED)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(empty)
	var eq: Equipment = GameState.run.equipment
	for i in items.size():
		var it: Dictionary = items[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		row.add_child(ItemIcon.new(str(it["id"]), 56.0))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		if str(it["kind"]) == "key":
			col.add_child(_text("Map", UiStyle.F_SUB, UiStyle.GOLD))
			col.add_child(_text("Shows the layout of the area. M opens it.", UiStyle.F_SMALL, UiStyle.TEXT, 420))
		elif str(it["kind"]) == "equip":
			var d: Dictionary = DataDB.equipment["items"][str(it["id"])]
			var nh := HBoxContainer.new()   # nimi ja paikka omissa tiloissaan
			nh.add_theme_constant_override("separation", 16)
			nh.add_child(_text(str(d["name"]), UiStyle.F_SUB, UiStyle.GOLD))
			nh.add_child(_text(str(DataDB.equipment["slot_names"][d["slot"]]), UiStyle.F_SMALL, UiStyle.MUTED))
			col.add_child(nh)
			col.add_child(UiStyle.parts_row(eq.describe(str(it["id"])), UiStyle.F_SMALL, UiStyle.TEXT, 420.0))
		else:
			var d2: Dictionary = DataDB.items[str(it["id"])]
			col.add_child(_text("%s  x%d" % [str(d2["name"]), int(it.get("count", 1))], UiStyle.F_SUB, UiStyle.GOLD))
			col.add_child(UiStyle.parts_row("Nutrition +%d · can be given as a gift" % int(d2["hunger"]), UiStyle.F_SMALL, UiStyle.TEXT, 420.0))
		var b := Button.new()
		b.text = "Take"
		b.custom_minimum_size = Vector2(90, 40)
		b.focus_mode = Control.FOCUS_NONE
		var idx := i
		b.pressed.connect(func() -> void:
			_loot_box.take(idx)
			_rebuild_loot.call_deferred())
		row.add_child(b)
	v.add_child(_rule())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(foot)
	if not items.is_empty():
		var all := Button.new()
		all.text = "Take all"
		all.custom_minimum_size = Vector2(170, 42)
		all.focus_mode = Control.FOCUS_NONE
		all.pressed.connect(func() -> void:
			_loot_box.take_all()
			_rebuild_loot.call_deferred())
		foot.add_child(all)
	var close := Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(140, 42)
	close.focus_mode = Control.FOCUS_NONE
	close.pressed.connect(_close_loot)
	foot.add_child(close)
	v.add_child(_text("Take items into your backpack. Gear is equipped in the %s menu. %s or Esc closes." % [KeyBindings.key_name("menu"), KeyBindings.key_name("interact")], UiStyle.F_SMALL, UiStyle.MUTED))


func _close_loot() -> void:
	if _loot != null and is_instance_valid(_loot):
		Sfx.play("ui_close")
	if _loot != null and is_instance_valid(_loot):
		_loot.queue_free()
	_loot = null
	_loot_box = null
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Valikon tilan säilytys uudelleenrakennuksessa --------------------------------------------
# Napin painallus rakentaa valikon uudelleen; vierityskohdat tallennetaan ja palautetaan, jotta näkymä ei hyppää alkuun.

func _scroll_state(root: Node) -> Array:
	var out: Array = []
	if root == null or not is_instance_valid(root):
		return out
	for sc in root.find_children("*", "ScrollContainer", true, false):
		out.append((sc as ScrollContainer).scroll_vertical)
	return out


func _restore_scroll(root: Node, state: Array) -> void:
	if state.is_empty() or root == null:
		return
	# sisältö asettuu kehykseen vasta myöhemmin: palautetaan kahden kehyksen päästä, kunnes vierityskohta on mahdollinen
	for _i in 2:
		await get_tree().process_frame
	if not is_instance_valid(root):
		return
	var i := 0
	for sc in root.find_children("*", "ScrollContainer", true, false):
		if i < state.size():
			(sc as ScrollContainer).scroll_vertical = int(state[i])
		i += 1
