extends GutTest
## Opening guide (ui/start_guide.gd): lines follow where the player has gone: nothing at the landing place, inspect and eat by the food, a warning by the guard.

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
	assert_string_contains(guide._plate.text, "inspect", "food: look at it first")
	GameState.run.discovered["first_inspect"] = true
	await get_tree().create_timer(4.0).timeout   # rivien välissä on tauko
	assert_string_contains(guide._plate.text, "eat", "food: then eat it")
	await _stand(Vector3(-38.4, 8.4, 25.3))
	assert_string_contains(guide._plate.text, "Danger", "the guard in sight: a warning")
	assert_string_contains(guide._plate.text, "zoom")
	guide._on_appraised(str(DataDB.hints["opening"]["danger_species"]))
	await get_tree().process_frame
	await get_tree().process_frame
	assert_string_contains(guide._plate.text, "Slip away", "inspected: leave it")
