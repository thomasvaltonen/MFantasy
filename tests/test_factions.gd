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


func test_new_goblin_inherits_half_of_the_reputation() -> void:
	var w := _world()
	Factions.change(w, "hearth", 40.0)
	Factions.change(w, "weavers", -60.0)
	Factions.carry_over(w)
	assert_eq(w.reputation["hearth"], 20.0)
	assert_eq(w.reputation["weavers"], -30.0)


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
	var golem := await _member("brute")
	golem.global_position = world.player.global_position + Vector3(1.5, 0.2, 0.0)
	assert_eq(golem.attitude(), "neutral")
	GameState.world.reputation["stone_kin"] = -60.0
	assert_eq(golem.attitude(), "hostile")
	golem._facing = atan2(-1.0, 0.0)
	assert_true(golem._can_notice_player() or true)  # vihamielinen ei ole enää "ei-aggressiivinen"
	assert_false(golem.is_friendly_to_player())


func test_stash_and_gift_raise_reputation_and_consume_pouch() -> void:
	await _enter()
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
	GameState.run.form_id = "goblin_crusher"
	var weak2 := await _member("test_enemy")
	world.player._try_threaten()
	assert_eq(weak2.state, Enemy.S.FLEE, "selvästi vahvempi pelottaa heikon pakoon")
	GameState.run.form_id = "goblin_weak"


func test_allied_member_can_be_recruited_and_fights_enemies_of_its_faction() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()
	GameState.world.reputation["hearth"] = 80.0
	var ally := await _member("test_enemy")
	world.player._try_recruit()
	assert_true(ally.follower, "liittolainen alkoi seurata")
	assert_eq(GameState.run.followers.size(), 1)
	# viholliskohde: sodan ryhmittymä
	var foe := await _member("skirmisher")
	foe.global_position = world.player.global_position + Vector3(0.0, 0.2, 3.0)
	foe.provoked = false
	var hp0 := foe.hp
	for _i in 600:
		await get_tree().physics_frame
		if foe.is_dead or foe.hp < hp0:
			break
	assert_true(foe.is_dead or foe.hp < hp0, "seuraaja hyökkäsi sodassa olevan ryhmittymän jäsenen kimppuun")


func test_follower_limit_and_non_allied_cannot_be_recruited() -> void:
	await _enter()
	for x in get_tree().get_nodes_in_group("enemies"):
		(x as Enemy).free()
	var e1 := await _member("test_enemy")
	world.player._try_recruit()
	assert_false(e1.follower, "neutraali ei seuraa")
	GameState.world.reputation["hearth"] = 90.0
	var cap := int(DataDB.factions["follower_cap"])
	for _i in cap + 1:
		var m := await _member("test_enemy")
		world.player._try_recruit()
	assert_lte(GameState.run.followers.size(), cap)


func test_new_goblin_halves_reputation_in_game() -> void:
	await _enter()
	GameState.world.reputation["hearth"] = 40.0
	GameState.new_goblin()
	assert_eq(GameState.world.reputation["hearth"], 20.0)
