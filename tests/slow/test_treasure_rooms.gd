extends GutTest
## Aarrehuoneet: oma suljettu kohtaus palakokoonpanona; SDF-kaiverrus on huonetta isompi, tunneli päättyy kehykseen,
## luolan pinta ei näy huoneen sisällä, ja variaatiot syntyvät palojen yhdistelmistä.


func _build(rid: String) -> Region:
	GameState.new_world(321)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build(rid, false)
	return r


func test_carved_void_is_larger_than_the_room_so_rock_cannot_reach_the_walls() -> void:
	var margin := float(DataDB.rooms["margin"])
	for rid in DataDB.regions["regions"]:
		var d := DataDB.region_def(rid)
		var sdf := CaveSdf.new(d["cave"])
		for tr in d["treasure_rooms"]:
			var c := Vector3(float(tr["pos"][0]), float(tr["pos"][1]), float(tr["pos"][2]))
			var hx := float(tr["w"]) * 0.5 + margin - 1.0
			var hz := float(tr["d"]) * 0.5 + margin - 1.0
			for fx in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				for fz in [-1.0, -0.5, 0.0, 0.5, 1.0]:
					for y in [0.7, 1.6, 2.6, 3.4, 4.2]:
						var p := c + Vector3(hx * fx, y, hz * fz)
						assert_lt(sdf.air(p), 0.0, "%s %s: tyhjää tilaa huoneen ympärillä (%s)" % [rid, tr["id"], str(p)])


func test_tunnel_ends_at_the_door_frame_which_covers_the_seam() -> void:
	var margin := float(DataDB.rooms["margin"])
	for rid in DataDB.regions["regions"]:
		var d := DataDB.region_def(rid)
		for i in (d["treasure_rooms"] as Array).size():
			var tr: Dictionary = d["treasure_rooms"][i]
			var site: Dictionary = {}
			for rs in d["sites"]["rooms"]:
				if rs.has("tr") and int(rs["tr"]) == i:
					site = rs
			var tube: Dictionary = d["cave"]["tubes"][int(site["tube"])]
			var p0: Array = tube["points"][0]
			var out := {"+x": Vector2(1, 0), "-x": Vector2(-1, 0), "+z": Vector2(0, 1), "-z": Vector2(0, -1)}[str(tr["door"])] as Vector2
			var rel := Vector2(float(p0[0]) - float(tr["pos"][0]), float(p0[2]) - float(tr["pos"][2]))
			var half_out := (float(tr["w"]) if absf(out.x) > 0.5 else float(tr["d"])) * 0.5
			assert_almost_eq(rel.dot(out), half_out + margin - 0.1, 0.05, "%s %s: tunneli alkaa kehyksen kohdalta" % [rid, tr["id"]])
			assert_lt(absf(rel.dot(Vector2(-out.y, out.x))), 0.05, "tunneli on oven akselilla")
			assert_lte(float(tube["radius"][0]), 1.8 + 0.001, "tunnelin suu mahtuu kehyksen (6,4 x 4,2 m) taakse")


func test_variants_are_piece_combinations_and_vary_between_rooms() -> void:
	var combos := {}
	var total := 0
	for rid in DataDB.regions["regions"]:
		for tr in DataDB.region_def(rid)["treasure_rooms"]:
			var v := TreasureRoom.pick_variant(str(tr["style"]), hash(rid + str(tr["id"])))
			var again := TreasureRoom.pick_variant(str(tr["style"]), hash(rid + str(tr["id"])))
			assert_eq(JSON.stringify(v), JSON.stringify(again), "sama siemen, sama yhdistelmä")
			combos[JSON.stringify(v)] = true
			total += 1
	assert_gte(combos.size(), mini(4, total), "huoneet eroavat palojen yhdistelmillä (%d / %d)" % [combos.size(), total])


func test_no_cave_surface_inside_the_room() -> void:
	for rid in ["r1", "r5"]:
		var r := _build(rid)
		for _i in 3:
			await get_tree().physics_frame
		var space := r.get_world_3d().direct_space_state
		var rooms := 0
		for tr in DataDB.region_def(rid)["treasure_rooms"]:
			rooms += 1
			var c := Vector3(float(tr["pos"][0]), float(tr["pos"][1]) + 1.2, float(tr["pos"][2]))
			var door_dir := {"+x": Vector3(1, 0, 0), "-x": Vector3(-1, 0, 0), "+z": Vector3(0, 0, 1), "-z": Vector3(0, 0, -1)}[str(tr["door"])] as Vector3
			var dirs: Array = [Vector3.UP]
			for k in 16:
				var a := TAU * float(k) / 16.0
				var dir := Vector3(cos(a), 0, sin(a))
				if dir.dot(door_dir) > 0.8:
					continue   # oviaukon suunta avautuu tunneliin
				dirs.append(dir)
			for dir in dirs:
				var q := PhysicsRayQueryParameters3D.create(c, c + (dir as Vector3) * 14.0, 1)
				var hit := space.intersect_ray(q)
				assert_false(hit.is_empty(), "%s %s: huone on suljettu (%s)" % [rid, tr["id"], str(dir)])
				if not hit.is_empty():
					var col := hit["collider"] as Node
					var terrain := col.get_parent() != null and col.get_parent().get_parent() is CaveWorld
					if str(tr["style"]) == "cave":
						continue   # luolakitin huoneessa kattona ja ritiläportin takana on tarkoituksella SDF:n kallio (tyylitelty luolashader)
					assert_false(terrain, "%s %s: luolan pinta ei näy huoneessa (%s)" % [rid, tr["id"], str(dir)])
		assert_gt(rooms, 0)
