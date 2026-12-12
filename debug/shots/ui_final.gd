extends Node
## Kehittäjätyökalu: kuvakaappaukset UI-näkymistä paikkamerkkisisällöllä (ei oikeaa pelisisältöä) kansioon debug/output/ui_options/final/.
## Käyttö: godot --path . debug/shots/ui_final.tscn

const OUT := "res://debug/output/ui_options/final/"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size = Vector2i(1600, 900)
	GameState.new_world(4321)
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	await get_tree().create_timer(5.0).timeout
	var hud: Hud = w.hud
	# 1. HUD ja järjestelmäviestit (paikkamerkit)
	Events.message.emit("[Testiviesti: tavallinen ilmoitus.]", "info")
	Events.message.emit("[Osaaminen saavutti rajan. Taito A nousi tasolle 3.]", "skill")
	Events.message.emit("[UUSI TAITO: Taito B]", "highlight")
	Events.message.emit("[Varoitus: testi.]", "warn")
	await get_tree().create_timer(0.6).timeout
	await _shot("hud")
	# 2. Taukovalikko
	hud._toggle_pause()
	await get_tree().create_timer(0.4).timeout
	await _shot("taukovalikko")
	hud._close_pause()
	# 3. Loot-ikkuna (perusesineet ja paikkamerkkiavain, ei varusteita)
	var box := LootChest.new()
	box.region_id = "r1"
	box.world_id = -999
	box.label = "Paikkamerkki-arkku"
	box._local_contents = [{"kind": "item", "id": "mineral", "count": 2}, {"kind": "item", "id": "glow_mushroom", "count": 1}, {"kind": "key", "id": "map"}]
	w.add_child(box)
	hud._open_loot(box)
	await get_tree().create_timer(0.4).timeout
	await _shot("loot")
	hud._close_loot()
	box.queue_free()
	# 4. Kartta (synteettinen paikkamerkkikartta)
	hud.debug_map_def = {"name": "Paikkamerkkialue", "cave": {
		"bounds": {"min": [-40, 0, -40], "max": [40, 30, 40]},
		"halls": [{"center": [-20, 10, -10], "radii": [9, 4, 7]}, {"center": [12, 10, 5], "radii": [11, 4, 9]}, {"center": [0, 10, 28], "radii": [7, 4, 6]}],
		"tubes": [{"points": [[-20, 10, -10], [-4, 10, -2], [12, 10, 5]], "radius": [2.5, 2.5, 2.5]}, {"points": [[12, 10, 5], [6, 10, 18], [0, 10, 28]], "radius": [2.5, 2.5, 2.5]}],
		"pits": [], "solids": []}}
	hud._toggle_map()
	await get_tree().create_timer(0.4).timeout
	await _shot("kartta")
	hud._toggle_map()
	hud.debug_map_def = {}
	# 5. Evoluutioruutu (paikkamuodot)
	var run := GameState.run
	run.progression.xp = 1.0e9
	var forms_backup: Dictionary = run.forms
	run.forms = {
		run.form_id: forms_backup[run.form_id],
		"x1": {"name": "Muoto A", "desc": "Paikkamerkkikuvaus muodosta.", "from": [run.form_id], "conditions": {}, "bonus": {"attack": 3, "defense": 1}, "skills": [], "level_cap": 20},
		"x2": {"name": "Muoto B", "desc": "Toinen paikkamerkkikuvaus.", "from": [run.form_id], "conditions": {}, "bonus": {"speed": 2, "magic": 2}, "skills": [], "level_cap": 20},
	}
	hud._set_evo(true)
	await get_tree().create_timer(0.4).timeout
	await _shot("evoluutioruutu")
	hud._set_evo(false)
	run.forms = forms_backup
	# 6. Kuolemaruutu
	hud._zone_label.text = "Paikkamerkkialue"
	hud._on_player_died("Testikuolinsyy")
	await get_tree().create_timer(2.6).timeout
	await _shot("kuolemaruutu")
	w.queue_free()
	await get_tree().process_frame
	# 7. Aloitusnäyttö
	GameState.world = null
	var ss: Node = load("res://ui/start_screen.tscn").instantiate()
	add_child(ss)
	await get_tree().create_timer(3.0).timeout
	await _shot("aloitusnaytto")
	get_tree().quit()


func _shot(name_v: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(ProjectSettings.globalize_path(OUT + name_v + ".png")).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name_v + ".png"))
