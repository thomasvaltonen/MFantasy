extends GutTest
## Löydöt: osassa tiloista on pieni kätkö. Avaaminen näyttää sisällön ikkunassa; mitään ei siirry reppuun ennen poimintaa.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(777)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")


func after_each() -> void:
	get_tree().paused = false


func test_region_has_small_finds() -> void:
	for _i in 600:
		await get_tree().physics_frame
		if get_tree().get_nodes_in_group("stashes").size() >= 3:
			break
	var finds: Array = get_tree().get_nodes_in_group("stashes").filter(func(n: Node) -> bool: return (n as Stash).small_find != "")
	assert_gte(finds.size(), 3, "tutkiminen palkitsee")


func test_small_find_shows_contents_and_gives_only_what_is_taken() -> void:
	var run := GameState.run
	var stash := Stash.new()
	stash.small_find = "t_find"
	stash.region_id = "r1"
	stash.style = "niche"
	room.region.add_child(stash)
	var m0 := int(run.pouch.get("mineral", 0))
	var opened := [null]
	var seen := func(box: Node) -> void: opened[0] = box
	Events.loot_opened.connect(seen)
	stash.interact(player)
	Events.loot_opened.disconnect(seen)
	assert_eq(opened[0], stash, "sisältö näytetään ikkunassa")
	assert_gte(stash.contents().size(), 1)
	assert_eq(int(run.pouch.get("mineral", 0)), m0, "mitään ei siirry ennen poimintaa")
	assert_eq(float(run.counters.get("discoveries", 0.0)), 1.0)
	assert_true(stash.prompt().begins_with("[E] Search again"), "jätetyn voi hakea myöhemmin")
	stash.take_all()
	assert_gte(int(run.pouch.get("mineral", 0)), m0 + 2)
	assert_eq(stash.prompt(), "")
