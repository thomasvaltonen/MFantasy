extends GutTest
## Kartta löytyy alun lähettyviltä: aloitusalueella on kätkö, jossa se on, kuivalla maalla lähellä syntymäaltaan rantaa.


func test_map_cache_lies_near_the_start_on_dry_ground() -> void:
	GameState.new_world(4321)
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 30:
		await get_tree().physics_frame
	var holder: Stash = null
	for n in get_tree().get_nodes_in_group("stashes"):
		var st := n as Stash
		if st != null and st.holds_map():
			holder = st
	assert_not_null(holder, "karttakätkö on aloitusalueella")
	if holder == null:
		return
	var reg: Region = room.region
	var food: Array = DataDB.region_def("r1")["start_mushrooms"][0]
	assert_lt(Vector2(holder.global_position.x - float(food[0]), holder.global_position.z - float(food[1])).length(), 28.0, "lähellä alkua")
	assert_gt(holder.global_position.y, Region.water_level_at(get_tree(), holder.global_position) - 0.05, "kuivalla maalla")
	var index := -1
	var list: Array = holder.contents()
	for i in list.size():
		if str(list[i]["kind"]) == "key":
			index = i
	assert_true(holder.take(index), "kartan voi ottaa")
	assert_true(GameState.world.flags.has("map"))
	assert_false(holder.holds_map())
