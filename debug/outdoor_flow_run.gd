extends Node
## Ulkoalueen pelattavuustarkistus (4.12.2026): uusi maailma ulkona, pelaajan tavoin
## (1) kävelee kävelyverkkoa pitkin jokaisen puhuttavan hahmon, leiripaikan ja kohteen viereen (tavoitettavuus),
## (2) käy dialogit valintojen kautta: leirin perustaminen, liittolaisuus, asukkaat, palvelu, päätös,
## (3) yöhyökkäys, tallennus ja luku, checkpoint ja kuolema sen jälkeen.
## Tulostaa "OUTDOOR_FLOW {json}". Lokivirheet: aja kääreellä tai grep ERROR. Käyttö: godot --headless --path . debug/outdoor_flow_run.tscn -- [siemen]

var w: World
var rep := {"unreachable": [], "steps": {}, "fails": []}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Intro.prologue_enabled = false
	Instinct.enabled = false
	GameState.new_world(int(a[0]) if a.size() > 0 else 7)
	GameState.intro_pending = false
	GameState.world.current_region = "r6"
	w = load("res://world/world.tscn").instantiate()
	add_child(w)
	Events.player_died.connect(func(c: String) -> void: rep["died"] = [c, Time.get_ticks_msec(), w.player.global_position if w.player != null else Vector3.ZERO])
	_run.call_deferred()


func _ok(step: String, cond: bool, note: String = "") -> void:
	rep["steps"][step] = cond
	if not cond:
		rep["fails"].append(step + (" (" + note + ")" if note != "" else ""))


func _run() -> void:
	var g := 0
	var t0 := Time.get_ticks_msec()
	while (w.region == null or w.player == null or not _built()) and g < 20000:
		g += 1
		if w.player != null:
			w.player.immortal = true   # rakennuksen aikana kuluva nälkä ei saa tappaa mittausta
		await get_tree().physics_frame
	rep["build_s"] = (Time.get_ticks_msec() - t0) / 1000.0
	for _i in 60:
		await get_tree().physics_frame
	rep["dead_after_build"] = GameState.run_is_dead()
	w.player.immortal = true
	await get_tree().create_timer(2.0).timeout
	_ok("checkpoint_on_first_exit", GameState.has_checkpoint())
	# (1) tavoitettavuus: jokainen puhuttava hahmo ja leiripaikka
	var map: RID = w.region.get_world_3d().navigation_map
	var start: Vector3 = w.player.global_position
	var targets: Array = []
	for t in get_tree().get_nodes_in_group("interactables"):
		if t is DialogueTrigger:
			targets.append([(t as DialogueTrigger).dialogue_id, (t as Node3D).global_position])
	rep["talkers"] = targets.size()
	var starts: Array = [start]
	if w.region.arrival.has("road_village"):
		starts.append(w.region.arrival["road_village"])   # kylä on tukon takana: sinne kuljetaan metsätien kautta
	for tg in targets:
		var at: Vector3 = tg[1]
		var cp := NavigationServer3D.map_get_closest_point(map, at)
		var reach := false
		for st in starts:
			var path := NavigationServer3D.map_get_path(map, NavigationServer3D.map_get_closest_point(map, st), cp, true)
			if path.size() >= 2 and (path[path.size() - 1] as Vector3).distance_to(cp) < 0.5 and Vector2(cp.x, cp.z).distance_to(Vector2(at.x, at.z)) < 3.2:
				reach = true
		if not reach:
			rep["unreachable"].append([tg[0], [snappedf(at.x, 0.1), snappedf(at.y, 0.1), snappedf(at.z, 0.1)]])
	# (2) leirin kulku dialogien kautta
	var world: WorldState = GameState.world
	var site := str((DataDB.community["sites"] as Dictionary).keys()[0])
	var d := Dialogue.new("camp_site_" + site)
	d.choose(0)
	_ok("found_by_dialogue", Community.founded(world))
	await get_tree().process_frame
	await get_tree().process_frame
	var camp: OwnCamp = w.region.outdoor.own_camp
	_ok("fire_lit", camp.fire_light != null)
	_ok("fire_rest_dialogue", Dialogue.exists("own_fire"))
	# liittolaisuus: lihaa tiedustelijalle
	GameState.run.pouch["raw_meat"] = 5
	var sc := Dialogue.new("ember_scout")
	_pick(sc, "Do the old ones eat well?")
	_pick(sc, "")   # hyväksy
	sc = Dialogue.new("ember_scout")
	_pick(sc, "I brought meat.")
	_ok("ember_food_claimed", Quests.claimed(world, "ember_food"))
	sc = Dialogue.new("ember_scout")
	_ok("crafter_offer_visible", _pick(sc, "I have lit a fire of my own."))
	_pick(sc, "Send the crafter.")
	_ok("crafter_resident", Community.has_resident(world, "ember_crafter"))
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("crafter_at_fire", camp.residents.has("ember_crafter"))
	_ok("stranded_visible", camp.residents.has("stranded"))
	# palvelu
	GameState.run.pouch["mineral"] = 3
	GameState.run.pouch["raw_meat"] = 2
	var gear_before := JSON.stringify(GameState.run.equipment.serialize())
	var cr := Dialogue.new("own_crafter")
	_ok("craft_choice", _pick(cr, "Make me something to wear. (3 minerals, 2 raw meat)"))
	_ok("craft_paid", int(GameState.run.pouch.get("mineral", 0)) == 0)
	var gear_after := JSON.stringify(GameState.run.equipment.serialize())
	_ok("craft_gave_gear", gear_after != gear_before)
	# toinen asukas: sudet
	var k: Dictionary = world.flags.get("kills", {})
	k["gray_wolf"] = 2
	world.flags["kills"] = k
	var tk := Dialogue.new("ember_tracker_stranded")
	_ok("tracker_choice", _pick(tk, "The wolves are dead. I have a fire. Come."))
	_ok("tracker_resident", Community.has_resident(world, "ember_tracker"))
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("tracker_at_fire", camp.residents.has("ember_tracker") and not camp.residents.has("stranded"))
	# paine ja päätös
	for _h in 20:
		Community.step_hour(world)
	rep["pressure"] = Community.state(world)["pressure"]
	rep["rank"] = Community.rank_name(world)
	var td := Dialogue.new("own_tracker")
	_ok("decision_offered", _pick(td, "The others say you wanted to ask me something."), "rank %d pressure %.2f" % [Community.rank(world), float(rep["pressure"])])
	_pick(td, "Set snares and take only what the land can spare.")
	_ok("decision_set", Community.decision(world, "game") == 2)
	# yöhyökkäys
	var n := camp.raid(5)
	_ok("raid_spawned", n > 0)
	for e in camp.raiders.duplicate():
		(e as Enemy).queue_free()
	await get_tree().create_timer(1.5).timeout
	_ok("raid_defended", camp.raiders.is_empty())
	# tallennus ja luku
	rep["save_flags"] = [GameState.saving_enabled, GameState.autosave_enabled, GameState.world != null, GameState.run_is_dead(), WorldState._path()]
	_ok("save", GameState.autosave())
	var ws := WorldState.read()
	_ok("load_keeps_camp", ws != null and str((ws.flags.get("community", {}) as Dictionary).get("site", "")) == site)
	# kuolema checkpointin jälkeen
	GameState._on_player_died("flow")
	GameState.restart_after_death()
	_ok("death_returns_outside", GameState.world.current_region == "r6")
	_ok("checkpoint_before_camp", not Community.founded(GameState.world), "checkpoint on ulostulon hetkeltä")
	print("OUTDOOR_FLOW " + JSON.stringify(rep))
	get_tree().quit(0)


## Valitsee näkyvän valinnan tekstin alun perusteella ("" = ensimmäinen). Palauttaa, löytyikö.
func _pick(d: Dialogue, starts: String) -> bool:
	var vis := d.choices()
	for i in vis.size():
		if starts == "" or str(vis[i]["text"]).begins_with(starts):
			d.choose(i)
			return true
	return false


## Alue on rakennettu loppuun (Region kytkee kuolemansignaalin viimeisenä ennen build_finished-signaalia).
func _built() -> bool:
	return w.region != null and Events.enemy_died.is_connected(w.region._on_enemy_died)
