class_name Outdoor
extends Node3D
## Ulkoalueen ympäristö: päivänvalo, metsä (puut), ruoho ja kylä. Rakennetaan alueen datasta (`outdoor`-kenttä)
## ja alueen siemenluvusta, joten tulos on joka kerta sama. Maasto itse tulee luolageneraattorin SDF:stä (maanpinta),
## tämä luokka lisää sen päälle kasvillisuuden (MultiMesh) ja rakennukset.

const NATURE := "res://assets/glTF/"
const VILLAGE := "res://assets/village/"
const VILLAGE_KIT := "res://assets/village_kit/"   # Modular Village -kitin pienet esineet (OBJ, tasavärit)
const TREES := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "Pine_1", "Pine_2", "Pine_3", "TwistedTree_1", "DeadTree_1"]
const GRASS := ["Grass_Common_Tall", "Grass_Wispy_Short", "Grass_Common_Short", "Fern_1"]
const SMALL := ["Bush_Common", "Bush_Common_Flowers", "Flower_3_Group", "Flower_4_Group", "Rock_Medium_1", "Rock_Medium_2", "Mushroom_Common"]

var sdf: CaveSdf
var cfg: Dictionary = {}
var rng := RandomNumberGenerator.new()
var ground_y := 14.0
var village_center := Vector2(1e6, 1e6)
var village_radius := 0.0
var avoid: Array = []          # Vector2-pisteet, joiden ympäriltä kasvillisuus pidetään pois: [pos, säde]
var houses: Array = []         # kylän talojen jalanjäljet: {pos: Vector3, w: float, d: float, yaw: float}
var stats := {"trees": 0, "grass": 0, "small": 0, "houses": 0, "ms": 0}
static var _mesh_cache: Dictionary = {}


## Rakentaa ulkoalueen. `sdf`: alueen SDF, `cfg`: alueen outdoor-data, `seed_v`: siemen, `avoid_pts`: väistettävät pisteet.
func build(sdf_in: CaveSdf, cfg_in: Dictionary, seed_v: int, env: Environment, avoid_pts: Array = []) -> void:
	var t0 := Time.get_ticks_msec()
	sdf = sdf_in
	cfg = cfg_in
	rng.seed = seed_v
	ground_y = sdf.ground_y
	avoid = avoid_pts.duplicate()
	_sun(env)
	var v: Dictionary = cfg.get("village", {})
	if not v.is_empty():
		village_center = Vector2(float(v["center"][0]), float(v["center"][1]))
		village_radius = float(v.get("radius", 16.0))
		_village(v)
	_forest()
	_grass()
	stats["ms"] = Time.get_ticks_msec() - t0


# --- Valo ------------------------------------------------------------------------------

func _sun(e: Environment) -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = float(cfg.get("sun_energy", 1.5))
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.4, 0.72)
	sky_mat.sky_horizon_color = Color(0.7, 0.78, 0.86)
	sky_mat.ground_horizon_color = Color(0.55, 0.58, 0.55)
	sky_mat.ground_bottom_color = Color(0.2, 0.24, 0.2)
	sky_mat.sun_angle_max = 25.0
	var sky := Sky.new()
	sky.sky_material = sky_mat
	if e != null:
		e.background_mode = Environment.BG_SKY
		e.sky = sky
		e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		e.ambient_light_energy = 0.9
		e.fog_light_color = Color(0.62, 0.7, 0.8)
		e.fog_density = 0.0025
		e.volumetric_fog_enabled = false


# --- Apurit ----------------------------------------------------------------------------

## Lattiapiste (x, z) ulkoalueen maanpinnalta tai null, jos kohta ei ole avointa maata (kuilu, kallio, luolansuu).
func ground_at(x: float, z: float) -> Variant:
	var top := ground_y + 14.0
	var y := sdf.floor_y(x, z, top, ground_y - 9.0, 0.5)
	if y == -INF or y < ground_y - 3.0:
		return null
	if sdf.air(Vector3(x, y + 9.0, z)) > 0.0:
		return null   # katto tai kalliotorni päällä
	return Vector3(x, y, z)


func _gentle(p: Vector3, min_up: float = 0.93) -> bool:
	var e := 0.5
	var q := p + Vector3(0, 0.3, 0)
	var g := Vector3(
		sdf.air(q + Vector3(e, 0, 0)) - sdf.air(q - Vector3(e, 0, 0)),
		sdf.air(q + Vector3(0, e, 0)) - sdf.air(q - Vector3(0, e, 0)),
		sdf.air(q + Vector3(0, 0, e)) - sdf.air(q - Vector3(0, 0, e)))
	if g.length() < 0.0001:
		return false
	return (-g.normalized()).y >= min_up


func _blocked(x: float, z: float, extra: float = 0.0) -> bool:
	var p2 := Vector2(x, z)
	if village_radius > 0.0 and p2.distance_to(village_center) < village_radius + extra:
		return true
	for a in avoid:
		if p2.distance_to(a[0]) < float(a[1]) + extra:
			return true
	return false


## Mallin pohjan korjaus: nostaa mallia niin, että sen alin piste on origossa (origo ei aina ole pohjassa).
static func _base_offset(path: String) -> float:
	var m := _mesh_of(path)
	return -m.get_aabb().position.y if m != null else 0.0


static func _mesh_of(path: String) -> Mesh:
	if _mesh_cache.has(path):
		return _mesh_cache[path]
	var res := load(path) as PackedScene
	var out: Mesh = null
	if res != null:
		var inst := res.instantiate()
		var mi := inst.find_children("*", "MeshInstance3D", true, false)
		if not mi.is_empty():
			out = (mi[0] as MeshInstance3D).mesh
		inst.free()
	_mesh_cache[path] = out
	return out


func _multimesh(mesh: Mesh, xforms: Array, shadows: bool, vis_end: float) -> void:
	if mesh == null or xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = vis_end
	add_child(mmi)


func _trunk(pos: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	cs.shape = cyl
	cs.position.y = height * 0.5
	body.add_child(cs)
	body.position = pos
	add_child(body)


# --- Metsä -----------------------------------------------------------------------------

func _forest() -> void:
	var want := int(cfg.get("trees", 70))
	var spacing := float(cfg.get("tree_spacing", 7.0))
	var noise := FastNoiseLite.new()
	noise.seed = rng.seed
	noise.frequency = 0.03
	var per: Dictionary = {}
	var placed: Array = []
	var b0 := sdf.bounds_min
	var b1 := sdf.bounds_max
	for _try in want * 14:
		if stats["trees"] >= want:
			break
		var x := rng.randf_range(b0.x + 4.0, b1.x - 4.0)
		var z := rng.randf_range(b0.z + 4.0, b1.z - 4.0)
		if noise.get_noise_2d(x, z) < -0.1 or _blocked(x, z, 6.0):
			continue
		var ok := true
		for q in placed:
			if Vector2(x, z).distance_to(q) < spacing:
				ok = false
				break
		if not ok:
			continue
		var g: Variant = ground_at(x, z)
		if g == null or not _gentle(g, 0.9):
			continue
		if g.y < float(cfg.get("sand_y", -1000.0)) + 1.0:
			continue   # ei puita hiekalla
		placed.append(Vector2(x, z))
		var name_v: String = TREES[rng.randi() % TREES.size()]
		var s := rng.randf_range(1.1, 1.9) * (0.5 if name_v == "TwistedTree_1" else 1.0)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
		if not per.has(name_v):
			per[name_v] = []
		(per[name_v] as Array).append(Transform3D(basis, g + Vector3(0, _base_offset(NATURE + name_v + ".gltf") * s - 0.1, 0)))   # mallin pohja lattiaan (origo voi poiketa pohjasta), upotus 10 cm
		_trunk(g, 0.5 * s, 4.0 * s)
		stats["trees"] += 1
	for n in per:
		_multimesh(_mesh_of(NATURE + str(n) + ".gltf"), per[n], true, 150.0)


# --- Ruoho ja pienkasvillisuus -----------------------------------------------------------

func _grass() -> void:
	var want := int(cfg.get("grass", 1800))
	var sand_y := float(cfg.get("sand_y", -1000.0))
	var per: Dictionary = {}
	var b0 := sdf.bounds_min
	var b1 := sdf.bounds_max
	for _try in want * 3:
		if stats["grass"] + stats["small"] >= want:
			break
		var x := rng.randf_range(b0.x + 3.0, b1.x - 3.0)
		var z := rng.randf_range(b0.z + 3.0, b1.z - 3.0)
		if _blocked(x, z, 1.0):
			continue
		var g: Variant = ground_at(x, z)
		if g == null or g.y < sand_y + 0.8 or not _gentle(g, 0.88):
			continue
		var small := rng.randf() < 0.12
		var pool: Array = SMALL if small else GRASS
		var name_v: String = pool[rng.randi() % pool.size()]
		var s := rng.randf_range(0.8, 1.5) if not small else rng.randf_range(0.7, 1.1)
		if name_v == "Fern_1":
			s *= 0.4
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
		if not per.has(name_v):
			per[name_v] = []
		(per[name_v] as Array).append(Transform3D(basis, g + Vector3(0, _base_offset(NATURE + name_v + ".gltf") * s - 0.04, 0)))
		stats["small" if small else "grass"] += 1
	for n in per:
		var is_small := SMALL.has(n)
		_multimesh(_mesh_of(NATURE + str(n) + ".gltf"), per[n], is_small, 60.0)


# --- Kylä --------------------------------------------------------------------------------

func _piece(name_v: String) -> Node3D:
	var res := load(VILLAGE + name_v + ".gltf") as PackedScene
	return res.instantiate() as Node3D


## Rakennelma, esine tai aita lattiaan Placement-mittauksella (jalanjäljen viisi pistettä), ei yhden pisteen korkeudella.
func _settle(node: Node3D, max_rad: float) -> void:
	node.set_meta("grounded", true)
	Placement.settle_node(node, func(x: float, z: float) -> Vector3:
		var g: Variant = ground_at(x, z)
		return (g as Vector3) if g != null else Vector3(x, -INF, z), max_rad)


func _village(v: Dictionary) -> void:
	var n := int(v.get("houses", 5))
	var c := village_center
	for i in n:
		var ang := TAU * (float(i) + rng.randf_range(-0.15, 0.15)) / float(n)
		var rad := village_radius * rng.randf_range(0.55, 0.72)
		var pos := Vector2(c.x + cos(ang) * rad, c.y + sin(ang) * rad)
		var g: Variant = ground_at(pos.x, pos.y)
		if g == null:
			continue
		var wu := 2 + rng.randi() % 2
		var du := 2 + rng.randi() % 3
		var yaw := atan2(c.x - pos.x, c.y - pos.y)   # ovi kohti keskustaa
		var h := _house(wu, du, i % 2 == 1)
		h.position = Vector3(pos.x, (g as Vector3).y + 0.02, pos.y)
		h.rotation.y = yaw
		add_child(h)
		_settle(h, 3.0)
		houses.append({"pos": h.position, "w": wu * 2.0, "d": du * 2.0, "yaw": yaw})
		stats["houses"] += 1
	# keskusaukion rekvisiitta
	var g0: Variant = ground_at(c.x, c.y)
	if g0 != null:
		var wagon := _piece("Prop_Wagon")
		wagon.position = (g0 as Vector3) + Vector3(2.0, 0.0, -1.5)
		wagon.rotation.y = rng.randf() * TAU
		add_child(wagon)
		_settle(wagon, 1.2)
		_trunk((g0 as Vector3) + Vector3(2.0, 0.0, -1.5), 1.1, 1.5)
		for k in 4:
			var cr := _piece("Prop_Crate")
			var ca := rng.randf() * TAU
			var cp := Vector2(c.x + cos(ca) * 4.0, c.y + sin(ca) * 4.0)
			var cg: Variant = ground_at(cp.x, cp.y)
			if cg != null:
				cr.position = cg
				cr.rotation.y = rng.randf() * TAU
				add_child(cr)
				_settle(cr, 0.5)
				_trunk(cg, 0.55, 1.0)
	_village_dressing(c)
	_fence(c, village_radius * 0.95)


## Kitin esine (OBJ-verkko tasaväreillä): origo mallin omassa pohjassa; mitat noin metreinä.
func _kit_piece(name_v: String, size_mult: float = 1.0) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = load(VILLAGE_KIT + name_v + ".obj") as Mesh
	mi.scale = Vector3.ONE * size_mult
	var holder := Node3D.new()
	holder.add_child(mi)
	return holder


## Kylän koristeet: kaivo, kärryt keskustan lähellä sekä tynnyreitä, laatikoita ja heinää talojen ovien vieressä. Oma satunnaislukugeneraattori (ei siirrä kasvillisuutta).
func _village_dressing(c: Vector2) -> void:
	var drng := RandomNumberGenerator.new()
	drng.seed = hash([int(c.x), int(c.y)])
	var items: Array = []   # [kitin nimi, paikka xz, koko, törmäyssäde, törmäyskorkeus]
	items.append(["Prop_Well_1", c + Vector2(-1.5, 5.8), 1.4, 1.2, 1.6])
	items.append(["Prop_Cart_1_Barrels", c + Vector2(6.5, 3.0), 1.0, 1.0, 1.0])
	items.append(["Prop_Cart_1_Hay", c + Vector2(-6.5, -3.0), 1.0, 1.0, 1.0])
	for h in houses:
		var pos: Vector3 = h["pos"]
		var yaw: float = h["yaw"]
		var fwd := Vector3(sin(yaw), 0, cos(yaw))   # talon etupuoli (ovi)
		var side := Vector3(cos(yaw), 0, -sin(yaw))
		var front := Vector2(pos.x, pos.z) + Vector2(fwd.x, fwd.z) * (float(h["d"]) * 0.5 + 1.4)
		var sx := (1.0 if drng.randf() < 0.5 else -1.0) * (float(h["w"]) * 0.5 - 0.4)
		var at := front + Vector2(side.x, side.z) * sx
		var pick: Array = [["Prop_Barrel_1", 1.0, 0.35, 0.55], ["Prop_Barrel_2", 1.0, 0.35, 0.6], ["Prop_Barrel_1_Open", 1.0, 0.35, 0.5]]
		var pk: Array = pick[drng.randi() % pick.size()]
		items.append([pk[0], at, pk[1], pk[2], pk[3]])
	var placed: Array[Vector2] = []
	for it in items:
		var xz: Vector2 = it[1]
		var g: Variant = ground_at(xz.x, xz.y)
		if g == null:
			continue
		var blocked := false
		var cd := xz.distance_to(c)
		var gc0: Variant = ground_at(c.x, c.y)
		if gc0 != null and absf((g as Vector3).y - (gc0 as Vector3).y) > 1.0:
			blocked = true   # kylän reunan kuoppa: maasto ja fysiikkalattia eroavat (audit: upotus)
		if absf(cd - 4.0) < float(it[3]) + 0.9 or xz.distance_to(c + Vector2(2.0, -1.5)) < float(it[3]) + 2.2:
			blocked = true   # keskusaukion laatikkorengas (säde 4 m) ja kärry (c + (2, -1,5)) ovat jo paikoillaan
		var half := maxf(float(it[3]), 0.5) * 1.7   # jalanjäljen puolikas (kärryn pituus 3,4 m)
		for dx in [-1.0, 1.0]:
			for dz in [-1.0, 1.0]:
				var gc: Variant = ground_at(xz.x + dx * half, xz.y + dz * half)
				if gc == null or absf((gc as Vector3).y - (g as Vector3).y) > 0.2:
					blocked = true   # rinne: esine upottaisi tai leijuisi
		for q in placed:
			if q.distance_to(xz) < float(it[3]) * 2.0 + 1.0:
				blocked = true   # ei päällekkäin toisen kitin esineen kanssa
		for h in houses:
			var hp: Vector3 = h["pos"]
			var hy: float = h["yaw"]
			var rel := xz - Vector2(hp.x, hp.z)
			var lx := rel.x * cos(hy) - rel.y * sin(hy)   # talon oma koordinaatisto (ovi +z)
			var lz := rel.x * sin(hy) + rel.y * cos(hy)
			var r := float(it[3]) * 1.7 + 0.3
			if absf(lx) < float(h["w"]) * 0.5 + r + 0.6 and absf(lz) < float(h["d"]) * 0.5 + r + 0.6:   # +0,6 m: katon ulkonema
				blocked = true   # ei talon sisään
		if blocked:
			continue
		placed.append(xz)
		var node := _kit_piece(str(it[0]), float(it[2]))
		node.name = "Kit_" + str(it[0])
		node.position = g
		node.rotation.y = drng.randf() * TAU
		add_child(node)
		_settle(node, 1.2)
		# törmäys esineen omana lapsena (proppitarkistus ohittaa esineen omat törmäykset lattiamittauksessa)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = float(it[3])
		cyl.height = float(it[4])
		cs.shape = cyl
		cs.position.y = float(it[4]) * 0.5
		body.add_child(cs)
		node.add_child(body)


## Yksinkertainen talo: lattia, seinät (ovi edessä +z, ikkunoita), kulmapylväät ja katto. Mitat seinämoduuleissa (2 m).
func _house(wu: int, du: int, brick: bool) -> Node3D:
	var h := Node3D.new()
	var w := wu * 2.0
	var d := du * 2.0
	var style := "UnevenBrick" if brick else "Plaster"
	for ix in wu:
		for iz in du:
			var f := _piece("Floor_WoodDark")
			f.position = Vector3(-w * 0.5 + 1.0 + ix * 2.0, 0.0, -d * 0.5 + 1.0 + iz * 2.0)
			h.add_child(f)
	# seinät: (sivun suunta, pituus moduuleina, keskipiste, kierto)
	var door_i := rng.randi() % wu
	var sides := [
		{"n": wu, "o": Vector3(0, 0, d * 0.5), "ry": 0.0, "dx": Vector3(1, 0, 0), "front": true},
		{"n": wu, "o": Vector3(0, 0, -d * 0.5), "ry": PI, "dx": Vector3(-1, 0, 0), "front": false},
		{"n": du, "o": Vector3(w * 0.5, 0, 0), "ry": PI * 0.5, "dx": Vector3(0, 0, -1), "front": false},
		{"n": du, "o": Vector3(-w * 0.5, 0, 0), "ry": -PI * 0.5, "dx": Vector3(0, 0, 1), "front": false},
	]
	for s in sides:
		var cnt: int = s["n"]
		for i in cnt:
			var kind := "Straight"
			if s["front"] and i == door_i:
				kind = "Door_Flat"
			elif rng.randf() < 0.3:
				kind = "Window_Wide_Round"
			var wall := _piece("Wall_%s_%s" % [style, kind])
			var off := (float(i) - (cnt - 1) * 0.5) * 2.0
			wall.position = (s["o"] as Vector3) + (s["dx"] as Vector3) * off
			wall.rotation.y = s["ry"]
			h.add_child(wall)
			if not (s["front"] and i == door_i):
				var body := StaticBody3D.new()
				body.collision_layer = 1
				var cs := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(2.0, 3.1, 0.4)
				cs.shape = bx
				cs.position = Vector3(0, 1.55, -0.1)
				body.add_child(cs)
				wall.add_child(body)
	var corner := "Corner_Exterior_Brick" if brick else "Corner_Exterior_Wood"
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cp := _piece(corner)
			cp.position = Vector3(sx * w * 0.5, 0.0, sz * d * 0.5)
			h.add_child(cp)
	var roof_name := "Roof_RoundTiles_%dx%d" % [int(w), int(d)]
	if ResourceLoader.exists(VILLAGE + roof_name + ".gltf"):
		var roof := _piece(roof_name)
		roof.position = Vector3(0, 3.1, 0)
		h.add_child(roof)
		_roof_collider(roof, w + 1.0, d + 1.0)
	return h


## Katon törmäys (suorakulmainen likiarvo): kamera ei mene talon katon läpi.
func _roof_collider(roof: Node3D, w: float, d: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(w, 2.6, d)
	cs.shape = bx
	cs.position = Vector3(0, 1.2, 0)
	body.add_child(cs)
	roof.add_child(body)


func _fence(c: Vector2, radius: float) -> void:
	var n := int(radius * TAU / 2.0)
	for i in n:
		if i % 3 == 0:
			continue   # aukkoja kulkuväyliksi
		var a := TAU * float(i) / float(n)
		var p := Vector2(c.x + cos(a) * radius, c.y + sin(a) * radius)
		var g: Variant = ground_at(p.x, p.y)
		if g == null:
			continue
		var f := _piece("Prop_WoodenFence_Single")
		f.position = g
		f.rotation.y = -a + PI * 0.5
		add_child(f)
		_settle(f, 1.0)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(2.0, 1.2, 0.2)
		cs.shape = bx
		cs.position.y = 0.6
		body.add_child(cs)
		f.add_child(body)
