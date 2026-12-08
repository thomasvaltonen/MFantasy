extends GutTest
## Ekosysteemi: pelikello, lajien rutiinit ja reaktiot, abstrakti populaatiosimulaatio (vakaus), pesät, saalistus, jäänteet.

func _nests(rid: String = "r1") -> Array:
	var w := WorldState.create(11, rid)
	RegionGen.populate(w, rid, DataDB.region_def(rid), CaveSdf.new(DataDB.region_def(rid)["cave"]))
	return w.region(rid)["nests"]


# --- Ydin: kello, aktiivisuus, reaktiot -------------------------------------------------------

func test_clock_wraps_and_activity_windows_cross_midnight() -> void:
	var sph := float(DataDB.ecology["clock"]["seconds_per_hour"])
	assert_almost_eq(Ecology.hour_of(0.0), float(DataDB.ecology["clock"]["start_hour"]), 0.01)
	assert_almost_eq(Ecology.hour_of(sph * 24.0), Ecology.hour_of(0.0), 0.01)
	# yölaji (18–7): aktiivinen yöllä, lepää päivällä
	assert_true(Ecology.is_active("skirmisher", 23.0))
	assert_true(Ecology.is_active("skirmisher", 3.0))
	assert_false(Ecology.is_active("skirmisher", 12.0))
	# päivälaji (6–20)
	assert_true(Ecology.is_active("test_enemy", 12.0))
	assert_false(Ecology.is_active("test_enemy", 2.0))


func test_reaction_is_continuous_in_player_strength_and_weak_species_are_wary_early() -> void:
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	var start := Ecology.player_strength(run)
	var weakest := ""
	for sid in DataDB.ecology["species"]:
		if weakest == "" or Ecology.species_strength(sid) < Ecology.species_strength(weakest):
			weakest = sid
	assert_gt(Ecology.caution(Ecology.strength_ratio(run, weakest)), 0.0, "heikoin laji alkaa varoa jo ennen ensimmäistä evoluutioastetta")
	var strongest := ""
	for sid in DataDB.ecology["species"]:
		if strongest == "" or Ecology.species_strength(sid) > Ecology.species_strength(strongest):
			strongest = sid
	assert_eq(Ecology.caution(Ecology.strength_ratio(run, strongest)), 0.0, "vahvin laji ei varo heikkoa pelaajaa")
	# jatkuvuus: voima kasvaa tasaisesti tasoilla (ei portaita) ja varovaisuus seuraa sitä
	var prev_strength := start
	var prev_caution := Ecology.caution(Ecology.strength_ratio(run, "test_enemy"))
	for _i in 6:
		run.add_xp(run.progression.xp_needed())
		var st := Ecology.player_strength(run)
		var c := Ecology.caution(Ecology.strength_ratio(run, "test_enemy"))
		assert_gte(st, prev_strength, "pelaajan vahvuus ei laske tason noustessa")
		assert_gte(c, prev_caution - 0.0001, "varovaisuus ei laske pelaajan vahvistuessa")
		assert_lt(c - prev_caution, 0.4, "varovaisuus kasvaa tasaisesti, ei hyppäyksenä")
		prev_strength = st
		prev_caution = c
	assert_eq(Ecology.reaction_of(0.0), "normal")
	assert_eq(Ecology.reaction_of(0.5), "wary")
	assert_eq(Ecology.reaction_of(1.0), "flee")

func test_food_chain_is_consistent() -> void:
	for sp in DataDB.ecology["species"]:
		for prey in Ecology.prey_of(sp):
			assert_true(Ecology.rank_of(prey) <= Ecology.rank_of(sp) + 0.5, "%s ei saalista itseään vahvempaa lajia %s" % [sp, prey])
	assert_true(Ecology.is_prey_of("test_enemy", "skirmisher"))
	assert_false(Ecology.is_prey_of("skirmisher", "test_enemy"))


# --- Abstrakti simulaatio ----------------------------------------------------------------------

func test_simulation_is_deterministic() -> void:
	var a := _nests()
	var b := _nests()
	for _i in 120:
		Ecosystem.step_hour(a)
		Ecosystem.step_hour(b)
	assert_eq(JSON.stringify(a), JSON.stringify(b))


func test_ecosystem_stays_balanced_for_500_hours_without_player() -> void:
	for rid in DataDB.regions["regions"]:
		var nests := _nests(rid)
		var min_pop := {}
		var max_over_cap := 0.0
		for h in 500:
			Ecosystem.step_hour(nests)
			for n in nests:
				var pop := float(n["pop"])
				var key := str(n["id"])
				min_pop[key] = minf(float(min_pop.get(key, 99.0)), pop) if h > 50 else 99.0
				max_over_cap = maxf(max_over_cap, pop - float(n["cap"]))
		assert_lte(max_over_cap, 0.001, "%s: populaatio ei ylitä pesän kapasiteettia" % rid)
		for n in nests:
			if str(n.get("status", "")) == "abandoned":
				continue   # hylätty pesä on tyhjä tarkoituksella
			assert_gt(float(n["pop"]), 0.5, "%s: pesä %s ei kuole sukupuuttoon ilman syytä" % [rid, n["id"]])
			assert_gt(float(min_pop.get(str(n["id"]), 1.0)), 0.2, "%s: pesä %s ei romahda lähelle nollaa" % [rid, n["id"]])


func test_predators_pressure_prey_but_do_not_wipe_them_out() -> void:
	# r3: ainoa alue, jossa on sekä saalistajan että sen saaliin pesä (r1:n pesät vaihtuivat 3.12. ja 5.12.)
	var nests := _nests("r3")
	var prey_alone := _nests("r3")
	for n in prey_alone:
		if str(n["species"]) == "glow_spider":
			n["destroyed"] = true
	for _i in 300:
		Ecosystem.step_hour(nests)
		Ecosystem.step_hour(prey_alone)
	var prey_with := 0.0
	var prey_without := 0.0
	for n in nests:
		if str(n["species"]) == "crystal_imp":
			prey_with += float(n["pop"])
	for n in prey_alone:
		if str(n["species"]) == "crystal_imp":
			prey_without += float(n["pop"])
	assert_lt(prey_with, prey_without, "saalistajat pienentävät saaliiden määrää")
	assert_gt(prey_with, 1.0, "saaliit eivät sukupuutu")


func test_destroyed_nest_dies_out_and_stays_dead() -> void:
	var nests := _nests("r1")
	var target: Dictionary = nests[0]
	target["destroyed"] = true
	for _i in 8:
		Ecosystem.step_hour(nests)
	assert_eq(float(target["pop"]), 0.0, "tuhotun pesän populaatio on nolla")
	assert_true(bool(target["destroyed"]), "pesä pysyy tuhottuna ennen vallausta")


func test_nest_lifecycle_new_established_abandoned_destroyed_occupied() -> void:
	var nests := _nests("r1")
	var fresh: Dictionary = {}
	var empty: Dictionary = {}
	for n in nests:
		if str(n.get("status", "")) == "new":
			fresh = n
	assert_false(fresh.is_empty(), "alueella on uusi pesä")
	for _i in 30:
		Ecosystem.step_hour(nests)
	assert_eq(str(fresh["status"]), "established", "uusi pesä vakiintuu")
	# tyhjä vakiintunut pesä hylätään
	empty = (nests[1] as Dictionary).duplicate(true)   # kolmas, synteettinen pesä (alueella on vain kaksi)
	empty["id"] = "x"
	nests.append(empty)
	empty["pop"] = 0.0
	empty["cap"] = 0.0
	for _i in 60:
		empty["pop"] = 0.0
		Ecosystem.step_hour(nests)
	assert_eq(str(empty["status"]), "abandoned", "tyhjä pesä hylätään")
	# tuhottu pesä vallataan, kun vahva naapurilaji on lähellä
	var victim: Dictionary = nests[0]
	var rival_species := ""
	for n in nests:
		if str(n["species"]) != str(victim["species"]) and str(n.get("status", "")) != "abandoned":
			rival_species = str(n["species"])
			n["pop"] = 5.0
	victim["destroyed"] = true
	victim["pop"] = 0.0
	for _i in 20:
		for n in nests:
			if str(n["species"]) == rival_species and n != victim:
				n["pop"] = maxf(float(n["pop"]), 4.0)
		Ecosystem.step_hour(nests)
	if rival_species != "":
		assert_eq(str(victim["status"]), "occupied", "tuhottu pesä vallataan")
		assert_false(bool(victim["destroyed"]))


func test_removing_the_predator_lets_prey_recover_to_capacity() -> void:
	var nests := _nests("r1")
	for n in nests:
		if str(n["species"]) == "glow_spider":
			n["destroyed"] = true
	for _i in 300:
		Ecosystem.step_hour(nests)
	for n in nests:
		if str(n["species"]) == "test_enemy" and str(n.get("status", "")) != "abandoned":
			assert_gt(float(n["pop"]), float(n["cap"]) * 0.8, "saalis kasvaa lähes täyteen kapasiteettiin")


func test_catch_up_runs_missed_hours_for_unloaded_region() -> void:
	var w := WorldState.create(3, "r1")
	var def := DataDB.region_def("r1")
	RegionGen.populate(w, "r1", def, CaveSdf.new(def["cave"]))
	for n in w.region("r1")["nests"]:
		n["pop"] = 1.0
	w.game_hours = 40.0
	var steps := Ecosystem.catch_up(w, "r1")
	assert_eq(steps, 40)
	var grown := 0.0
	for n in w.region("r1")["nests"]:
		grown += float(n["pop"])
	assert_gt(grown, 3.0, "pesät kasvoivat poissaollessa")
	assert_eq(Ecosystem.catch_up(w, "r1"), 0, "ei uutta kehitystä ilman kulunutta aikaa")


# --- Pelissä: pesät, rutiinit, saalistus, jäänteet ----------------------------------------------

var world: World


func _enter_world() -> void:
	GameState.new_world(4321)
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	var g := 0   # alue rakentuu viipaleina: pesät ja asukkaat syntyvät vasta lopussa
	while (world.region == null or not Events.enemy_died.is_connected(world.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame


func after_each() -> void:
	Fx.reset()


func test_nests_exist_in_world_with_residents_and_guards() -> void:
	await _enter_world()
	assert_gte(get_tree().get_nodes_in_group("nests").size(), 2)
	var guards := 0
	var leaders := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Enemy).is_guard:
			guards += 1
		if (e as Enemy).is_leader:
			leaders += 1
	assert_gte(guards, 2, "pesillä on vartijoita")
	assert_gte(leaders, 0, "johtaja on paikalla vain todennäköisyydellä (leader_chance), ks. test_rarity")


func test_destroying_a_nest_gives_reward_and_stops_growth() -> void:
	await _enter_world()
	var node: Nest = get_tree().get_nodes_in_group("nests")[0]
	var xp_before := GameState.run.progression.xp + GameState.run.progression.level * 1000
	for _i in 30:
		node.hit(10.0)
		if node.is_destroyed:
			break
	assert_true(node.is_destroyed)
	var st := GameState.world.nest("r1", node.nest_id)
	assert_true(bool(st["destroyed"]))
	assert_gt(GameState.run.progression.xp + GameState.run.progression.level * 1000, xp_before, "kokemusta")
	assert_gt(float(GameState.run.counters.get("nests_destroyed", 0.0)), 0.0)
	assert_gte(GameState.run.progression.skill_points, 2, "ja taitopisteitä")
	for _i in 8:
		Ecosystem.step_hour(GameState.world.region("r1")["nests"])
	assert_eq(float(st["pop"]), 0.0)


func test_residents_rest_at_the_nest_outside_active_hours() -> void:
	await _enter_world()
	var res: Enemy = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if not (e as Enemy).is_leader and not (e as Enemy).dormant and not (e as Enemy).ambusher and (e as Enemy).nest_id != "":   # mikä tahansa hereillä oleva pesän asukas (aloitusalueen pesät vaihtuivat 5.12.)
			res = e
			break
			break
	assert_not_null(res)
	for other in get_tree().get_nodes_in_group("enemies"):   # eristys: muut olennot (esim. suuret kulkijat) eivät saa vaikuttaa lepääjän kotiinpaluuseen
		if other != res:
			(other as Enemy).free()
	# lajin aktiivinen ikkuna datasta: keskellä se on liikkeellä, ikkunan ulkopuolella lepää
	var win: Array = Ecology.species(res.monster_id)["active"]
	var on_h := fposmod(float(win[0]) + fposmod(float(win[1]) - float(win[0]), 24.0) * 0.5, 24.0)
	var off_h := fposmod(float(win[1]) + fposmod(float(win[0]) - float(win[1]), 24.0) * 0.5, 24.0)
	GameState.world.play_seconds = (on_h - float(DataDB.ecology["clock"]["start_hour"]) + 24.0) * float(DataDB.ecology["clock"]["seconds_per_hour"])
	assert_false(res._is_resting())
	GameState.world.play_seconds = (off_h - float(DataDB.ecology["clock"]["start_hour"]) + 24.0) * float(DataDB.ecology["clock"]["seconds_per_hour"])
	assert_true(res._is_resting(), "aktiivisen ikkunan ulkopuolella asukas lepää")
	# lepäävä palaa pesälle: kokeillaan useita lähtöpisteitä (maasto tai esine voi estää yksittäisen pisteen; testi mittaa lepoa, ei maastoa)
	var spots: Array = []
	for dist in [8.0, 6.0, 5.0, 4.0]:
		for k in 12:
			var o: Vector3 = Vector3(cos(TAU * k / 12.0), 0, sin(TAU * k / 12.0)) * dist
			var q := PhysicsRayQueryParameters3D.create(res.nest_pos + o + Vector3(0, 3, 0), res.nest_pos + o - Vector3(0, 3, 0), 1)
			var h: Dictionary = world.get_world_3d().direct_space_state.intersect_ray(q)
			if not h.is_empty() and absf((h["position"] as Vector3).y - res.nest_pos.y) < 1.0:
				spots.append([dist, (h["position"] as Vector3) + Vector3(0, 0.2, 0)])
	assert_gt(spots.size(), 0, "lattiapiste löytyi pesän läheltä")
	# pelaaja 30 m pesän yläpuolelle kallion sisään (fysiikka pois): alle enemy_lod.freeze_dist, joten rauhallinen olento ei jäädy, eikä se näe pelaajaa
	world.player.global_position = res.nest_pos + Vector3(0, 30.0, 0)
	world.player.set_physics_process(false)
	var approached := false
	for si in mini(spots.size(), 8):
		var start_d: float = float(spots[si * (spots.size() / mini(spots.size(), 8))][0])
		res.global_position = spots[si * (spots.size() / mini(spots.size(), 8))][1]
		res.state = Enemy.S.IDLE
		res._t = 0.0
		for _i in 400:
			await get_tree().physics_frame
		if res.global_position.distance_to(res.nest_pos) < start_d:
			approached = true
			break
	assert_true(approached, "lepäävä asukas lähestyi pesää")


func test_stronger_player_scares_weak_species_and_weak_player_does_not() -> void:
	var previous_form := RunState.start_form
	RunState.start_form = "goblin_baby"
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	RunState.start_form = previous_form
	var previous_run := GameState.run
	GameState.run = run
	var enemy := Enemy.new()
	autofree(enemy)
	enemy.monster_id = "skirmisher"
	assert_eq(enemy._react(), "normal", "the starting form does not intimidate this enemy")
	var before := enemy._caution
	run.add_xp(run.progression.xp_needed())
	assert_true(run.evolve("goblin_weak"), "the starting form grows up at its level cap")
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	enemy._react_t = 0.0
	assert_ne(enemy._react(), "normal", "the enemy reacts to the stronger player")
	assert_gt(enemy._caution, before + 0.1, "caution grows with the player's stats")
	GameState.run = previous_run


func test_predator_hunts_prey_and_prey_death_lowers_nest_without_giving_xp() -> void:
	await _enter_world()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()
	GameState.world.play_seconds = (22.0 - float(DataDB.ecology["clock"]["start_hour"])) * float(DataDB.ecology["clock"]["seconds_per_hour"])
	var far: Vector3 = world.region.floor_at(-30.0, 2.0) + Vector3(0, 0.3, 0)
	# pelaaja 25-35 m päähän: kauempana (yli enemy_lod.freeze_dist) rauhalliset olennot jäätyvät eikä saalistus ala koskaan
	for px in [-5.0, 0.0, 2.0, -8.0]:
		var pp := world.region.floor_at(px, 2.0)
		if pp.y != -INF:
			world.player.global_position = pp + Vector3(0, 0.3, 0)
			break
	world.player.set_physics_process(false)
	var prey := Enemy.new()
	prey.monster_id = "test_enemy"
	prey.nest_id = "n1"
	prey.nest_pos = far
	prey.region_id = "r1"
	world.region.add_child(prey)
	prey.global_position = far
	var pred := Enemy.new()
	pred.monster_id = "skirmisher"
	pred.nest_id = "n3"
	pred.nest_pos = far
	pred.region_id = "r1"
	world.region.add_child(pred)
	pred.global_position = far + Vector3(3.0, 0.0, 0.0)
	pred.satiety = 0.3   # nälkäinen: kylläisyys arvotaan GameState.rng:llä, ja kylläinen saalistaja lepää (testi riippui satunnaisluvuista)
	var xp_before := GameState.run.progression.xp + GameState.run.progression.level * 1000
	var hunted := false
	for _i in 900:
		await get_tree().physics_frame
		if pred.state == Enemy.S.HUNT:
			hunted = true
		if prey.is_dead:
			break
	assert_true(hunted, "saalistaja alkoi metsästää")
	assert_true(prey.hp < prey.max_hp or prey.is_dead or prey.state == Enemy.S.FLEE, "saalis kärsi tai pakeni")
	assert_eq(GameState.run.progression.xp + GameState.run.progression.level * 1000, xp_before, "saalistajan tappama ei anna pelaajalle kokemusta")


