extends Node
## Kehittäjätyökalu: ulkoalueen kuva ylhäältä (ortografinen) tai pelaajan kuvakulmasta reitin alusta.
## Käyttö: godot --path . debug/shots/outdoor_top.tscn -- <kuva> [top|start|<x>,<z>,<yaw_rad>]
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	GameState.new_world(194454)
	GameState.world.current_region = "r6"
	if OS.get_environment("SHOT_HOUR") != "":   # vuorokauden kohta (pelikello alkaa klo 8, 90 s / tunti)
		GameState.world.play_seconds = fposmod((float(OS.get_environment("SHOT_HOUR")) - 8.0) * float(DataDB.ecology["clock"]["seconds_per_hour"]), 24.0 * float(DataDB.ecology["clock"]["seconds_per_hour"]))
	GameState.autosave_enabled = false
	if OS.get_environment("SHOT_CAMP") != "":   # oma leiri: SHOT_CAMP=<paikka>[,<vaihe>] perustaa leirin ja kutsuu asukkaat
		var sc := OS.get_environment("SHOT_CAMP").split(",")
		Community.found(GameState.world, sc[0])
		if sc.size() > 1 and int(sc[1]) >= 1:
			for rid in DataDB.community["residents"]:
				Community.invite(GameState.world, rid)
			Community.set_stage(GameState.world, int(sc[1]))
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
	if mode.begins_with("room:"):   # metsän huone: room:<id>[:<etäisyys keskeltä tien puolelta>] katsoen huoneen keskelle
		var rq := mode.split(":")
		var c: Vector3 = reg.forest.room_world(rq[1])
		var road_pt := reg.forest.road_world(float(rq[3]) if rq.size() > 3 else 0.0, 0.0)
		for rm in reg.forest.rooms:
			if str(rm["id"]) == rq[1]:
				road_pt = reg.forest.road_world(float(rm["x"]), 0.0)
		var back := Vector3(road_pt.x - c.x, 0, road_pt.z - c.z).normalized() * (float(rq[2]) if rq.size() > 2 else 14.0)
		var at := c + back
		p.global_position = reg.floor_at(at.x, at.z) + Vector3(0, 0.6, 0)
		p.velocity = Vector3.ZERO
		p._yaw = atan2(c.x - at.x, c.z - at.z) + PI
		p.facing = p._yaw
		p._pitch = -0.05
	elif mode.begins_with("road:"):   # metsätie: road:<x tien suunnassa>[:<poikkeama>][:back]
		var rp := mode.split(":")
		var rx := float(rp[1])
		var off := float(rp[2]) if rp.size() > 2 else 0.0
		var g := reg.forest.road_world(rx, off)
		var ahead := reg.forest.road_world(rx + (-6.0 if rp.size() > 3 else 6.0), off)
		p.global_position = reg.floor_at(g.x, g.z) + Vector3(0, 0.6, 0)
		p.velocity = Vector3.ZERO
		p._yaw = atan2(ahead.x - g.x, ahead.z - g.z) + PI
		p.facing = p._yaw
		p._pitch = -0.1
	elif mode.begins_with("cam:"):   # vapaa kamera: cam:<x>,<y>,<z>,<kohde x>,<kohde y>,<kohde z> (maisemat, vuori)
		var cv := mode.substr(4).split(",")
		var fc := Camera3D.new()
		fc.far = 220.0
		fc.fov = 60.0
		add_child(fc)
		fc.global_position = Vector3(float(cv[0]), float(cv[1]), float(cv[2]))
		fc.look_at(Vector3(float(cv[3]), float(cv[4]), float(cv[5])))
		fc.current = true
		p.visible = false   # pelaaja jää aloituspaikkaan (kohteen viereen siirretty pelaaja voi joutua taisteluun ja kuolla, jolloin kuva ei valmistu)
	elif mode.begins_with("ocam:"):   # ulkoalueen omissa koordinaateissa: ocam:<x>,<z>,<korkeus maasta>,<kohde x>,<kohde z>,<kohteen korkeus maasta>
		var ov := mode.substr(5).split(",")
		var od: Outdoor = reg.outdoor
		var g1: Variant = od.ground_at(float(ov[0]), float(ov[1]))
		var g2: Variant = od.ground_at(float(ov[3]), float(ov[4]))
		var y1: float = (g1 as Vector3).y if g1 != null else 0.0
		var y2: float = (g2 as Vector3).y if g2 != null else 0.0
		var oc := Camera3D.new()
		oc.far = 260.0
		oc.fov = 65.0
		add_child(oc)
		oc.global_position = od.global_transform * Vector3(float(ov[0]), y1 + float(ov[2]), float(ov[1]))
		oc.look_at(od.global_transform * Vector3(float(ov[3]), y2 + float(ov[5]), float(ov[4])))
		oc.current = true
		p.visible = false
	elif mode.begins_with("inn:"):   # majatalo: inn:<x>,<y>,<z>,<kohde x>,<kohde y>,<kohde z> rakennuksen omissa koordinaateissa (ovi +z)
		var iv := mode.substr(4).split(",")
		var inn: Inn = reg.outdoor.inn
		print("INN ", inn.global_position, " yaw ", inn.rotation.y)
		var ic := Camera3D.new()
		ic.far = 220.0
		ic.fov = 70.0
		add_child(ic)
		ic.global_position = inn.global_transform * Vector3(float(iv[0]), float(iv[1]), float(iv[2]))
		ic.look_at(inn.global_transform * Vector3(float(iv[3]), float(iv[4]), float(iv[5])))
		ic.current = true
		p.visible = false
	elif mode.begins_with("top"):   # top tai top:<x>,<z>,<koko>
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		var tc := Vector3(0, 120, 0)
		cam.size = 150.0
		if mode == "top_village":
			var vc := reg.strip_village_center()
			tc = Vector3(vc.x, 160, vc.y)
			cam.size = 120.0
		elif mode.begins_with("top:"):
			var tp := mode.substr(4).split(",")
			tc = Vector3(float(tp[0]), 160, float(tp[1]))
			cam.size = float(tp[2])
		elif mode.begins_with("otop:"):   # ulkoalueen omissa koordinaateissa
			var tp := mode.substr(5).split(",")
			tc = reg.outdoor.global_transform * Vector3(float(tp[0]), 160, float(tp[1]))
			cam.size = float(tp[2])
		cam.far = 400.0
		add_child(cam)
		cam.global_position = tc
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
		if g == null:   # luolansuun kuoppa tms. (ground_at hylkää matalan lattian): suora lattiahaku
			var fy: float = reg.outdoor.sdf.floor_y(pos.x, pos.y, 60.0, -10.0, 0.5)
			g = Vector3(pos.x, fy, pos.y) if fy != -INF else null
		p.global_position = ((g as Vector3) if g != null else Vector3(pos.x, 14.0, pos.y)) + Vector3(0, 0.6, 0)
		p.velocity = Vector3.ZERO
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
	if OS.get_environment("NEAR_PROBE") != "":   # mikä geometria on kameran ja pelaajan välissä (kelluvan kohteen tunnistus)
		var cp: Vector3 = get_viewport().get_camera_3d().global_position
		var tp: Vector3 = p.global_position + Vector3(0, 0.8, 0)
		print("CAM ", cp, " -> ", tp)
		for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			if gi.is_visible_in_tree() and gi.get_aabb().size.length() < 30.0 and (gi.global_transform * gi.get_aabb()).intersects_segment(cp, tp):
				print("BETWEEN ", gi.get_class(), " ", gi.global_transform * gi.get_aabb(), " ", ((gi as MultiMeshInstance3D).multimesh.mesh.resource_path + " n=" + str((gi as MultiMeshInstance3D).multimesh.instance_count) + " vis " + str(gi.visibility_range_begin) + "-" + str(gi.visibility_range_end)) if gi is MultiMeshInstance3D else "")
	DirAccess.make_dir_recursive_absolute(str(a[0]).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
