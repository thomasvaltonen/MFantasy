extends GutTest
## Magma Kin (11.12.2026): the lava lizards are allied with the stone folk and answer each other's fights; a roamer's kill is heard by its partners.


func _enemy(species: String) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = "r2"
	add_child_autofree(e)
	e.set_physics_process(false)
	return e


func test_lizards_and_golems_are_allies() -> void:
	assert_eq(Factions.of("marsh_rat"), "magma")
	assert_eq(Factions.of("magma_elder"), "magma")
	assert_gte(Factions.relation("magma", "stone_kin"), float(Factions.cfg()["thresholds"]["allied"]))
	assert_false(Factions.at_war("magma", "weavers"), "no new wars with the spiders")


func test_allies_hear_each_other_and_strangers_do_not() -> void:
	var gecko := _enemy("marsh_rat")
	assert_true(gecko._is_ally_of(_enemy("young_golem")))
	assert_true(gecko._is_ally_of(_enemy("magma_elder")))
	assert_false(gecko._is_ally_of(_enemy("slag_spider")))
