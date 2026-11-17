class_name TreasureRoom
extends Node3D
## Rakennettu aarrehuone: oma suljettu kohtaus modulaarisista paloista (lattia, seinät, katto, oviaukko, eteinen ja kehys).
## SDF kaivertaa sille huonetta isomman tyhjän tilan (`rooms`, reunus `data/rooms.json` -> margin), joten luolan pinta ei voi tulla
## seinien läpi, eikä luolashaderia näy huoneen sisällä. Luolatunneli päättyy oviaukon kehykseen, joka peittää sauman.
## Variaatiot syntyvät palojen yhdistelminä (`data/rooms.json`, `pick_variant`). Origo on huoneen lattian keskellä.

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


const CEIL_PIECE_THICK := 0.12

var variant: Dictionary = {}
var _out := Vector3.ZERO     # ovelle päin (yksikkövektori)
var _perp := Vector3.ZERO    # oven sivusuunta
var _half_out := 3.0         # huoneen puolikas oven suunnassa


func _piece(name_v: String) -> Node3D:
	return (load(VILLAGE + name_v + ".gltf") as PackedScene).instantiate() as Node3D


static func mat_of(name_v: String) -> StandardMaterial3D:
	var c: Array = DataDB.rooms["materials"][name_v]
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(float(c[0]), float(c[1]), float(c[2]))
	m.roughness = 1.0
	return m


## Palojen yhdistelmä siemenestä: lattia- ja seinäpalat (sekoitus), katto, pylväs- ja kehysmateriaali.
static func pick_variant(style_id: String, seed_value: int) -> Dictionary:
	var st: Dictionary = DataDB.rooms["styles"][style_id]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var v := {
		"floors": st["floors"],
		"wall": str((st["walls"] as Array)[rng.randi() % (st["walls"] as Array).size()]),
		"wall_mix": str((st["wall_mix"] as Array)[rng.randi() % (st["wall_mix"] as Array).size()]),
		"ceiling": str((st["ceilings"] as Array)[rng.randi() % (st["ceilings"] as Array).size()]),
		"pillar": str((st["pillars"] as Array)[rng.randi() % (st["pillars"] as Array).size()]),
		"frame": str((st["frames"] as Array)[rng.randi() % (st["frames"] as Array).size()]),
		"crates": rng.randi_range(0, 3),
	}
	return v


func _ready() -> void:
	add_to_group("treasure_rooms")
	_rng.seed = seed_v
	variant = pick_variant(style, seed_v)
	match door:
		"+x": _out = Vector3(1, 0, 0)
		"-x": _out = Vector3(-1, 0, 0)
		"+z": _out = Vector3(0, 0, 1)
		"-z": _out = Vector3(0, 0, -1)
	_perp = Vector3(-_out.z, 0, _out.x)
	_half_out = (w if door.ends_with("x") else d) * 0.5
	_build_floor()
	_build_walls()
	_build_ceiling()
	_build_vestibule()
	_build_pillars()
	var torch_spots: Array = [Vector3(-w * 0.5 + 0.35, 2.0, -d * 0.25), Vector3(w * 0.5 - 0.35, 2.0, d * 0.25), Vector3(-w * 0.5 + 0.35, 2.0, d * 0.25), Vector3(w * 0.5 - 0.35, 2.0, -d * 0.25)]
	for i in mini(torches, 4):
		_torch(torch_spots[i])
	call_deferred("_settle")
	for i in int(variant["crates"]):
		var cr := _piece("Prop_Crate")
		var sx := -1.0 if i % 2 == 0 else 1.0
		cr.position = Vector3(sx * (w * 0.5 - 0.9), 0.04, -d * 0.5 + 0.9 + float(i) * 0.9)
		cr.rotation.y = _rng.randf() * TAU
		cr.scale = Vector3.ONE * 0.8
		add_child(cr)
		cr.set_meta("grounded", true)


func _height() -> float:
	return float(DataDB.rooms["height"])


func _build_floor() -> void:
	var floors: Array = variant["floors"]
	for ix in int(w / 2.0):
		for iz in int(d / 2.0):
			var f := _piece(str(floors[_rng.randi() % floors.size()]))
			f.position = Vector3(-w * 0.5 + 1.0 + ix * 2.0, 0.04, -d * 0.5 + 1.0 + iz * 2.0)
			f.rotation.y = float(_rng.randi() % 4) * PI * 0.5
			add_child(f)


## Seinät sisäpinta huoneeseen päin; yksi moduuli oven puolella on oviaukko.
func _build_walls() -> void:
	var sides := [
		{"k": "+z", "n": int(w / 2.0), "o": Vector3(0, 0, d * 0.5), "ry": PI, "dx": Vector3(1, 0, 0)},
		{"k": "-z", "n": int(w / 2.0), "o": Vector3(0, 0, -d * 0.5), "ry": 0.0, "dx": Vector3(-1, 0, 0)},
		{"k": "+x", "n": int(d / 2.0), "o": Vector3(w * 0.5, 0, 0), "ry": -PI * 0.5, "dx": Vector3(0, 0, -1)},
		{"k": "-x", "n": int(d / 2.0), "o": Vector3(-w * 0.5, 0, 0), "ry": PI * 0.5, "dx": Vector3(0, 0, 1)},
	]
	for s in sides:
		var cnt: int = s["n"]
		for i in cnt:
			var is_door: bool = (s["k"] == door) and i == int(cnt / 2)
			var off := (float(i) - (cnt - 1) * 0.5) * 2.0
			var at: Vector3 = (s["o"] as Vector3) + (s["dx"] as Vector3) * off
			if is_door:
				_doorway(at, float(s["ry"]))
				continue
			var piece := str(variant["wall_mix"]) if _rng.randf() < float(DataDB.rooms["mix_chance"]) else str(variant["wall"])
			_wall(piece, at, float(s["ry"]))


func _wall(piece: String, at: Vector3, ry: float) -> void:
	var wall := _piece(piece)
	wall.position = at
	wall.rotation.y = ry
	add_child(wall)
	_collider(wall, Vector3(2.0, _height(), 0.4), Vector3(0, _height() * 0.5, -0.1))


## Katto: laattoja, palkkeja tai molempia. Katolla on törmäys, jotta kamera ei pääse sen yläpuolelle.
func _build_ceiling() -> void:
	var kind: String = variant["ceiling"]
	var top := _height()
	if kind == "tiles" or kind == "beams_tiles":
		var floors: Array = variant["floors"]
		for ix in int(w / 2.0):
			for iz in int(d / 2.0):
				var t := _piece(str(floors[_rng.randi() % floors.size()]))
				t.position = Vector3(-w * 0.5 + 1.0 + ix * 2.0, top + CEIL_PIECE_THICK, -d * 0.5 + 1.0 + iz * 2.0)
				t.rotation_degrees.x = 180.0
				add_child(t)
	if kind == "beams" or kind == "beams_tiles":
		var wood := mat_of("wood")
		var n := int(w / 2.0)
		for i in n:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.3, 0.3, d + 0.4)
			b.mesh = bm
			b.material_override = wood
			b.position = Vector3(-w * 0.5 + 1.0 + float(i) * 2.0, top - 0.15 + 0.01, 0)
			add_child(b)
		if kind == "beams":
			var slab := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(w + 0.8, 0.2, d + 0.8)
			slab.mesh = sm
			slab.material_override = wood
			slab.position = Vector3(0, top + 0.1, 0)
			add_child(slab)
	var cap := Node3D.new()
	cap.position = Vector3(0, top + 0.1, 0)
	add_child(cap)
	_collider(cap, Vector3(w + 0.8, 0.3, d + 0.8), Vector3.ZERO)


## Eteinen oven ulkopuolella (lattia, sivuseinät, katto) ja oviaukon kehys tunnelin suulla: kehys peittää tunnelin ja huoneen välisen sauman.
func _build_vestibule() -> void:
	var margin := float(DataDB.rooms["margin"])
	var mid := _out * (_half_out + margin * 0.5)
	var floors: Array = variant["floors"]
	var fl := _piece(str(floors[0]))
	fl.position = mid + Vector3(0, 0.04, 0)
	add_child(fl)
	var ceil_t := _piece(str(floors[0]))
	ceil_t.position = mid + Vector3(0, _height() + CEIL_PIECE_THICK, 0)
	ceil_t.rotation_degrees.x = 180.0
	add_child(ceil_t)
	var cap := Node3D.new()
	cap.position = mid + Vector3(0, _height() + 0.1, 0)
	add_child(cap)
	_collider(cap, Vector3(3.6, 0.3, margin), Vector3.ZERO) if absf(_out.z) > 0.5 else _collider(cap, Vector3(margin, 0.3, 3.6), Vector3.ZERO)
	for sgn in [-1.0, 1.0]:
		var f: Vector3 = -_perp * sgn
		_wall(str(variant["wall"]), mid + _perp * sgn * 1.5, atan2(f.x, f.z))
	# kehys tunnelin suulla: kaksi pielta ja päällyspalkki, aukko 2,8 x 3 m (kävelyreitti vaatii leveyttä), ulkomitat peittävät tunnelin reiän (säde 1,8 m)
	var frame_mat := mat_of(str(variant["frame"]))
	var at := _out * (_half_out + margin)
	for sgn in [-1.0, 1.0]:
		_frame_block(at + _perp * sgn * 2.3 + Vector3(0, 2.1, 0), 1.8, 4.2, 1.2, frame_mat)
	_frame_block(at + Vector3(0, 3.6, 0), 6.4, 1.2, 1.2, frame_mat)


## Kehyksen palkki: leveys oven sivusuunnassa, korkeus, syvyys oven suunnassa.
func _frame_block(center: Vector3, across: float, height: float, depth: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(depth, height, across) if absf(_out.x) > 0.5 else Vector3(across, height, depth)
	m.mesh = bm
	m.material_override = mat
	m.position = center
	add_child(m)
	_collider(m, bm.size, Vector3.ZERO)


func _build_pillars() -> void:
	var mat := mat_of(str(variant["pillar"]))
	var spots: Array = [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]
	for i in mini(pillars, 4):
		var sp: Vector2 = spots[i]
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.32
		cm.bottom_radius = 0.4
		cm.height = _height()
		col.mesh = cm
		col.material_override = mat
		col.position = Vector3(sp.x * (w * 0.5 - 1.1), _height() * 0.5, sp.y * (d * 0.5 - 1.1))
		add_child(col)
		col.set_meta("grounded", true)
		_collider(col, Vector3(0.8, _height(), 0.8), Vector3.ZERO)


## Lattialla seisovat osat (pylväät, laatikot) asetetaan lattian todelliseen korkeuteen.
func _settle() -> void:
	if not ground.is_valid():
		return
	for n in get_children():
		var node := n as Node3D
		if node == null or not node.has_meta("grounded"):
			continue
		Placement.settle_node(node, ground, 0.8)


## Ovi-aukko: 2 m leveä aukko (kulkee navigoinnissa ja pelaajalle), pielet ja päällyspalkki.
func _doorway(pos: Vector3, ry: float) -> void:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = ry
	add_child(holder)
	var stone := mat_of(str(variant["frame"]))
	for sx in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.35, _height(), 0.5)
		post.mesh = bm
		post.material_override = stone
		post.position = Vector3(sx * 1.17, _height() * 0.5, 0.0)
		holder.add_child(post)
		_collider(post, bm.size, Vector3.ZERO)
	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(2.7, 0.7, 0.5)
	lintel.mesh = lm
	lintel.material_override = stone
	lintel.position = Vector3(0, _height() - 0.35, 0)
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
