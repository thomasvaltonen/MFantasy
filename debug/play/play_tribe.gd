extends Node
## Kehittäjäkäynnistin: vahva hahmo heimopesän laidalle (ei tallenna). Käyttö: godot --path . debug/play/play_tribe.tscn -- [alue] [heimo]
## Oletus: pesä, jossa ei ole jättiläistä. K-näppäimiä ei lisätä: peli on muuten tavallinen.

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var rid: String = a[0] if a.size() > 0 else "r4"
	Intro.prologue_enabled = false
	Instinct.enabled = false
	RunState.start_form = "goblin_weak"
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(int(Time.get_unix_time_from_system()) % 100000)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = rid
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	var guard := 0
	while (w.region == null or w.region._tribe_watches.is_empty() or w.player == null) and guard < 4000:
		guard += 1
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var run := GameState.run
	run.form_id = "goblin_crusher"
	run.progression.cap_override = int(run.forms["goblin_crusher"]["level_cap"])
	while run.progression.level < 28:
		run.add_xp(run.progression.xp_needed() + 1.0)
	w.player._apply_form()
	w.player._refresh_derived()
	w.player.vitals.heal(999999.0)
	run.pouch["mineral"] = 20
	var gid: String = a[1] if a.size() > 1 else str(w.region._tribe_watches.keys()[0])
	var watch: TribeWatch = w.region._tribe_watches[gid]
	# aloituspaikka: kävelyreitti sisimmästä kammiosta, noin 25 m päässä johtajasta
	var from: Vector3 = watch.rooms[watch.rooms.size() - 1]
	var best := from
	for i in 24:
		var at := from + Vector3(12.0, 0, 0).rotated(Vector3.UP, TAU * i / 24.0)
		var f := w.region.floor_near(at.x, at.z, from.y + 2.0)
		if f.y != -INF and absf(f.y - from.y) < 2.0 and watch.leader != null and f.distance_to(watch.leader.global_position) > best.distance_to(watch.leader.global_position):
			best = f
	w.player.global_position = best + Vector3(0, 0.3, 0)
	Events.message.emit("[Test start: a strong goblin at the edge of a den. Stones: 20]", "info")
