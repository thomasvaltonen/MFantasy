extends Node
## Open world screenshots. Windowed:  godot --path . debug/openworld/shots.tscn -- name=x,z,lookx,lookz ... | air=name,x,y,z,tx,ty,tz
## Output: debug/openworld/<name>.png
## Presets: "areas" = one player-view and one raised view per area (AREA_VIEWS), prefix=<p> names the files,
## only=<area> limits the preset to one area, "hud" keeps the HUD (hidden by default).

## area -> [stand x, z, look x, z, raised eye x, height, z, target x, height, z]
const AREA_VIEWS := {
	"abyss": [46, -222, 36, -262, 78, 52, -218, 34, 32, -262],
	"peaks": [-18, -234, -60, -225, 20, 70, -196, -36, 42, -236],
	"forest": [150, 186, 185, 240, 120, 30, 150, 190, 0, 215],
	"stronghold": [183, 238, 208, 272, 170, 30, 225, 208, 0, 274],
	"lake": [-20, 392, -80, 412, 6, 24, 372, -80, -2, 414],
	"stones": [84, 462, 66, 478, 100, 16, 450, 68, 1, 476],
	"crags": [96, 596, 112, 636, 60, 42, 580, 120, 4, 636],
	"lost_cave": [70, 704, 50, 728, 92, 22, 696, 52, 5, 724],
	"mine": [300, 662, 336, 662, 296, 22, 636, 340, 1, 664],
	"hollows": [500, 486, 524, 512, 482, 24, 468, 524, -2, 512],
	"capital": [815, -40, 900, -40, 790, 70, 80, 905, 2, -50],
	"harbor": [962, 82, 996, 56, 950, 30, 130, 1000, -2, 62],
	"fen": [540, -366, 505, -412, 566, 22, -352, 505, -2, -415],
	"village": [506, 14, 540, 14, 470, 30, 60, 535, 0, 12],
	"fields": [636, -108, 672, -138, 614, 24, -96, 672, 0, -140],
	"junction": [138, 138, 170, 215, 110, 40, 100, 190, 0, 240],
	"shrine": [-28, 392, -48, 390, -22, 18, 412, -47, 0, 390],
	"keep": [112, 596, 108, 634, 148, 26, 604, 108, 2, 632],
	"webs": [252, 170, 252, 154, 262, 34, 176, 251, 0, 158],
	"hamlet": [530, -392, 503, -412, 532, 16, -386, 503, -2, -412],
	"waystation": [-24, -224, -46, -238, -14, 58, -210, -42, 40, -236],
}
## Pictures go to debug/output/openworld/ (not imported).
func _out(file: String) -> String:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/output/openworld"))
	return "res://debug/output/openworld/" + file


func _ready() -> void:
	Intro.prologue_enabled = false
	GameState.saving_enabled = false
	GameState.autosave_enabled = false
	GameState.new_world(194454)
	GameState.intro_pending = false
	GameState.dry_start = true
	GameState.world.current_region = "r6"
	GameState.world.play_seconds = 4.0 * float(DataDB.ecology["clock"]["seconds_per_hour"])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("hour="):   # time of day (the clock starts at 8)
			GameState.world.play_seconds = fposmod(float(arg.trim_prefix("hour=")) - 8.0, 24.0) * float(DataDB.ecology["clock"]["seconds_per_hour"])
	var w: World = load("res://world/world.tscn").instantiate()
	add_child(w)
	while w.region == null or w.player == null or w.region.surface == null or w.region.get_node_or_null("VillageWatch") == null:
		await get_tree().process_frame
	var s: OpenSurface = w.region.surface
	while not s.far_ready():
		await get_tree().process_frame
	for _i in 300:
		await get_tree().process_frame   # the loading screen fades out
	var p := w.player
	p.set_physics_process(false)
	var cam := Camera3D.new()
	cam.far = 3000.0
	cam.fov = 70.0
	add_child(cam)
	var args: Array = []
	var prefix := ""
	var only := ""
	var hud := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("prefix="):
			prefix = arg.trim_prefix("prefix=")
		elif arg.begins_with("only="):
			only = arg.trim_prefix("only=")
		elif arg == "hud":
			hud = true
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("prefix=") or arg.begins_with("only=") or arg == "hud" or arg.begins_with("--"):
			continue
		if arg == "areas":
			for id in AREA_VIEWS:
				if only != "" and not (id in only.split("+")):
					continue
				var v: Array = AREA_VIEWS[id]
				args.append("%s%s=%s,%s,%s,%s" % [prefix, id, v[0], v[1], v[2], v[3]])
				args.append("air_%s%s=%s,%s,%s,%s,%s,%s" % [prefix, id, v[4], v[5], v[6], v[7], v[8], v[9]])
		else:
			args.append(arg)
	w.hud.visible = hud
	for arg: String in args:
		if arg.begins_with("map"):   # the world map; map_all reveals everything, map walks a few routes first
			GameState.world.flags["map"] = true
			Quests.set_story(GameState.world, MapScreen.OUTER_MAP, 1.0)
			for road in s.layout.roads:
				if arg == "map_all" or str(road["id"]) in ["camp_path", "ford_path", "capital_road"]:
					var pts: PackedVector3Array = road["points"]
					for i in pts.size() - 1:
						for k in 20:
							Exploration.reveal("r6", pts[i].lerp(pts[i + 1], k / 20.0))
			var seen := {}
			for a in DataDB.openworld["areas"]:
				if arg == "map_all" or Exploration.is_explored(Exploration.OPEN, Vector2(a["c"][0], a["c"][1])):
					seen[a["id"]] = true
			GameState.world.flags["open_areas"] = seen
			w.hud._toggle_map()
			for _i in 30:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(_out("%s.png" % arg))
			w.hud._toggle_map()
			continue
		if arg.begins_with("hour="):
			continue
		var kv := arg.split("=")
		var v := kv[1].split(",")
		var air := kv[0].begins_with("air_")
		var look := Vector3.ZERO
		if air:
			var eye := Vector3(float(v[0]), s.layout.base + float(v[1]), float(v[2]))
			look = Vector3(float(v[3]), s.layout.base + float(v[4]), float(v[5]))
			p.global_position = w.region.floor_at(look.x, look.z) + Vector3(0, 0.4, 0)
			cam.position = eye
		else:
			var at := Vector2(float(v[0]), float(v[1]))
			var to := Vector2(float(v[2]), float(v[3]))
			var g := w.region.floor_at(at.x, at.y)
			p.global_position = g + Vector3(0, 0.1, 0)
			var dir := (to - at).normalized()
			cam.position = g + Vector3(-dir.x * 4.5, 3.2, -dir.y * 4.5)
			look = g + Vector3(dir.x * 12.0, 1.2, dir.y * 12.0)
			p.facing = atan2(dir.x, dir.y)
		cam.look_at(look)
		cam.current = true
		var t := 0
		var quiet := 0
		var last := -1
		while t < 900 and quiet < 40:
			await get_tree().process_frame
			t += 1
			quiet = quiet + 1 if int(s.stats["loaded"]) == last else 0
			last = int(s.stats["loaded"])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_out("%s.png" % kv[0]))
		print("SHOT ", kv[0], " ", s.stats, " fps ", Engine.get_frames_per_second())
	get_tree().quit()
