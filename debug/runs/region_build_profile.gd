extends Node
## Measure area builds with identical cached geometry and fresh world state.
## godot --headless --path . debug/runs/region_build_profile.tscn -- [area id] [seed]

class ProfiledRegion extends Region:
	var navigation_ms := 0
	var population_ms := 0

	func _populate_world(world: WorldState) -> void:
		var started := Time.get_ticks_msec()
		super._populate_world(world)
		population_ms = Time.get_ticks_msec() - started

	func _bake_navigation() -> void:
		var started := Time.get_ticks_msec()
		await super._bake_navigation()
		navigation_ms = Time.get_ticks_msec() - started


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var id := args[0] if not args.is_empty() else str(DataDB.regions["start_region"])
	var seed_value := int(args[1]) if args.size() > 1 else 321
	if not DataDB.has_region(id):
		printerr("Unknown area ID")
		get_tree().quit(2)
		return

	var previous_world := GameState.world
	GameState.world = WorldState.create(seed_value, id)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	add_child(viewport)
	var region := ProfiledRegion.new()
	viewport.add_child(region)
	var started := Time.get_ticks_msec()
	var core_ms := [0]
	region.core_ready.connect(func() -> void: core_ms[0] = Time.get_ticks_msec() - started)
	await region.build(id)
	var total := Time.get_ticks_msec() - started
	print("REGION_PROFILE ", JSON.stringify({
		"total_ms": total,
		"terrain_ms": region.cave.build_ms,
		"terrain_cached": region.cave.from_cache,
		"pre_scene_ms": core_ms[0] - region.cave.build_ms - region.population_ms,
		"population_ms": region.population_ms,
		"scene_ms": total - core_ms[0] - region.navigation_ms,
		"navigation_ms": region.navigation_ms,
	}))
	viewport.queue_free()
	await get_tree().process_frame
	GameState.world = previous_world
	get_tree().quit()
