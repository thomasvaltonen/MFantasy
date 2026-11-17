class_name TreasureRoom
extends Node3D
## Rakennettu aarrehuone: tasainen kaiverrettu tila luolassa (SDF `rooms`), jonka sisään rakennetaan lattia, seinät, ovi-aukko,
## pylväät, soihdut ja rekvisiitta modulaarisista paloista. Selvästi ihmisen tai olennon tekemä, erottuu luonnonluolasta heti.
## Origo on huoneen lattian keskellä (kaiverruksen lattiataso). Seinät rakennetaan sisäpinnat huoneeseen päin.

const VILLAGE := "res://assets/village/"

var w := 6.0            # sisämitat metreinä (parillisia, seinämoduuli 2 m)
var d := 6.0
var door := "+z"        # mihin suuntaan käytävä lähtee: "+x", "-x", "+z", "-z"
var style := "brick"    # "brick" tai "wood"
var pillars := 0
var torches := 2
var seed_v := 1
var ground: Callable   # (x, z) -> lattiapiste maailmassa (siirtymävyöhykkeitä varten)
var _rng := RandomNumberGenerator.new()


func _piece(name_v: String) -> Node3D:
	return (load(VILLAGE + name_v + ".gltf") as PackedScene).instantiate() as Node3D


func _ready() -> void:
	add_to_group("treasure_rooms")
	_rng.seed = seed_v
	var wu := int(w / 2.0)
	var du := int(d / 2.0)
	var floor_name := "Floor_Brick" if style == "brick" else "Floor_WoodDark"
	for ix in wu:
		for iz in du:
			var f := _piece(floor_name)
			f.position = Vector3(-w * 0.5 + 1.0 + ix * 2.0, 0.04, -d * 0.5 + 1.0 + iz * 2.0)
			add_child(f)
	# seinät sisäpinta huoneeseen päin: (sivu, moduulien määrä, siirtymä, kierto, kulkusuunta)
	var wall_style := "UnevenBrick" if style == "brick" else "Plaster"
	var sides := [
		{"k": "+z", "n": wu, "o": Vector3(0, 0, d * 0.5), "ry": PI, "dx": Vector3(1, 0, 0)},
		{"k": "-z", "n": wu, "o": Vector3(0, 0, -d * 0.5), "ry": 0.0, "dx": Vector3(-1, 0, 0)},
		{"k": "+x", "n": du, "o": Vector3(w * 0.5, 0, 0), "ry": -PI * 0.5, "dx": Vector3(0, 0, -1)},
		{"k": "-x", "n": du, "o": Vector3(-w * 0.5, 0, 0), "ry": PI * 0.5, "dx": Vector3(0, 0, 1)},
	]
	for s in sides:
		var cnt: int = s["n"]
		for i in cnt:
			var is_door: bool = (s["k"] == door) and i == int(cnt / 2)
			var off := (float(i) - (cnt - 1) * 0.5) * 2.0
			if is_door:
				_doorway((s["o"] as Vector3) + (s["dx"] as Vector3) * off, float(s["ry"]))
				continue
			var wall := _piece("Wall_%s_Straight" % wall_style)
			wall.position = (s["o"] as Vector3) + (s["dx"] as Vector3) * off
			wall.rotation.y = s["ry"]
			add_child(wall)
			_collider(wall, Vector3(2.0, 3.1, 0.4), Vector3(0, 1.55, -0.1))
	# kattopalkisto peittää seinän ja kallion välisen raon
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w + 0.8, 0.3, d + 0.8)
	beam.mesh = bm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.2, 0.13, 0.08)
	wood.roughness = 0.95
	beam.material_override = wood
	beam.position = Vector3(0, 3.15, 0)
	add_child(beam)
	_collider(beam, bm.size, Vector3.ZERO)   # katolla on törmäys: kamera ei pääse palkiston yläpuolelle
	# pylväät
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.46, 0.41, 0.36)
	stone.roughness = 1.0
	var spots: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	for i in mini(pillars, 4):
		var sp: Vector2 = spots[i]
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.32
		cm.bottom_radius = 0.4
		cm.height = 4.6   # pylväs jatkuu katon kallioon
		col.mesh = cm
		col.material_override = stone
		col.position = Vector3(sp.x * (w * 0.5 - 1.1), 2.1, sp.y * (d * 0.5 - 1.1))
		add_child(col)
		col.set_meta("grounded", true)
		_collider(col, Vector3(0.8, 3.1, 0.8), Vector3.ZERO)
	# soihdut seinillä (kohdat sivuseinillä, ei oven kohdalla)
	var torch_spots: Array = [Vector3(-w * 0.5 + 0.35, 2.0, -d * 0.25), Vector3(w * 0.5 - 0.35, 2.0, d * 0.25), Vector3(-w * 0.5 + 0.35, 2.0, d * 0.25), Vector3(w * 0.5 - 0.35, 2.0, -d * 0.25)]
	for i in mini(torches, 4):
		_torch(torch_spots[i])
	_door_seam()
	call_deferred("_settle")
	# rekvisiitta: laatikoita nurkissa
	for i in int(w * d / 24.0):
		var cr := _piece("Prop_Crate")
		var cx := _rng.randf_range(-1.0, 1.0)
		var sx := -1.0 if i % 2 == 0 else 1.0
		cr.position = Vector3(sx * (w * 0.5 - 0.9) + cx * 0.2, 0.04, -d * 0.5 + 0.9 + float(i) * 0.4)
		cr.rotation.y = _rng.randf() * TAU
		cr.scale = Vector3.ONE * 0.8
		add_child(cr)
		cr.set_meta("grounded", true)


## Ovi-aukko: 2 m leveä aukko (kulkee navigoinnissa ja pelaajalle), kivipielet ja päällyspalkki.
func _doorway(pos: Vector3, ry: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = ry
	add_child(holder)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.46, 0.41, 0.36)
	stone.roughness = 1.0
	for sx in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.35, 3.1, 0.5)
		post.mesh = bm
		post.material_override = stone
		post.position = Vector3(sx * 1.17, 1.55, 0.0)
		holder.add_child(post)
		_collider(post, Vector3(0.35, 3.1, 0.5), Vector3.ZERO)
	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(2.7, 0.7, 0.5)
	lintel.mesh = lm
	lintel.material_override = stone
	lintel.position = Vector3(0, 2.75, 0)
	holder.add_child(lintel)


func _collider(parent: Node3D, size: Vector3, offset: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = offset
	body.add_child(cs)
	parent.add_child(body)


func _torch(p: Vector3) -> void:
	var holder := Node3D.new()
	holder.position = p
	add_child(holder)
	var stick := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.07
	cm.height = 0.7
	stick.mesh = cm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.2, 0.13, 0.08)
	stick.material_override = wood
	holder.add_child(stick)
	var flame := MeshInstance3D.new()
	var fm := SphereMesh.new()
	fm.radius = 0.11
	fm.height = 0.28
	flame.mesh = fm
	var fire := StandardMaterial3D.new()
	fire.albedo_color = Color(1.0, 0.6, 0.2)
	fire.emission_enabled = true
	fire.emission = Color(1.0, 0.55, 0.15)
	fire.emission_energy_multiplier = 3.0
	flame.material_override = fire
	flame.position.y = 0.42
	holder.add_child(flame)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.28)
	l.light_energy = 1.6
	l.omni_range = 9.0
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.add_to_group("light_sources")
	l.position.y = 0.6
	holder.add_child(l)


## Ulkopuolen siirtymävyöhyke: sortunutta kiveä ja pölyä oven edessä, jotta rakennelma ei näytä asetetulta kallion päälle.
func _door_seam() -> void:
	if not ground.is_valid():
		return
	var out := Vector3.ZERO
	match door:
		"+x": out = Vector3(1, 0, 0)
		"-x": out = Vector3(-1, 0, 0)
		"+z": out = Vector3(0, 0, 1)
		"-z": out = Vector3(0, 0, -1)
	var half := (w if door.ends_with("x") else d) * 0.5
	var mouth := global_position + out * (half + 2.2)
	var g: Vector3 = ground.call(mouth.x, mouth.z)
	if g.y == -INF:
		return
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = Vector3.ZERO
	Seams.scatter(self, g, 3.2, 1.3, ground, seed_v + 11, "rock", 22)
	Seams.scatter(self, g, 2.4, 0.8, ground, seed_v + 12, "debris", 8)
	Seams.contact_shadow(self, to_local(g), 1.6, 0.5)


## Lattialla seisovat osat (pylväät, laatikot) asetetaan lattian todelliseen korkeuteen (sortunut nurkka voi nostaa lattiaa).
func _settle() -> void:
	if not ground.is_valid():
		return
	for n in get_children():
		var node := n as Node3D
		if node == null or not node.has_meta("grounded"):
			continue
		var meshes: Array = [node] if node is MeshInstance3D else []
		meshes.append_array(node.find_children("*", "MeshInstance3D", true, false))
		var bb := AABB()
		var first := true
		for mi in meshes:
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			var b: AABB = m.global_transform * m.get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		if first:
			continue
		var c := bb.get_center()
		var hs := Placement.heights(ground, c.x, c.z, clampf(minf(bb.size.x, bb.size.z) * 0.4, 0.05, 0.8))
		var ry := Placement.rest_y(hs)
		if ry != -INF:
			node.global_position.y += ry - bb.position.y
