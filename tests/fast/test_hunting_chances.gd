extends GutTest
## Openings the world makes on its own (world/hunting_chances.gd): carrion, bone gatherers, moulting spiders.


func before_each() -> void:
	GameState.new_run(1)


func _creature(species: String, at: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = "r1"
	add_child_autofree(e)
	e.set_physics_process(false)
	e.global_position = at
	return e


func _chances() -> HuntingChances:
	var c := HuntingChances.new()
	add_child_autofree(c)
	c.set_process(false)
	c.setup(DataDB.survival["chances"], "r1", 3)
	return c


func _run(c: HuntingChances, seconds: float, enemies: Array, bodies: Array = [], player := Vector3(500, 0, 500)) -> void:
	for i in int(seconds / 0.5):
		c.tick(0.5, enemies, bodies, player)


func test_a_body_left_lying_draws_one_eater() -> void:
	var c := _chances()
	var near := _creature("marsh_rat", Vector3(10, 0, 0))
	var far := _creature("marsh_rat", Vector3(20, 0, 0))
	_run(c, 15.0, [near, far], [{"id": 1, "pos": Vector3.ZERO}])
	assert_eq(near.state, Enemy.S.SEARCH, "the nearest eater sets out")
	assert_eq(near._search_pos, Vector3.ZERO)
	assert_eq(far.state, Enemy.S.IDLE, "one at a time")


func test_a_heap_of_meat_draws_the_big_one() -> void:
	var c := _chances()
	var big := _creature("magma_elder", Vector3(60, 0, 0))
	var bodies: Array = []
	for i in 3:
		bodies.append({"id": i, "pos": Vector3(i * 2.0, 0, 0)})
	_run(c, 15.0, [big], bodies)
	assert_eq(big.state, Enemy.S.SEARCH)


func test_a_missing_gatherer_brings_out_more() -> void:
	var c := _chances()
	var g: Dictionary = DataDB.survival["chances"]["errand"]
	var dead: Array = []
	for i in 8:
		var e := _creature("rattling_skeleton", Vector3(18 + i, 0, 10))
		e.nest_id = "n1"
		dead.append(e)
	_run(c, float(g["first_s"]) + 1.0, dead, [], Vector3(20, 0, 20))
	assert_eq(c.gather_phase, "out", "one of them is sent alone")
	var gatherer: Enemy = c._gatherer
	gatherer.global_position = c._spot
	_run(c, 1.0, dead, [], Vector3(20, 0, 20))
	assert_eq(c.gather_phase, "work")
	assert_gt(gatherer.busy_t, 0.0, "and is absorbed in the work")
	gatherer.is_dead = true
	_run(c, float(g["missing_s"]) + 2.0, dead)
	assert_eq(c.gather_stage, 1)
	assert_eq(c._party.size(), int(g["party"][0]), "a pair comes looking")
	(c._party[0] as Enemy).is_dead = true
	_run(c, float(g["missing_s"]) + 2.0, dead)
	assert_eq(c.gather_stage, 2, "the barrow empties after blood")
	assert_eq(c._party.size(), int(g["party"][1]))


func test_a_moulting_spider_is_helpless_then_calls_the_others() -> void:
	var c := _chances()
	var m: Dictionary = DataDB.survival["chances"]["moments"]
	var spider := _creature("slag_spider", Vector3.ZERO)
	var kin := _creature("slag_spider", Vector3(0, 0, 80))
	_run(c, float(m["first_s"][0]) - 1.0, [spider, kin], [], Vector3(20, 0, 0))
	assert_eq(c.moment_phase, "", "not in the first minutes")
	while c.moment_phase == "" and c._clock < float(m["first_s"][1]) + 1.0:
		_run(c, 0.5, [spider, kin], [], Vector3(20, 0, 0))
	assert_eq(c.moment_phase, "walk", "it leaves the others")
	spider.global_position = c._nook
	kin.global_position = c._nook + Vector3(15, 0, 0)
	_run(c, 1.0, [spider, kin], [], Vector3(20, 0, 0))
	assert_eq(c.moment_phase, "open")
	assert_gt(spider.exposed_t, 0.0)
	var before := spider.hp
	spider.take_hit(1.0, Vector3(20, 0, 0), 0.0, false)
	assert_almost_eq(before - spider.hp, float(m["damage_mult"]), 0.01, "blows bite deep")
	spider.exposed_t = 0.0   # the player was too slow
	_run(c, 1.0, [spider, kin], [], Vector3(20, 0, 0))
	assert_eq(spider.hp, spider.max_hp, "whole again")
	assert_eq(kin.state, Enemy.S.SEARCH, "and the others come")


func test_every_cave_area_has_something_that_weakens_and_its_errand_den_exists() -> void:
	var all: Dictionary = DataDB.survival["chances"]
	for rid: String in all["regions"]:
		var def := DataDB.region_def(rid)
		if all["errand"]["areas"].has(rid):
			var nest := str(all["errand"]["areas"][rid]["nest"])
			assert_true((def["nests"] as Array).any(func(n: Dictionary) -> bool: return str(n["id"]) == nest), "%s: the errand's den exists" % rid)
		else:
			assert_eq(rid, "r2", "only the Glowing Shafts go without: its tribe already sends scouts out, and its den lies in ambush")
		var species := {}
		for w in def.get("wanderers", []):
			species[str(w["species"])] = true
		var found := false
		for k: Dictionary in all["moments"]["kinds"]:
			for sp: String in k["species"]:
				assert_true(DataDB.monsters.has(sp), sp)
				found = found or species.has(sp)
		assert_true(found, "%s: something there has weak moments" % rid)
