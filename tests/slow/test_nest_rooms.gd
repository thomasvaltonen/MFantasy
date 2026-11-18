extends GutTest
## Pesähuoneet: jokaisella pesällä on oma suljettu huoneensa (kuori törmäyksellä), huone on tyypin mukainen, pesä on sen sisällä,
## kynnyksellä on merkkejä, jotka tihenevät oveen päin, ja kaikki kolme tyyppiä rakentuvat.

func _region() -> Region:
	GameState.new_world(321)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child_autofree(vp)
	var r := Region.new()
	vp.add_child(r)
	r.build("r1", false)
	await get_tree().physics_frame
	return r


func test_every_nest_stands_inside_its_own_closed_room() -> void:
	var r := await _region()
	var d: Dictionary = r.def
	var rooms: Dictionary = {}
	for nr in d["nest_rooms"]:
		rooms[str(nr["id"])] = nr
	assert_eq(rooms.size(), (d["nests"] as Array).size())
	for n in d["nests"]:
		var nr: Dictionary = rooms[str(n["room"])]
		var along := float(nr["along"])
		var across := float(nr["across"])
		var dx := absf(float(n["pos"][0]) - float(nr["pos"][0]))
		var dz := absf(float(n["pos"][2]) - float(nr["pos"][2]))
		var door_x := str(nr["door"]).ends_with("x")
		assert_lt(dx, (along if door_x else across) * 0.5, "%s: pesä huoneen sisällä (x)" % n["id"])
		assert_lt(dz, (across if door_x else along) * 0.5, "%s: pesä huoneen sisällä (z)" % n["id"])
		var style: String = str(DataDB.ecology["species"][str(n["species"])]["nest_style"])
		var expected := {"camp": "palisade", "web": "silk", "bones": "ribs"}
		assert_eq(str(nr["kind"]), expected.get(style, str(nr["kind"])), "%s: huoneen tyyppi vastaa lajin pesätyyppiä" % n["id"])
	var shells := 0
	for room in get_tree().get_nodes_in_group("nest_rooms"):
		if r.is_ancestor_of(room):
			shells += room.find_children("*", "CollisionShape3D", true, false).size()
	assert_gte(shells, 2 * 2, "jokaisella huoneella on kuori ja kaula törmäyksellä")


func test_room_kinds_are_geometrically_distinct_and_build() -> void:
	var sigs := {}
	for k in ["palisade", "silk", "ribs"]:
		var room := NestRoom.new()
		room.kind = k
		room.across = 12.0 if k != "ribs" else 8.0
		room.along = 12.0 if k != "ribs" else 18.0
		room.door = "-z"
		add_child_autofree(room)
		var tris := 0
		var meshes := 0
		for mi in room.find_children("*", "MeshInstance3D", true, false):
			meshes += 1
			var m := (mi as MeshInstance3D).mesh
			if m != null:
				tris += m.get_faces().size() / 3
		assert_gt(meshes, 8, "%s: rakentuu" % k)
		sigs[k] = tris
	assert_eq(sigs.size(), 3)
	assert_ne(sigs["palisade"], sigs["silk"])
	assert_ne(sigs["silk"], sigs["ribs"])


func test_threshold_signs_thicken_towards_the_door() -> void:
	for k in ["palisade", "silk", "ribs"]:
		var room := NestRoom.new()
		room.kind = k
		room.approach = 14.0
		room.door = "-z"
		room.across = 12.0
		room.along = 12.0
		add_child_autofree(room)
		# ovi on z-suunnassa -z: merkit sijaitsevat ovesta ulospäin (-z); lasketaan palat etäisyysvyöhykkeittäin
		var near := 0
		var far := 0
		var door_z := -(6.0 + NestRoom.MARGIN)
		for ch in room.get_children():
			var n3 := ch as Node3D
			if n3 == null or n3 is OmniLight3D:
				continue
			var s := -n3.position.z + door_z * -1.0 - 2.0 * 0.0
			var dist := absf(n3.position.z - door_z)
			if n3.position.z < door_z:
				if dist < 7.0:
					near += 1
				else:
					far += 1
		assert_gt(near, far, "%s: merkkejä enemmän ovella (lähellä %d, kaukana %d)" % [k, near, far])


func test_nestless_wanderers_keep_the_start_region_alive() -> void:
	var r := await _region()
	var d: Dictionary = r.def
	assert_gte((d["wanderers"] as Array).size(), 4, "pesättömiä kulkijoita on useita")
	var live := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if r.is_ancestor_of(e) and (e as Enemy).is_wanderer:
			live += 1
			assert_ne((e as Enemy).presence_reason, "", "kulkijalla on läsnäolon syy")
			assert_eq((e as Enemy).nest_id, "", "kulkijalla ei ole pesää")
	assert_eq(live, (d["wanderers"] as Array).size(), "kaikki kulkijat luotu")
