extends GutTest
## Second round of pursuit smarts: mustering after losses, species habits (data), dodge tuning, nest and tribe squads (data and counting).

var _player: Player


func before_each() -> void:
	GameState.new_run(1)
	_player = Player.new()
	add_child_autofree(_player)
	_player.set_physics_process(false)


func _enemy(species := "rattling_skeleton") -> Enemy:
	var e := Enemy.new()
	e.monster_id = species
	e.region_id = "r1"
	e.has_anchor = true
	e.presence_reason = "patrol"
	add_child_autofree(e)
	e.set_physics_process(false)
	e._player = _player
	return e


func test_second_fallen_ally_makes_the_rest_muster() -> void:
	var e := _enemy()
	var m := e._mind()
	m.ally_fell()
	assert_eq(m.muster_t, 0.0, "one loss is only a shout")
	m.ally_fell()
	assert_gt(m.muster_t, 0.0, "two losses in a short time: wait and close in together")


func test_species_habits_come_from_data() -> void:
	assert_eq(_enemy("helmed_skeleton")._mind().tactic(), "bodyguard")
	assert_eq(_enemy("hooded_skeleton")._mind().tactic(), "summon")
	assert_eq(_enemy("horned_boneguard")._mind().tactic(), "run_down")
	assert_eq(_enemy("glow_spider")._mind().tactic(), "listen")
	assert_eq(_enemy("rattling_skeleton")._mind().tactic(), "")


func test_dodge_is_a_little_more_forgiving() -> void:
	assert_almost_eq(float(DataDB.balance["player"]["dodge_iframes"]), 0.24, 0.001)
	var lunge: Dictionary = DataDB.survival["lunge"]["default"]
	assert_almost_eq(float(lunge["aim_lock"]), 0.6, 0.001)
	assert_almost_eq(float(lunge["hit_reach_bonus"]), 0.65, 0.001)


func test_nest_tiers_send_squads_after_losses() -> void:
	var tiers: Dictionary = DataDB.organization["tiers"]
	var found := 0
	for k in tiers:
		var t: Variant = tiers[k]
		if t is Dictionary and (t as Dictionary).has("squad_after"):
			found += 1
			assert_gte(int(t["squad_size"]), 2, "%s sends a real squad" % k)
	assert_gt(found, 0, "at least one nest tier has squad rules")


func test_spider_and_lizard_tribes_have_squad_rules() -> void:
	var tribes: Dictionary = DataDB.tribes["tribes"]
	var r2: Dictionary = tribes["r2"]
	var any_watcher := false
	for k in r2:
		var t: Variant = r2[k]
		if t is Dictionary and (t as Dictionary).has("watcher"):
			any_watcher = true
	assert_true(any_watcher, "the Glowing Widow queen watches for the player")
	assert_eq(str((tribes["r3"]["g1"] as Dictionary).get("squad_style", "")), "fan", "lizards fan out")


func test_a_hidden_ambusher_cannot_be_aimed_at() -> void:
	var e := _enemy("slag_spider")
	e.hide_for_ambush()
	_player.global_position = Vector3(0, 0, 4)
	var cam := Camera3D.new()
	_player.add_child(cam)
	_player._camera = cam
	cam.global_position = Vector3(0, 1.0, 4)
	cam.look_at(Vector3(0, 1.0, 0))
	e.global_position = Vector3(0, 0, 0)
	assert_null(_player.aimed_enemy(), "an invisible burrow ambusher is not a target")
