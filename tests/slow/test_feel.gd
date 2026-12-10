extends GutTest
## Actions answer back: refusals, pickups, landing and big moments each have their feedback.
var w: Node
var player: Player
var denied: Array = []


func before_all() -> void:
	GameState.new_world(321)
	GameState.autosave_enabled = false
	GameState.dry_start = true
	GameState.intro_pending = false
	w = load("res://world/world.tscn").instantiate()
	add_child(w)
	var g := 0
	while (w.get("region") == null or not Events.enemy_died.is_connected(w.region._on_enemy_died)) and g < 20000:
		g += 1
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	player.immortal = true
	Fx.denied.connect(_note)
	await _frames(60)


func after_all() -> void:
	Fx.denied.disconnect(_note)
	w.free()


func _note(what: String) -> void:
	denied.append(what)


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func test_every_feedback_sound_exists() -> void:
	for id in ["talk", "pickup_item", "jump", "land", "denied", "skill_ready", "evolve_reveal", "area_arrive"]:
		assert_true(Sfx._samples.has(id), id)


func test_an_attack_without_stamina_is_refused_out_loud() -> void:
	denied.clear()
	player.vitals.stamina = 0.0
	player._start_attack("light")
	assert_eq(denied, ["stamina"])
	assert_eq(player.state, Player.State.MOVE)
	player.vitals.stamina = player.vitals.max_stamina


func test_a_taken_item_flies_to_the_player() -> void:
	var item := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	item.add_child(mesh)
	player.get_parent().add_child(item)
	item.global_position = player.global_position + Vector3(2, 0, 0)
	var before := player.get_parent().get_child_count()
	Feel.fly_to(item, player, 0.6)
	assert_eq(player.get_parent().get_child_count(), before + 1)
	await _frames(30)
	assert_eq(player.get_parent().get_child_count(), before)
	item.free()


func test_the_hud_answers_a_refusal_and_shows_a_title() -> void:
	var hud: Hud = w.find_children("*", "Hud", true, false)[0]
	var answers: HudFeel = hud.find_children("*", "HudFeel", true, false)[0]
	Fx.denied.emit("stamina")
	assert_not_null((hud._st_fill.get_parent() as Control).get_node_or_null("wash"), "the empty bar washes red")
	Fx.title.emit("Somewhere", "")
	assert_true(is_instance_valid(answers._card))
