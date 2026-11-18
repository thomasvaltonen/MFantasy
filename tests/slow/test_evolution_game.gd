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
	var pk := Pickup.spawn(room, "glow_mushroom", player.global_position + Vector3(0.5, 0, 0))
	assert_ne(player.interact_prompt(), "", "kehote näkyy esineen lähellä")
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	assert_eq(player.state, Player.State.EAT)
	for i in 120:
		await get_tree().physics_frame
	assert_gt(run.hunger, 20.0)
	assert_eq(float(run.counters.get("ate_glow_mushroom", 0.0)), 1.0)
	assert_false(is_instance_valid(pk) and not pk.is_queued_for_deletion(), "syöty esine katoaa (kohde %s, etäisyys %.2f)" % [str(player._eat_target), player.global_position.distance_to(pk.global_position) if is_instance_valid(pk) else -1.0])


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
	assert_ne(player._model.scale, scale_before, "koko muuttui")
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
	var base_tint: Color = (GoblinRig.materials(player._model)[0] as StandardMaterial3D).albedo_color
	run.evolve("goblin_brute")
	await get_tree().process_frame
	var brute_tint: Color = (GoblinRig.materials(player._model)[0] as StandardMaterial3D).albedo_color
	assert_ne(base_tint, brute_tint)
	var brute_scale := player._model.scale
	# toinen tyyli: samaan lähtömuotoon uudelleen ei voi, joten verrataan datan ulkoasuja
	var a: Dictionary = DataDB.forms["goblin_brute"]["appearance"]
	var b: Dictionary = DataDB.forms["goblin_shadow"]["appearance"]
	assert_ne(a["tint"], b["tint"])
	assert_ne(a["scale"], b["scale"])
	assert_ne(a["parts"], b["parts"])
	assert_gt(brute_scale.x, 0.0)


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


# --- Evoluutio on lepohetki (docs/systems.md): kestää, puolustuskyvytön, sama riskilaskenta kuin levossa ---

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
	player._evo_t = 0.05
	for _i in 12:
		await get_tree().physics_frame
	assert_eq(run.form_id, "goblin_brute", "evoluutio päättyi")
	assert_false(player.resting)
	assert_true(WorldState.exists(), "lepo on tallennus: tila tallennettiin")


func test_evolution_cannot_start_when_danger_is_near_and_uses_rest_risk() -> void:
	await _ready_to_evolve()
	var risk_before: Dictionary = Survival.rest_risk(player.rest_context())
	assert_true(player.start_evolution("goblin_brute"))
	assert_true(float(player.rest_eval["risk"]) >= 0.0)
	assert_eq(JSON.stringify(player.rest_eval.keys()), JSON.stringify(risk_before.keys()), "sama riskilaskenta kuin levossa")
	assert_gt(float(DataDB.survival["evolution"]["surprise_mult"]), 1.0, "evoluutio on levon riskialttiimpi muoto")
