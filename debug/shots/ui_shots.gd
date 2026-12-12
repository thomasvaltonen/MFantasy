extends Node
## Kehittäjätyökalu: kuvat kaikista UI-ruuduista annetussa resoluutiossa (paikkamerkkisisältö).
## Käyttö: tools\godot.cmd --path . debug/shots/ui_shots.tscn -- <leveys> <korkeus> <kansio>   (ikkunallinen, ei --headless)

var _out := "res://debug/output/ui_shots/"
var _only: PackedStringArray = []   # 4. argumentti: pilkulla erotetut nimen osat; vain nämä kuvat tallennetaan


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := OS.get_cmdline_user_args()
	var size := Vector2i(int(a[0]) if a.size() > 0 else 1920, int(a[1]) if a.size() > 1 else 1080)
	_out = (a[2] if a.size() > 2 else "res://debug/output/ui_shots/")
	if not _out.ends_with("/"):
		_out += "/"
	if a.size() > 3:
		_only = a[3].split(",")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	get_window().mode = Window.MODE_WINDOWED
	get_window().size = size
	await get_tree().create_timer(0.5).timeout
	await _start_screens()
	await _world_screens()
	await _intro()
	get_tree().quit()


func _start_screens() -> void:
	GameState.new_world(4321)
	var ss: Node = load("res://ui/start_screen.tscn").instantiate()
	add_child(ss)
	await get_tree().create_timer(3.0).timeout
	await _shot("01_aloitusnaytto")
	ss._show_play()
	await get_tree().create_timer(0.6).timeout
	await _shot("02_pelaa_maailmalista")
	ss._close_panels()
	ss._show_settings()
	await get_tree().create_timer(0.6).timeout
	await _shot("03_asetukset")
	ss._close_panels()
	ss._show_credits()
	await get_tree().create_timer(0.6).timeout
	await _shot("04_tekijat")
	ss.queue_free()
	await get_tree().process_frame


func _world_screens() -> void:
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(5.0).timeout
	var hud: Hud = w.hud
	var run := GameState.run
	for id in ["helm_crest", "cloak_dusk", "gauntlet_iron", "charm_spark", "club_knob", "boots_runner"]:
		run.equipment.add_item(id)
	for id in ["helm_crest", "cloak_dusk", "gauntlet_iron"]:
		run.equipment.equip(id)
	run.add_skill_points(4)
	run.skills.grant("shadow_step", true)
	run.skills.grant("crush", true)
	for id in ["blood_rush", "shockwave", "dash_strike", "spore_burst"]:
		run.skills.grant(id, true)
	w.player._cooldowns["dash_strike"] = 3.0
	Events.message.emit("[Testiviesti: tavallinen ilmoitus.]", "info")
	Events.message.emit("[Osaaminen saavutti rajan. Taito A nousi tasolle 3.]", "skill")
	Events.message.emit("[UUSI TAITO: Taito B]", "highlight")
	Events.message.emit("[Varoitus: testi.]", "warn")
	Events.message.emit("[Uusi taito saavutettu: Taito C.]", "milestone")
	hud._zone_label.text = "Paikkamerkkialue"
	hud._prompt.text = "F  Tutki"
	hud._target_panel.visible = true
	hud._target_name.text = "Testiolento"
	hud._target_hp.text = "12 / 20"
	hud._target_bar.value = 0.6
	Events.appraisal_report.emit(["Arviointi: Testiolento", "Vaarallisuus: kohtalainen", "Nopeus: sinua nopeampi", "Vahinko 6   ·   Vauhti 3.2   ·   Ennakkovaroitus 0.60 s", "Testirivi pidemmällä selitteellä, joka rivittyy usealle riville kortin sisällä ja näyttää kuinka teksti sopii."])
	await get_tree().create_timer(0.8).timeout
	await _shot("05_hud")
	# vaalea tausta HUD:n alle (palkkien erottuvuus vaaleaa maastoa vasten)
	var light := CanvasLayer.new()
	light.layer = hud.layer - 1
	var lr := ColorRect.new()
	lr.color = Color(0.78, 0.72, 0.58)
	lr.set_anchors_preset(Control.PRESET_FULL_RECT)
	light.add_child(lr)
	add_child(light)
	await get_tree().process_frame
	await _shot("05b_hud_vaalea")
	light.queue_free()
	hud._on_appraisal_report([])
	hud._appraise_panel.visible = false
	hud._target_panel.visible = false
	for tab in ["inv", "skills", "settings"]:
		hud._menu_tab = tab
		hud._set_menu(true)
		if hud._pause != null:
			hud._close_pause()
			hud._menu.visible = true
		await get_tree().create_timer(0.8).timeout
		await _shot("06_hahmovalikko_" + tab)
	hud._set_menu(false)
	hud._toggle_pause()
	await get_tree().create_timer(0.5).timeout
	await _shot("07_taukovalikko")
	hud._close_pause()
	var box := LootChest.new()
	box.region_id = "r1"
	box.world_id = -999
	box.label = "Paikkamerkki-arkku"
	box._local_contents = [{"kind": "item", "id": "mineral", "count": 2}, {"kind": "item", "id": "glow_mushroom", "count": 1}, {"kind": "key", "id": "map"}, {"kind": "equip", "id": "helm_crest"}]
	w.add_child(box)
	hud._open_loot(box)
	await get_tree().create_timer(0.5).timeout
	await _shot("08_loot")
	hud._close_loot()
	box.queue_free()
	hud.debug_map_def = {"name": "Paikkamerkkialue", "cave": {
		"bounds": {"min": [-40, 0, -40], "max": [40, 30, 40]},
		"halls": [{"center": [-20, 10, -10], "radii": [9, 4, 7]}, {"center": [12, 10, 5], "radii": [11, 4, 9]}, {"center": [0, 10, 28], "radii": [7, 4, 6]}],
		"tubes": [{"points": [[-20, 10, -10], [-4, 10, -2], [12, 10, 5]], "radius": [2.5, 2.5, 2.5]}, {"points": [[12, 10, 5], [6, 10, 18], [0, 10, 28]], "radius": [2.5, 2.5, 2.5]}],
		"pits": [], "solids": []}}
	hud._toggle_map()
	await get_tree().create_timer(0.5).timeout
	await _shot("09_kartta")
	hud._toggle_map()
	hud.debug_map_def = {}
	run.progression.xp = 1.0e9
	var forms_backup: Dictionary = run.forms
	run.forms = {
		run.form_id: forms_backup[run.form_id],
		"x1": {"name": "Muoto A", "desc": "Paikkamerkkikuvaus muodosta.", "from": [run.form_id], "conditions": {}, "bonus": {"attack": 3, "defense": 1}, "skills": [], "level_cap": 20},
		"x2": {"name": "Muoto B", "desc": "Toinen paikkamerkkikuvaus.", "from": [run.form_id], "conditions": {}, "bonus": {"speed": 2, "magic": 2}, "skills": [], "level_cap": 20},
	}
	hud._set_evo(true)
	await get_tree().create_timer(0.5).timeout
	await _shot("10_evoluutioruutu")
	hud._set_evo(false)
	run.forms = forms_backup
	var bp := BugPrompt.new()
	add_child(bp)
	await get_tree().create_timer(0.5).timeout
	await _shot("11_bugiraportti")
	get_tree().paused = false
	BugPrompt.typing = false
	bp.queue_free()
	hud._zone_label.text = "Paikkamerkkialue"
	hud._on_player_died("Testikuolinsyy")
	await get_tree().create_timer(2.6).timeout
	await _shot("12_kuolemaruutu")
	w.queue_free()
	await get_tree().process_frame


func _intro() -> void:
	var w: World = load("res://world/world.tscn").instantiate()
	GameState.new_world(4321)
	add_child(w)
	await get_tree().create_timer(5.0).timeout
	var it := Intro.new()
	it.host = w
	add_child(it)
	it._label.text = "[Herää. Olet heikoin.]"
	it._label.modulate.a = 1.0
	it._bar.modulate.a = 1.0
	it._bar.value = 0.7
	for _i in 20:
		it._label.modulate.a = 1.0
		it._bar.modulate.a = 1.0
		it._bar.value = 0.7
		it._veil.visible = false
		await get_tree().process_frame
	await _shot("13_intro")


func _shot(name_v: String) -> void:
	if not _only.is_empty():
		var hit := false
		for o in _only:
			hit = hit or name_v.contains(o)
		if not hit:
			return
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(_out + name_v + ".png"))
	print("kuva ", name_v, " ", img.get_size())
