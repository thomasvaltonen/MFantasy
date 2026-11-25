extends Node
## Kehittäjätyökalu: ulkoalueen kuva ylhäältä (ortografinen) tai pelaajan kuvakulmasta reitin alusta.
## Käyttö: godot --path . debug/outdoor_top.tscn -- <kuva> [top|start|<x>,<z>,<yaw_rad>]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(194454)
	GameState.world.current_region = "r6"
	GameState.autosave_enabled = false
	var w: Node = load("res://world/world.tscn").instantiate()
	add_child(w)
	var waited := 0
	var reg: Region = null
	while waited < 20000 and reg == null:
		await get_tree().physics_frame
		waited += 1
		for n in w.get_children():
			if n is Region and (n as Region).outdoor != null:
				reg = n
	for _i in 30:
		await get_tree().physics_frame
	print("OUTDOOR ", reg.outdoor.stats)
	var roles := {}
	for n in reg.outdoor.find_children("*", "Node3D", true, false):
		if n.has_meta("prop_role"):
			roles[str(n.get_meta("prop_role"))] = int(roles.get(str(n.get_meta("prop_role")), 0)) + 1
	print("ROLES ", roles)
	for k in ["mine_mouth", "camp", "view"]:
		pass
	var mode: String = a[1] if a.size() > 1 else "top"
	var p := get_tree().get_first_node_in_group("player") as Player
	if mode == "top":
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 150.0
		cam.far = 400.0
		add_child(cam)
		cam.global_position = Vector3(0, 120, 0)
		cam.rotation_degrees = Vector3(-90, 0, 0)
		cam.current = true
		p.visible = false
		var pts: Array = reg.outdoor.cfg.get("route", {}).get("points", [])
		for i in range(pts.size() - 1):
			var pa := Vector2(float(pts[i][0]), float(pts[i][1]))
			var pb := Vector2(float(pts[i + 1][0]), float(pts[i + 1][1]))
			for k in 40:
				var q := pa.lerp(pb, float(k) / 40.0)
				var m := MeshInstance3D.new()
				var sph := SphereMesh.new()
				sph.radius = 0.7
				sph.height = 1.4
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(1, 0.1, 0.1)
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				sph.material = mat
				m.mesh = sph
				add_child(m)
				m.global_position = Vector3(q.x, 60.0, q.y)
	else:
		var parts := mode.split(",")
		var pos := Vector2(-4, 0)
		var yaw := 0.0
		if parts.size() >= 3:
			pos = Vector2(float(parts[0]), float(parts[1]))
			yaw = float(parts[2])
		var g: Variant = reg.outdoor.ground_at(pos.x, pos.y)
		p.global_position = ((g as Vector3) if g != null else Vector3(pos.x, 0.0, pos.y)) + Vector3(0, 0.6, 0)
		p._yaw = yaw
		p._pitch = -0.1
	if a.size() > 2:
		for zz in range(-24, 14, 3):
			var line := ""
			for xx in range(-26, 14, 3):
				var gg: Variant = reg.outdoor.ground_at(float(xx), float(zz))
				line += ("%4.1f " % (gg as Vector3).y) if gg != null else " --- "
			print("GRID z=%d: %s" % [zz, line])
	for st in reg.outdoor.cfg.get("sites", []):
		print("SITE ", st["kind"], " ground ", reg.outdoor.ground_at(float(st["pos"][0]), float(st["pos"][1])))
	for _i in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
