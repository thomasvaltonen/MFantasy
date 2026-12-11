extends GutTest
## The spider nest's mechanics: the widow's brood special and the elder's rally only fit the moment, a trip web stirs the den (11.12.2026).


func _boss(species: String) -> Enemy:
	GameState.new_run(1)
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = "r2"
	e.has_anchor = true
	e.presence_reason = "guarding"
	add_child_autofree(e)
	e.set_physics_process(false)
	return e


func _special(e: Enemy, id: String) -> Dictionary:
	for a: Dictionary in e.special.list:
		if str(a["id"]) == id:
			return a
	return {}


func test_widow_hatches_her_brood_only_once_hurt() -> void:
	var w := _boss("widow_giant")
	var brood := _special(w, "brood")
	assert_false(brood.is_empty(), "the widow has a brood special")
	w.hp = w.max_hp
	assert_false(w.special._fits(brood), "not at full health")
	w.hp = w.max_hp * 0.5
	assert_true(w.special._fits(brood), "once hurt")
	for i in int(brood["max_alive"]):
		w.special._minions.append(w)   # stand-ins that count as alive
	assert_false(w.special._fits(brood), "never beyond max_alive")


func test_elder_rally_needs_brood_that_has_not_joined_the_fight() -> void:
	var e := _boss("elder_spider")
	var rally := _special(e, "rally")
	assert_false(rally.is_empty(), "the elder has a rally")
	assert_false(e.special._fits(rally), "nothing to call when no brood is idle nearby")


func test_a_snapped_web_raises_the_dens_alertness() -> void:
	var m := TribeMind.new(DataDB.tribes["mind"], "rounds", 0.0)
	m.stir(Vector3(1, 0, 2), float(DataDB.tribes["brood"]["trip_stir"]), 0.1)
	assert_eq(m.phase, TribeMind.Phase.SUSPECT, "one web: suspicious")
	assert_eq(m.spot, Vector3(1, 0, 2), "the spot is where it snapped")
	m.stir(Vector3(1, 0, 2), float(DataDB.tribes["brood"]["trip_stir"]), 0.1)
	assert_eq(m.phase, TribeMind.Phase.ALARM, "two in a row: alarm")
