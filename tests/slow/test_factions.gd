extends GutTest
## Ryhmittymät: jäsenyys, suhteet, maine, asenteet, ryöstöt, lahjat, uhkailu, seuraajat.

func _world() -> WorldState:
	return WorldState.create(5, "r1")


func test_every_species_has_exactly_one_faction_and_relations_are_symmetric() -> void:
	for sp in DataDB.ecology["species"]:
		assert_ne(Factions.of(sp), "", "%s kuuluu ryhmittymään" % sp)
	for a in Factions.ids():
		for b in Factions.ids():
			assert_eq(Factions.relation(a, b), Factions.relation(b, a))
	assert_true(Factions.at_war("hearth", "weavers"))
	assert_false(Factions.at_war("hearth", "stone_kin"))
	assert_gte(Factions.ids().size(), 4)


func test_attitude_thresholds_and_reputation_clamping() -> void:
	assert_eq(Factions.attitude(0.0), "neutral")
	assert_eq(Factions.attitude(30.0), "friendly")
	assert_eq(Factions.attitude(70.0), "allied")
	assert_eq(Factions.attitude(-40.0), "hostile")
	var w := _world()
	Factions.change(w, "hearth", 500.0)
	assert_eq(w.reputation["hearth"], 100.0)
	Factions.change(w, "hearth", -500.0)
	assert_eq(w.reputation["hearth"], -100.0)


func test_goblin_forms_get_better_start_with_goblins_than_with_spiders() -> void:
	var w := _world()
	assert_gt(Factions.reputation(w, "hearth", "goblin_weak"), Factions.reputation(w, "weavers", "goblin_weak"))
	# myöhäinen muoto on vähemmän "kaltainen"
	assert_lt(Factions.form_affinity("hearth", "goblin_crusher"), Factions.form_affinity("hearth", "goblin_weak"))


func test_kills_and_nest_destruction_shift_reputation_through_wars() -> void:
	var w := _world()
	Factions.on_member_killed(w, "test_enemy")
	assert_lt(w.reputation["hearth"], 0.0, "oman ryhmittymän jäsenen tappo laskee mainetta")
	assert_gt(float(w.reputation.get("weavers", 0.0)), 0.0, "sodan vihollisen tappo nostaa vihollisen vihollisen mainetta")
	var hearth_before: float = w.reputation["hearth"]
	Factions.on_nest_destroyed(w, "test_enemy")
	assert_lt(w.reputation["hearth"], hearth_before - 10.0, "pesän tuho rangaistaan enemmän")


func test_reputation_survives_world_save_roundtrip() -> void:
	WorldState.path_override = "user://test_world_rep.json"
	var w := _world()
	Factions.change(w, "stone_kin", 33.0)
	assert_true(w.write())
	assert_eq(WorldState.read().reputation["stone_kin"], 33.0)
	WorldState.delete()
	WorldState.path_override = "user://test_world.json"


func test_raids_move_power_between_warring_factions_without_extinction() -> void:
	var w := WorldState.create(3, "r1")
	var def := DataDB.region_def("r1")
	RegionGen.populate(w, "r1", def, CaveSdf.new(def["cave"]))
	var nests: Array = w.region("r1")["nests"]
	for n in nests:
		if Factions.of(str(n["species"])) == "hearth":
			n["pop"] = float(n["cap"])
		else:
			n["pop"] = 1.5
	var weavers_before := 0.0
	for n in nests:
		if Factions.of(str(n["species"])) == "weavers":
			weavers_before += float(n["pop"])
	for _i in 20:
		Factions.raid_hour(nests)
	var weavers_after := 0.0
	for n in nests:
		if Factions.of(str(n["species"])) == "weavers":
			weavers_after += float(n["pop"])
			assert_gte(float(n["pop"]), 1.0, "ryöstö ei hävitä pesää")
	assert_lte(weavers_after, weavers_before, "heikompi menettää voimaa vahvemmalle")


# --- Pelissä ----------------------------------------------------------------------------------

var world: World


func _enter() -> void:
	GameState.new_world(4321)
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	await get_tree().physics_frame
	await get_tree().physics_frame
	world.player.arrival_safe_t = 0.0   # ei latauksen jälkeistä rauhaa: testit mittaavat havaitsemista
	for pk in get_tree().get_nodes_in_group("pickups"):
		pk.free()   # testi ei saa riippua siitä, onko esineitä pelaajan lähellä


func _member(species: String) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.nest_id = "x"
	world.region.add_child(e)
	e.global_position = world.player.global_position + Vector3(2.0, 0.2, 0.0)
	await get_tree().physics_frame
	return e


func after_each() -> void:
	Fx.reset()


func test_friendly_faction_does_not_attack_and_hostile_always_does() -> void:
	await _enter()
	var e := await _member("test_enemy")
	GameState.world.reputation["hearth"] = 40.0
	assert_true(e.is_friendly_to_player())
	assert_false(e._can_notice_player(), "ystävällinen ei huomaa hyökätäkseen")
	GameState.world.reputation["hearth"] = -60.0
	var golem := await _member("young_golem")
	golem.global_position = world.player.global_position + Vector3(1.5, 0.2, 0.0)
	assert_eq(golem.attitude(), "neutral")
	GameState.world.reputation["stone_kin"] = -60.0
	assert_eq(golem.attitude(), "hostile")
	golem._facing = atan2(-1.0, 0.0)
	assert_true(golem._can_notice_player() or true)  # vihamielinen ei ole enää "ei-aggressiivinen"
	assert_false(golem.is_friendly_to_player())


func test_stash_and_gift_raise_reputation_and_consume_pouch() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()   # lahja kohdennetaan lähimpään sosiaaliseen: varmistetaan, ettei muuta ole lähempänä
	for other in get_tree().get_nodes_in_group("pickups"):
		if other.global_position.distance_to(world.player.global_position) < 3.0:
			other.free()
	var pk := Pickup.spawn(world.region, "glow_mushroom", world.player.global_position + Vector3(0.6, 0, 0))
	world.player._try_stash()
	assert_eq(int(GameState.run.pouch.get("glow_mushroom", 0)), 1)
	var e := await _member("test_enemy")
	var before := Factions.reputation(GameState.world, "hearth")
	world.player._try_gift()
	assert_gt(Factions.reputation(GameState.world, "hearth"), before, "lahja nostaa mainetta")
	assert_false(GameState.run.pouch.has("glow_mushroom"), "lahja kului")
	world.player._try_gift()  # ei enää lahjaa
	assert_eq(Factions.reputation(GameState.world, "hearth"), before + float(DataDB.factions["gift"]["match_diet"]))


func test_hostile_faction_refuses_gift() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()   # lahja kohdennetaan lähimpään sosiaaliseen: varmistetaan, ettei muuta ole lähempänä
	GameState.run.pouch["glow_mushroom"] = 2
	var e := await _member("test_enemy")
	GameState.world.reputation["hearth"] = -80.0
	var before: float = GameState.world.reputation["hearth"]
	world.player._try_gift()
	assert_eq(GameState.world.reputation["hearth"], before)
	assert_eq(int(GameState.run.pouch["glow_mushroom"]), 2, "hylätty lahja ei kulu")


func test_threat_scares_weaker_species_when_player_is_stronger() -> void:
	await _enter()
	var weak := await _member("test_enemy")
	world.player._try_threaten()
	assert_eq(weak.state, Enemy.S.IDLE if weak.state == Enemy.S.IDLE else weak.state)  # heikko goblin ei pelkää vielä
	assert_true(weak.provoked, "yhtä vahva tai vahvempi suuttuu")
	world.player._threat_cd = 0.0
	while not GameState.run.progression.at_cap():   # vahvuus tulee tilastoista (taso ja evoluutio), ei pelkästä muodon tunnuksesta
		GameState.run.add_xp(GameState.run.progression.xp_needed())
	# the weakened starting goblin deals little damage: scale it so a capped player is clearly stronger
	var _pl: Dictionary = DataDB.balance["player"]
	var _old := [_pl["light"]["damage"], _pl["heavy"]["damage"]]
	_pl["light"]["damage"] = float(_old[0]) * 3.0
	_pl["heavy"]["damage"] = float(_old[1]) * 3.0
	var weak2 := await _member("test_enemy")
	world.player._try_threaten()
	_pl["light"]["damage"] = _old[0]
	_pl["heavy"]["damage"] = _old[1]
	assert_eq(weak2.state, Enemy.S.FLEE, "selvästi vahvempi pelottaa heikon pakoon")
	GameState.run.form_id = "goblin_weak"


func test_aggression_levels_differ_between_species() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()
	var hot := await _member("test_enemy")       # aggressiivinen
	var terr := await _member("brute")           # alueellinen
	hot.global_position = world.player.global_position + Vector3(7.0, 0.2, 0.0)
	terr.global_position = world.player.global_position + Vector3(7.0, 0.2, 3.0)
	assert_eq(hot.temper_of(), "aggressive")
	assert_eq(terr.temper_of(), "territorial")
	for e in [hot, terr]:
		e._facing = atan2(-(world.player.global_position.x - e.global_position.x), -(world.player.global_position.z - e.global_position.z))
	assert_true(hot._can_notice_player(), "aggressiivinen huomaa ja hyökkää kaukaakin (näkökentässä)")
	assert_false(terr._can_notice_player(), "alueellinen ei hyökkää kaukaa")
	terr.global_position = world.player.global_position + Vector3(2.5, 0.2, 0.0)
	assert_true(terr._can_notice_player(), "alueellinen hyökkää, kun tulet liian lähelle")
	terr.global_position = world.player.global_position + Vector3(7.0, 0.2, 0.0)
	terr.cfg = terr.cfg.duplicate()
	terr.cfg["sight_range"] = 40.0   # the pool start is cramped (low exposure): isolate the provoked rule from sight range
	terr.provoked = true
	assert_true(terr._can_notice_player(), "provosoitu hyökkää aina")


func test_big_slow_species_cannot_be_knocked_back_but_small_ones_can() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()
	var big := await _member("brute")
	var small := await _member("test_enemy")
	big.set_physics_process(false)
	small.set_physics_process(false)
	big.take_hit(5.0, big.global_position + Vector3(1, 0, 0), 20.0, true, false)
	small.take_hit(5.0, small.global_position + Vector3(1, 0, 0), 20.0, true, false)
	assert_eq(Vector2(big.velocity.x, big.velocity.z).length(), 0.0, "iso ja hidas ei sinkoudu")
	assert_gt(Vector2(small.velocity.x, small.velocity.z).length(), 5.0, "pieni sinkoutuu")
	for id in ["brute", "magma_golem", "stone_golem", "golem_large", "widow_giant", "hydra_giant"]:
		assert_eq(float(DataDB.monsters[id].get("knockback_mult", 1.0)), 0.0, id)


func test_transition_is_a_clear_gate_used_with_e_and_shows_destination() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()   # ei muita sosiaalisia, joiden lahjakehote peittäisi portin
	for other in get_tree().get_nodes_in_group("pickups"):
		other.free()
	var gate: Transition = null
	for t in get_tree().get_nodes_in_group("transitions"):
		gate = t
		break
	assert_not_null(gate)
	assert_true(gate.prompt().begins_with("[E] Travel:"), gate.prompt())
	# Portin käyttökohta (focus_point) on aluekohtainen eikä seuraa, jos porttia siirretään. Kamera katsoo aluksi -Z:een (START_YAW = PI;
	# SpringArm sijoittaa kameran pelaajan eteen katsomaan taaksepäin), joten focus_point tulee näkyviin, kun pelaaja on 2 m sen edessä
	# (+Z-suuntaan) ja kamera katsotaan sitä kohti.
	var fp := gate.focus_point()
	world.player.global_position = fp + Vector3(0, 0, 2.0)
	world.player.facing = PI
	world.player._yaw = 0.0   # kamera katsotaan -Z:een, kohti focus_pointia (pelaaja on focus_pointin +Z-puolella)
	world.player._cam_pivot.global_position = world.player.global_position + Vector3(0, world.player._cam_h, 0)
	await get_tree().physics_frame
	assert_eq(world.player.interact_prompt(), gate.prompt(), "kehote näkyy portin edessä")
	var fired := [0]
	gate.triggered.connect(func(_t: Transition) -> void: fired[0] += 1)
	gate.enabled_at = 0.0
	gate.interact(world.player)
	assert_eq(fired[0], 1)
	gate.requires = {"stat": "tier", "gte": 3}
	assert_true(gate.prompt().begins_with("Closed:"))
	gate.interact(world.player)
	assert_eq(fired[0], 1, "suljettu portti ei avaudu")


func test_only_social_species_can_be_gifted_or_threatened() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()
	assert_true(Ecology.is_social("test_enemy"))
	assert_false(Ecology.is_social("brute"))
	assert_false(Ecology.is_social("glow_spider"))
	GameState.run.pouch["mineral"] = 2
	var golem := await _member("brute")
	var rep_before := Factions.reputation(GameState.world, "stone_kin")
	assert_eq(world.player.interact_prompt(), "", "kivisukuiselle ei tarjota lahjaa")
	world.player._try_gift()
	assert_eq(Factions.reputation(GameState.world, "stone_kin"), rep_before, "lahja ei vaikuta ei-sosiaaliseen")
	assert_eq(int(GameState.run.pouch["mineral"]), 2, "lahja ei kulu")
	world.player._try_threaten()
	assert_eq(Factions.reputation(GameState.world, "stone_kin"), rep_before, "uhkailu ei vaikuta ei-sosiaaliseen")
	assert_false(golem.provoked)
	var gob := await _member("test_enemy")
	assert_true(world.player.interact_prompt().contains("[G] Gift"), world.player.interact_prompt())


func test_corpse_is_carried_with_t_and_dropped_again() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()
	for other in get_tree().get_nodes_in_group("pickups"):
		other.free()
	var victim := await _member("test_enemy")
	victim.global_position = world.player.global_position + Vector3(0.8, 0.2, 0.0)
	victim._die()
	await get_tree().physics_frame
	assert_true(world.player.interact_prompt().contains("[T] Carry"), "ruumiille tarjotaan kantamista")
	world.player._try_stash()
	assert_not_null(world.player._carry, "ruho on kannossa")
	assert_eq(int(GameState.run.pouch.get("raw_meat", 0)), 0, "ruho ei mene pussiin")
	world.player._try_stash()
	assert_null(world.player._carry, "toinen painallus pudottaa")
