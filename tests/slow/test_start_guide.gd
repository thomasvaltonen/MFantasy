extends GutTest
## Opening guide (ui/start_guide.gd): lines follow where the player has gone: nothing at the landing place, by the food only "eat a few more" after the first meal, a warning by the guard.

var world: World
var player: Player
var guide: StartGuide
var _form := ""


func before_each() -> void:
	Intro.prologue_enabled = false
	_form = RunState.start_form
	RunState.start_form = "goblin_baby"   # the guide is only for a game started as a baby
	GameState.new_world(1234)
	GameState.intro_pending = false
	world = load("res://world/world.tscn").instantiate()
	add_child_autofree(world)
	var frames := 0
	while get_tree().get_first_node_in_group("player") == null and frames < 4000:
		frames += 1
		await get_tree().physics_frame
	for _i in 40:
		await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")
	guide = StartGuide.new()
	guide.player = player
	guide.hud = world.hud
	world.add_child(guide)
	guide.step = StartGuide.Step.EXPLORE


func after_each() -> void:
	RunState.start_form = _form


func _stand(pos: Vector3) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	for _i in 40:
		await get_tree().physics_frame
	await get_tree().process_frame


func test_lines_follow_where_the_player_goes() -> void:
	await _stand(Vector3(-36.6, 3.0, 2.6))
	assert_eq(guide._plate.text, "", "nothing where the player comes ashore")
	var spot: Array = DataDB.region_def("r1")["start_mushrooms"][0]
	await _stand(Vector3(float(spot[0]) + 1.4, 5.0, float(spot[1]) + 0.6))
	assert_eq(guide._plate.text, "", "food: no prompt before the first meal, the player finds out (3.12.)")
	guide._on_ate()
	await get_tree().create_timer(4.0).timeout
	assert_string_contains(guide._plate.text, "Eat a few more", "after the first meal: eat a few more")
	await _stand(Vector3(-31.0, 7.0, 21.0))   # the glow spider guardian stands low at the shaft base (7.12.2026): in sight from close by
	assert_string_contains(guide._plate.text, "Danger", "the guard in sight: a warning")
	assert_string_contains(guide._plate.text, "zoom")
	guide._on_appraised(str(DataDB.hints["opening"]["danger_species"]))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_string_contains(guide._plate.text, "Slip away", "inspected: leave it")


func test_the_guide_moves_on_without_eating() -> void:
	await _stand(Vector3(-36.6, 3.0, 2.6))
	guide._t = float(DataDB.hints["opening"]["explore_s"])
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(guide.step, StartGuide.Step.SNEAK, "no meal needed")
