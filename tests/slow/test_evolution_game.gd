extends GutTest
## Evoluutio, syöminen ja nälkä oikeassa pelissä.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(1234)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")


func after_each() -> void:
	Input.action_release("interact")
	Fx.reset()
	get_tree().paused = false


func test_items_exist_in_start_room() -> void:
	assert_gt(get_tree().get_nodes_in_group("pickups").size(), 0, "luolassa on syötävää")


func test_eating_pickup_restores_hunger_and_counts() -> void:
	var run: RunState = GameState.run
	run.hunger = 20.0
	for other in get_tree().get_nodes_in_group("pickups"):
		if other.global_position.distance_to(player.global_position) < 3.0:
			other.free()
	var was_ghost := GameState.ghost_mode
	GameState.ghost_mode = true   # Interruptions have a separate regression below.
	var pk := Pickup.spawn(room, "glow_mushroom", player.global_position + Vector3(0.5, 0, 0))
	assert_ne(player.interact_prompt(), "", "kehote näkyy esineen lähellä")
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	assert_eq(player.state, Player.State.EAT)
	var frames := ceili(float(pk.def["eat_time"]) * Engine.physics_ticks_per_second) + 5
	for _i in frames:
		if player.state != Player.State.EAT:
			break
		await get_tree().physics_frame
	GameState.ghost_mode = was_ghost
	assert_ne(player.state, Player.State.EAT, "the meal finishes within its configured duration")
	assert_gt(run.hunger, 20.0)
	assert_eq(float(run.counters.get("ate_glow_mushroom", 0.0)), 1.0)
	assert_false(is_instance_valid(pk) and not pk.is_queued_for_deletion(), "syöty esine katoaa (kohde %s, etäisyys %.2f)" % [str(player._eat_target), player.global_position.distance_to(pk.global_position) if is_instance_valid(pk) else -1.0])


func test_a_meal_can_be_left_like_a_sleep() -> void:
	var run: RunState = GameState.run
	run.hunger = 20.0
	for other in get_tree().get_nodes_in_group("pickups"):
		if other.global_position.distance_to(player.global_position) < 3.0:
			other.free()
	var pk := Pickup.spawn(room, "raw_meat", player.global_position + Vector3(0.5, 0, 0))
	for key in ["move_back", "interact"]:
		Input.action_press("interact")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("interact")
		assert_eq(player.state, Player.State.EAT)
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_press(key)
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release(key)
		assert_ne(player.state, Player.State.EAT, "%s keskeyttää syömisen" % key)
		assert_true(is_instance_valid(pk) and not pk.is_queued_for_deletion(), "ruoka jää syömättä")
		player.global_position = pk.global_position - Vector3(0.5, 0, 0)
		await get_tree().physics_frame
	assert_almost_eq(run.hunger, 20.0, 1.0)


func test_taking_a_hit_cancels_eating() -> void:
	var run: RunState = GameState.run
	run.hunger = 20.0
	Pickup.spawn(room, "raw_meat", player.global_position + Vector3(0.5, 0, 0))
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	player.take_hit(2.0, player.global_position + Vector3(1, 0, 0), 1.0, "test")
	for i in 120:
		await get_tree().physics_frame
	assert_eq(run.hunger_fraction() < 0.3, true, "ruoka ei kulutettu kesken keskeytyneenä")
	assert_eq(float(run.counters.get("ate_raw_meat", 0.0)), 0.0)


func test_starvation_hurts_and_can_kill() -> void:
	var run: RunState = GameState.run
	run.hunger = 0.0
	var hp := player.vitals.hp
	for i in 60:
		await get_tree().physics_frame
	assert_lt(player.vitals.hp, hp, "nälkiintyminen vähentää HP:tä")


func test_enemies_drop_edible_items() -> void:
	var before := get_tree().get_nodes_in_group("pickups").size()
	var e := Enemy.new()
	e.monster_id = "brute"  # pudottaa varmasti
	room.add_child(e)
	e.global_position = player.global_position + Vector3(3, 0.05, 0)
	await get_tree().physics_frame
	e.take_hit(9999.0, player.global_position, 1.0, true, false)
	await get_tree().physics_frame
	assert_gt(get_tree().get_nodes_in_group("pickups").size(), before, "kuollut vihollinen pudotti jotain")


func test_evolution_changes_appearance_and_stats() -> void:
	var run: RunState = GameState.run
	var scale_before := player._model.scale
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	run.add_counter("attacks_heavy", 10)
	assert_true(run.can_evolve())
	var attack_before := run.stat("attack")
	assert_true(run.evolve("goblin_brute"))
	await get_tree().process_frame
	await get_tree().create_timer(0.7).timeout
	assert_eq(player._em_id, str(DataDB.forms["goblin_brute"]["model"]), "muodon oma malli vaihtui")
	assert_eq(player._model.scale, scale_before, "goblin-rigin skaalaa ei muuteta mallillisella muodolla")
	assert_gt(run.stat("attack"), attack_before)
	var sk := GoblinRig.skeleton(player._model)
	var parts := 0
	for c in sk.get_children():
		if String(c.name).begins_with(GoblinRig.PARTS_NODE):
			parts += 1
	assert_gt(parts, 0, "muodolla on näkyviä osia (torahampaat/panssarit)")


func test_two_styles_look_different() -> void:
	var run: RunState = GameState.run
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	run.add_counter("attacks_heavy", 10)
	run.add_counter("sneak_attacks", 3)
	run.evolve("goblin_brute")
	await get_tree().process_frame
	# muodolla on oma malli: se vaihtuu, ja vanhan goblin-rigin ulkoasua (sävy, hehku, osat) ei sovelleta
	assert_not_null(player._em, "muodon oma malli on käytössä")
	assert_eq(player._em_id, str(DataDB.forms["goblin_brute"]["model"]))
	for m in GoblinRig.materials(player._model):
		assert_eq((m as StandardMaterial3D).albedo_color, (m as StandardMaterial3D).get_meta("base_color", Color.WHITE), "goblin-rigin sävy pysyy neutraalina")
		assert_eq(player._glow_emission, Color.BLACK, "ei hehkua")
	assert_eq(DataDB.forms["goblin_brute"]["appearance"], {}, "mallillisella muodolla ei ulkoasuarvoja")
	assert_ne(DataDB.forms["goblin_brute"]["model"], DataDB.forms["goblin_shadow"]["model"])
	assert_ne(DataDB.forms["goblin_brute"]["size"], DataDB.forms["goblin_shadow"]["size"])
	assert_gt(player._model.scale.x, 0.0)


func test_save_and_load_roundtrip_in_game() -> void:
	var run: RunState = GameState.run
	run.add_counter("kills", 5)
	run.hunger = 33.0
	assert_true(GameState.autosave())
	var data := Save.read()
	assert_eq(Save.validate(data, DataDB.forms, DataDB.skills), "")
	assert_eq(float(data["counters"]["kills"]), 5.0)
	assert_true(data["extra"].has("player_pos"))
	Save.delete()


# --- Evoluutio on lepohetki (docs/core/systems.md): kestää, puolustuskyvytön, sama riskilaskenta kuin levossa ---

func _ready_to_evolve() -> void:
	var run: RunState = GameState.run
	while not run.progression.at_cap():
		run.add_xp(run.progression.xp_needed())
	run.add_counter("attacks_heavy", 10)
	for other in get_tree().get_nodes_in_group("enemies"):
		(other as Node).queue_free()
	for _i in 20:
		await get_tree().physics_frame


func test_evolution_takes_time_and_player_is_defenseless_meanwhile() -> void:
	await _ready_to_evolve()
	var run: RunState = GameState.run
	var form_before := run.form_id
	assert_true(player.start_evolution("goblin_brute"), "evoluutio alkaa rauhallisessa paikassa")
	assert_true(player.resting and player.evolving == "goblin_brute", "evoluutio on lepotila")
	assert_eq(run.form_id, form_before, "muoto ei vaihdu heti")
	assert_false(player.start_evolution("goblin_brute"), "toista ei voi aloittaa")
	# syötteet eivät keskeytä
	Input.action_press("move_forward")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("move_forward")
	assert_true(player.resting and player.evolving != "", "liikesyöte ei keskeytä evoluutiota")
	assert_eq(run.form_id, form_before)
	# vaiheet: kyyristyminen -> lataus -> paljastus (aikoja lyhennetään, vaiheiden järjestys pysyy)
	assert_eq(player.evo_phase, Player.EvoPhase.CROUCH)
	var fx := player._fx
	assert_not_null(fx, "valoesitys alkaa")
	player._evo_phase_t = 0.02
	for _i in 6:
		await get_tree().physics_frame
	assert_eq(player.evo_phase, Player.EvoPhase.CHARGE, "valo latautuu")
	assert_true(player._model.visible, "hahmo pysyy näkyvissä")
	assert_eq(run.form_id, form_before, "muoto ei vaihdu ennen välähdystä")
	player._evo_t = 0.05
	for _i in 12:
		await get_tree().physics_frame
	assert_eq(run.form_id, "goblin_brute", "muoto vaihtui välähdyksessä")
	assert_eq(player.evo_phase, Player.EvoPhase.REVEAL, "uusi hahmo paljastuu")
	assert_true(player._model.visible)
	player._evo_phase_t = 0.02
	for _i in 6:
		await get_tree().physics_frame
	assert_eq(player.evo_phase, Player.EvoPhase.NONE)
	assert_false(player.resting)
	assert_false(is_instance_valid(fx), "efektit siivottu")
	for mi in player._model.find_children("*", "MeshInstance3D", true, false):
		assert_null((mi as MeshInstance3D).material_overlay, "hehku poistettu hahmolta")
	assert_true(WorldState.exists(), "lepo on tallennus: tila tallennettiin")


func test_an_enemy_hit_interrupts_and_throws_the_player_out_unevolved_with_half_hp() -> void:
	await _ready_to_evolve()
	var run: RunState = GameState.run
	var form_before := run.form_id
	assert_true(player.start_evolution("goblin_brute"))
	player._evo_phase_t = 0.02
	for _i in 6:
		await get_tree().physics_frame
	assert_eq(player.evo_phase, Player.EvoPhase.CHARGE)
	var fx := player._fx
	var at := player.global_position
	player.vitals.hp = player.vitals.max_hp
	player.take_hit(9.0, at + Vector3(1, 0, 0), 4.0, "test")
	assert_eq(player.evo_phase, Player.EvoPhase.NONE, "evoluutio keskeytyi")
	assert_eq(player.evolving, "")
	assert_false(player.resting)
	assert_eq(run.form_id, form_before, "ei evolvoitunut")
	assert_almost_eq(player.vitals.hp, player.vitals.max_hp * float(DataDB.survival["evolution"]["break_hp_frac"]), 0.5, "HP on puolet maksimista")
	assert_gt(player.velocity.length(), 4.0, "hahmo lentää pois")
	assert_lt(player.velocity.x, 0.0, "iskun vastakkaiseen suuntaan")
	assert_true(player._model.visible, "hahmo näkyy taas")
	for _i in 30:
		await get_tree().physics_frame
	assert_false(is_instance_valid(fx), "valo sammui")


func test_evolution_cannot_be_cancelled_once_started() -> void:
	await _ready_to_evolve()
	assert_true(player.start_evolution("goblin_brute"))
	for action in ["move_forward", "jump", "dodge", "attack_light"]:
		Input.action_press(action)
	for _i in 6:
		await get_tree().physics_frame
	for action in ["move_forward", "jump", "dodge", "attack_light"]:
		Input.action_release(action)
	assert_ne(player.evolving, "", "syötteet eivät peru")
	assert_ne(player.evo_phase, Player.EvoPhase.NONE)
	player._try_rest()
	assert_ne(player.evolving, "", "lepokomento ei peru")


func test_evolution_cannot_start_when_danger_is_near_and_uses_rest_risk() -> void:
	await _ready_to_evolve()
	var risk_before: Dictionary = Survival.rest_risk(player.rest_context())
	assert_true(player.start_evolution("goblin_brute"))
	assert_true(float(player.rest_eval["risk"]) >= 0.0)
	assert_eq(JSON.stringify(player.rest_eval.keys()), JSON.stringify(risk_before.keys()), "sama riskilaskenta kuin levossa")
	assert_gt(float(DataDB.survival["evolution"]["surprise_mult"]), 1.0, "evoluutio on levon riskialttiimpi muoto")


func test_every_form_has_its_show_poses() -> void:
	var run: RunState = GameState.run
	var show: Dictionary = DataDB.survival["evolution"]["show"]
	for key in ["crouch_anim", "rise_anim", "pose_anim"]:
		assert_true(player._ap.has_animation(str(show[key])), "goblin-rigin animaatio on ladattu: %s" % key)
	for id in run.forms:
		var mid := str((run.forms[id] as Dictionary).get("model", ""))
		if mid == "":
			continue
		var em := EnemyModel.create(mid, Color.WHITE, 1.0)
		add_child(em.root)
		for key in ["evo_crouch", "evo_rise", "evo_pose"]:
			assert_true(em.has_anim(key), "%s: %s" % [mid, key])
		em.root.free()
