extends Node
## Kehittäjäkäynnistin: tavallinen peli annetussa muodossa ja tasolla (ei intro, ei tallennusta).
## Käyttö: godot --path . debug/play/play_form.tscn -- <muoto> [taso] [alue] [--godmode]
## Pelaaja syntyy alueen tavalliseen aloituspaikkaan.

func _ready() -> void:
	var a: Array = Array(OS.get_cmdline_user_args()).filter(func(s): return not str(s).begins_with("--"))
	var form: String = a[0] if a.size() > 0 else "goblin_warlord"
	var rid: String = a[2] if a.size() > 2 else "r1"
	Intro.prologue_enabled = false
	Instinct.enabled = false
	RunState.start_form = "goblin_baby"
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(int(Time.get_unix_time_from_system()) % 100000)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = rid
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	var guard := 0
	while (w.region == null or w.player == null) and guard < 4000:
		guard += 1
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var run := GameState.run
	var cap := int(run.forms[form]["level_cap"])
	var lvl: int = int(a[1]) if a.size() > 1 else cap
	# Sama polku kuin pelissä: jokainen edeltävä muoto kasvatetaan tasokattoon ja kehitetään (bonus, kasvu ja muodon taidot),
	# kohdemuoto sitten pyydettyyn tasoon. Pelkkä form_id:n vaihto jätti heikon goblinin statit (4.12. käyttäjä).
	var chain: Array = [form]
	while str(chain[0]) != run.form_id:
		var prev: Array = run.forms[chain[0]].get("from", [])
		if prev.is_empty():
			break
		chain.push_front(str(prev[0]))
	if str(chain[0]) == run.form_id:
		chain.pop_front()
	for fid in chain:
		while not run.progression.at_cap():
			run.add_xp(run.progression.xp_needed() + 1.0)
		run.force_evolve(str(fid))
	while run.progression.level < lvl:
		run.add_xp(run.progression.xp_needed() + 1.0)
	w.player._apply_form()
	w.player._refresh_derived()
	w.player.vitals.heal(999999.0)
	Events.message.emit("[Test start: form %s, level %d]" % [str(run.forms[form].get("name", form)), run.progression.level], "info")
