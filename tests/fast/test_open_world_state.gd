extends GutTest
## State of the streamed outdoor discoveries and encounters (world/outdoor_discovery.gd, world/outdoor_chunk_encounter.gd):
## it belongs to the world, so it survives the node being unloaded and a save.

const SITE := {"role": "gravestone", "height": 2.4, "label": "Mark", "description": "A mark."}
const ENCOUNTER := {"species": "skirmisher", "defend_radius": 9.0}


func _reloaded(world: WorldState) -> WorldState:
	return WorldState.from_dict(JSON.parse_string(JSON.stringify(world.serialize())) as Dictionary)


func _site(world: WorldState) -> OutdoorDiscovery:
	var node := OutdoorDiscovery.new()
	node.configure("test_site", SITE, world)
	add_child_autofree(node)
	return node


func _encounter(world: WorldState) -> OutdoorChunkEncounter:
	var node := OutdoorChunkEncounter.new()
	node.configure("test_watch", ENCOUNTER, world)
	add_child(node)
	if is_instance_valid(node.member):
		node.member.set_physics_process(false)
	return node


func test_discovery_is_recorded_once_and_survives_a_save() -> void:
	var world := WorldState.create(7, "")
	var first := _site(world)
	var recorded := [0]
	first.recorded.connect(func() -> void: recorded[0] += 1)
	assert_ne(first.prompt(), "")
	first.interact(null)
	first.interact(null)
	assert_eq(recorded[0], 1)

	var again := _site(_reloaded(world))
	assert_true(again.is_discovered())
	assert_eq(again.prompt(), "")


func test_encounter_restores_health_and_defeat_after_unloading() -> void:
	GameState.new_run(1)
	var world := WorldState.create(7, "")
	var first := _encounter(world)
	var wounded := first.member.max_hp * 0.5
	first.member.hp = wounded
	first.free()

	var restored := _encounter(world)
	assert_eq(restored.member.hp, wounded)
	restored.member.take_hit(1000.0, Vector3.RIGHT, 0.0, false)
	assert_true(restored.member.is_dead)
	restored.free()

	var gone := _encounter(_reloaded(world))
	assert_null(gone.member)
	gone.free()
