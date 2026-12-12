extends Node3D
## Kehittäjätyökalu: kuvat jokaisesta pesästä pelaajan kuvakulmasta: kaukaa (miten pelaaja sen huomaa) ja läheltä, kansioon debug/output/nests/.
## Käyttö: godot --path . debug/shots/nest_shots.tscn -- [alue]   (oletus r1)

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var rid: String = args[0] if args.size() > 0 else "r1"
	GameState.new_world(7)
	var r := Region.new()
	r.ambient_floor = 0.3
	add_child(r)
	r.build(rid, false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 300.0
	add_child(cam)
	cam.current = true
	var own := OmniLight3D.new()
	own.light_color = Color(1.0, 0.85, 0.65)
	own.light_energy = 1.2
	own.omni_range = 12.0
	add_child(own)
	for _i in 30:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://debug/output/nests"))
	for n in r.def["nests"]:
		var den: Dictionary = n.get("den", {})
		var kind := str(den.get("kind", "?"))
		var a := Vector3(n["pos"][0], n["pos"][1], n["pos"][2])
		var shots: Dictionary = {}
		match kind:
			"sprawl":
				var sp: Array = den["spots"]
				var s0 := Vector3(sp[0][0], a.y, sp[0][1])
				shots = {"far": [a + Vector3(9, 1.5, 0), a], "nook": [s0 + (a - s0).normalized() * 4.0, s0], "across": [Vector3(sp[2][0], a.y, sp[2][1]), Vector3(sp[5][0], a.y + 1.0, sp[5][1])]}
			"shaft":
				var b: Array = den["base"]
				var bp := Vector3(b[0], den["base_y"], b[1])
				shots = {"below": [bp + Vector3(5, 1.5, 0), bp + Vector3(0, 12, 0)], "up": [bp + Vector3(0.5, 1.5, 0), bp + Vector3(0, 14, 0)], "base": [bp + Vector3(4, 1.5, 4), bp + Vector3(0, 0.5, 0)]}
			"fissures":
				var m: Array = den["mouths"]
				var mp := Vector3(m[1][0], den["floor_y"], m[1][1])
				shots = {"far": [a + Vector3(0, 1.5, 0), mp + Vector3(0, 1.0, 0)], "mouth": [mp + (a - mp).normalized() * 3.5, mp + Vector3(0, 1.0, 0)], "inside": [Vector3(den["pockets"][1][0], den["floor_y"], den["pockets"][1][1]) + Vector3(0, 1.4, 0), mp + Vector3(0, 1.0, 0)]}
			"adit":
				var mo: Array = den["mouth"]
				var mpv := Vector3(mo[0], den["floor_y"], mo[1])
				var fc: Array = den["faces"][0]
				shots = {"far": [a + Vector3(0, 1.5, 0), mpv + Vector3(0, 1.2, 0)], "mouth": [mpv + (a - mpv).normalized() * 4.0, mpv + Vector3(0, 1.2, 0)], "face": [mpv + Vector3(0, 1.4, 0), Vector3(fc[0], den["floor_y"] + 1.2, fc[1])]}
			"lattice":
				var an: Array = den["anchors"]
				var a0 := Vector3(an[0][0], den["floor_y"], an[0][1])
				var a2 := Vector3(an[2][0], den["floor_y"], an[2][1])
				shots = {"across": [a0 + (a0 - a2).normalized() * 2.5, a2 + Vector3(0, 2.4, 0)], "side": [Vector3(an[1][0], den["floor_y"], an[1][1]) + Vector3(0, 1.5, 0), Vector3(an[3][0], den["floor_y"] + 2.4, an[3][1])]}
			"burrow":
				var mo2: Array = den["mounds"]
				var m0 := Vector3(mo2[0][0], den["floor_y"], mo2[0][1])
				shots = {"far": [a + Vector3(0, 1.5, 0) + (a - m0).normalized() * 4.0, m0 + Vector3(0, 0.8, 0)], "near": [m0 + (a - m0).normalized() * 3.2, m0 + Vector3(0, 0.6, 0)]}
			"barrow":
				var gr: Array = den["graves"]
				var g0 := Vector3(gr[0][0], a.y, gr[0][1])
				var mo3: Array = den["mouth"]
				var mv := Vector3(mo3[0], a.y, mo3[1])
				var cr: Array = den["crypt"]
				var cv := Vector3(cr[0], cr[1], cr[2])
				var rp: Array = den["ramp"]
				var r2v := Vector3(rp[2][0], rp[2][1], rp[2][2])
				shots = {"far": [a + (a - g0).normalized() * 6.0 + Vector3(0, 1.6, 0), g0 + Vector3(0, 0.6, 0)], "graves": [g0 + (a - g0).normalized() * 3.5 + Vector3(0, 1.4, 0), g0], "mouth": [a + (a - mv).normalized() * 2.5 + Vector3(0, 2.2, 0), mv + Vector3(0, 0.5, 0)], "ramp": [r2v + Vector3(0, 1.5, 0), cv + Vector3(0, 0.8, 0)], "crypt": [cv + (r2v - cv).normalized() * 3.0 + Vector3(0, 1.5, 0), cv + Vector3(0, 0.6, 0) - (r2v - cv).normalized() * 3.0]}
			"ossuary":
				var he: Array = den["heaps"]
				var bd: Array = den["bed"]
				var bv := Vector3(bd[0], den["floor_y"], bd[1])
				shots = {"far": [bv + Vector3(8, 1.6, 6), bv + Vector3(0, 0.8, 0)], "near": [Vector3(he[0][0], den["floor_y"], he[0][1]) + Vector3(0, 1.5, 0) + (Vector3(he[0][0], 0, he[0][1]) - bv).normalized() * 2.0, bv + Vector3(0, 0.6, 0)]}
		for k in shots:
			var s: Array = shots[k]
			var p: Vector3 = s[0]
			var fl: Vector3 = r.floor_near(p.x, p.z, p.y + 2.0)
			cam.global_position = Vector3(p.x, maxf(p.y, fl.y + 1.5) if fl.y != -INF else p.y, p.z)
			cam.look_at(s[1])
			own.global_position = cam.global_position
			for _f in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/nests/%s_%s_%s_%s.png" % [rid, str(n["id"]), kind, k]))
	for w in r.def.get("wanderers", []):
		var gi := 0
		for gs in w.get("grazing", []):
			var gp := Vector3(gs[0], 0, gs[1])
			var gf: Vector3 = r.floor_at(gp.x, gp.z)
			if gf.y == -INF:
				continue
			cam.global_position = gf + Vector3(5.0, 1.6, 4.0)
			cam.look_at(gf + Vector3(0, 1.4, 0))
			own.global_position = cam.global_position
			for _f in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/nests/%s_%s_grazing_%d.png" % [rid, str(w["id"]), gi]))
			gi += 1
	for sn in r.def.get("sentinels", []):
		var sp2 := Vector3(sn["pos"][0], 0, sn["pos"][1])
		var sf: Vector3 = r.floor_at(sp2.x, sp2.z)
		var hp := Vector3(sn["hoard_pos"][0], 0, sn["hoard_pos"][1])
		var hf: Vector3 = r.floor_at(hp.x, hp.z)
		var dir := Vector3(sn["facing"][0], 0, sn["facing"][1])
		var sviews := {"far": [sf + dir * 14.0, sf], "near": [sf + dir * 6.0 + Vector3(0, 0, 0), sf], "behind": [hf + Vector3(0, 0, 3.0), hf]}
		for k in sviews:
			var v: Array = sviews[k]
			var p: Vector3 = v[0]
			var fl: Vector3 = r.floor_near(p.x, p.z, sf.y + 3.0)
			cam.global_position = Vector3(p.x, (fl.y if fl.y != -INF else sf.y) + 1.5, p.z)
			cam.look_at(Vector3(v[1].x, v[1].y + 1.4, v[1].z))
			own.global_position = cam.global_position
			for _f in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/nests/%s_%s_sentinel_%s.png" % [rid, str(sn["id"]), k]))
	for tr in r.def.get("treasure_rooms", []):
		var c := Vector3(tr["pos"][0], tr["pos"][1], tr["pos"][2])
		var out := {"+x": Vector3(1, 0, 0), "-x": Vector3(-1, 0, 0), "+z": Vector3(0, 0, 1), "-z": Vector3(0, 0, -1)}[str(tr["door"])] as Vector3
		var views := {"door": [c + out * 11.0, c + out * 5.0], "inside": [c + out * 4.2, c - out * 2.0], "side": [c - out * 3.5 + Vector3(-out.z, 0, out.x) * 3.0, c]}
		for k in views:
			var v: Array = views[k]
			var p: Vector3 = v[0]
			var fl: Vector3 = r.floor_near(p.x, p.z, c.y + 3.0)
			cam.global_position = Vector3(p.x, fl.y + 1.5, p.z)
			cam.look_at(Vector3(v[1].x, fl.y + 1.2, v[1].z))
			own.global_position = cam.global_position
			for _f in 8:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://debug/output/nests/%s_%s_room_%s.png" % [rid, str(tr["id"]), k]))
	get_tree().quit()
