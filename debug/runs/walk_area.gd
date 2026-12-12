extends Node
## Developer tool: walk through one area in the real game, from its spawn point. Nothing is saved.
## Run (windowed, so the player cannot die): godot --path . debug/runs/walk_area.tscn -- r4 --no-enemies
## `--normal-sight` keeps dark sight at its first level, so the area looks as lit as it does for a new character.
## `--at=x,z` starts there instead, facing +z. `--check` quits after the area is built and prints where the player stands (headless sanity run).


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	GameState.autosave_enabled = false
	GameState.saving_enabled = false
	GameState.new_world(7)
	GameState.world.current_region = args[0] if args.size() > 0 else "r4"
	GameState.dry_start = true
	GameState.intro_pending = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var p: Player = null
	while p == null or w.get("region") == null or not Events.enemy_died.is_connected(w.region._on_enemy_died):   # the area is built
		await get_tree().physics_frame
		p = get_tree().get_first_node_in_group("player") as Player
	var def := DataDB.region_def(GameState.world.current_region)
	var at: Array = def["spawn"]
	p.global_position = Vector3(float(at[0]), float(at[2]) + 0.5 if at.size() > 2 else 0.8, float(at[1]))
	p.velocity = Vector3.ZERO
	p._yaw = -PI * 0.5   # facing into the area (+x)
	for a in args:
		if a.begins_with("--at="):
			var xz := a.trim_prefix("--at=").split(",")
			p.global_position = Vector3(float(xz[0]), 0.8, float(xz[1]))
			p._yaw = PI
	if args.has("--normal-sight") and p.run.skills.owned.has("dark_sight"):
		p.run.skills.owned["dark_sight"]["level"] = 1
		p.run.changed.emit()
	if not args.has("--check"):
		return
	for _i in 120:
		await get_tree().physics_frame
	print("WALK %s player %s" % [GameState.world.current_region, str(p.global_position)])
	get_tree().quit()
