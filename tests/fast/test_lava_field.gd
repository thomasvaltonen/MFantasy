extends GutTest
## The lava hazard (world/lava_field.gd): standing in it counts, jumping over or standing beside it does not.


func test_lava_covers_the_channel_and_nothing_else() -> void:
	var field := LavaField.new()
	add_child_autofree(field)
	field.add_segment(Vector3(0, 2, 0), Vector3(4, 2, 0), 0.8)
	assert_true(field.covers(Vector3(2, 2.0, 0.5)), "feet in the channel")
	assert_false(field.covers(Vector3(2, 2.9, 0.5)), "a jump clears it")
	assert_false(field.covers(Vector3(2, 2.0, 1.4)), "beside it")
	assert_false(field.covers(Vector3(2, -3.0, 0.5)), "a floor far below is another room")
