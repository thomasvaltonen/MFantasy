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
var look: Dictionary = {}   # alueen tyylitelty kallioulkoasu (cave.look): luolakitin palat maalataan sillä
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
	if st.has("kit"):   # luolakitin huone: variaatio on kitin huonepala, kierto, sivuportin puoli ja ruukkujen määrä (kit ja kierto arvotaan samassa järjestyksessä kuin ennen)
		var kit := str((st["kit"] as Array)[rng.randi() % (st["kit"] as Array).size()])
		var rot := rng.randi() % 4
		return {"kit": kit, "rot": rot, "bars": rng.randi() % 2, "braziers": 1 + rng.randi() % 2, "brazier_side": rng.randi() % 2}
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
	if style == "cave":
		_ready_cave()
		return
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
	_cornice()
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
## Kivinen reunalista seinien yläreunassa: peittää kyläpalojen puiset yläpalkit (huoneet ovat kiveä, ei puuta).
func _cornice() -> void:
	var mat := mat_of("dark")
	var top := _height() - 0.22
	for side in [[Vector3(0, top, d * 0.5 - 0.2), Vector3(w, 0.45, 0.5)], [Vector3(0, top, -d * 0.5 + 0.2), Vector3(w, 0.45, 0.5)], [Vector3(w * 0.5 - 0.2, top, 0), Vector3(0.5, 0.45, d)], [Vector3(-w * 0.5 + 0.2, top, 0), Vector3(0.5, 0.45, d)]]:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = side[1]
		m.mesh = bm
		m.material_override = mat
		m.position = side[0]
		add_child(m)


func _build_ceiling() -> void:
	var kind: String = variant["ceiling"]
	var top := _height()
	if kind == "tiles" or kind == "ribs_tiles":
		var floors: Array = variant["floors"]
		for ix in int(w / 2.0):
			for iz in int(d / 2.0):
				var t := _piece(str(floors[_rng.randi() % floors.size()]))
				t.position = Vector3(-w * 0.5 + 1.0 + ix * 2.0, top + CEIL_PIECE_THICK, -d * 0.5 + 1.0 + iz * 2.0)
				t.rotation_degrees.x = 180.0
				add_child(t)
	if kind == "ribs" or kind == "ribs_tiles":
		var wood := mat_of("dark")
		var n := int(w / 2.0)
		for i in n:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.3, 0.3, d + 0.4)
			b.mesh = bm
			b.material_override = wood
			b.position = Vector3(-w * 0.5 + 1.0 + float(i) * 2.0, top - 0.15 + 0.01, 0)
			add_child(b)
		if kind == "ribs":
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
		var cm := MeshInstance3D.new()   # reunalista peittää seinäpalan puisen yläpalkin
		var cb := BoxMesh.new()
		cb.size = Vector3(0.5, 0.45, margin) if absf(_out.x) > 0.5 else Vector3(margin, 0.45, 0.5)
		cb.size = Vector3(margin, 0.45, 0.5) if absf(_out.x) > 0.5 else Vector3(0.5, 0.45, margin)
		cm.mesh = cb
		cm.material_override = mat_of("dark")
		cm.position = mid + _perp * sgn * 1.4 + Vector3(0, _height() - 0.22, 0)
		add_child(cm)
	# tunnelin suu: näkymättömät törmäyspalkit (aukko 2,8 x 3 m, kävelyreitti vaatii leveyttä) ja niiden päällä epäsäännöllinen kivikasa, joka
	# peittää sauman luolan ja huoneen välillä (ei suoria laatikkoreunoja); kiviä ja soraa myös oven edessä
	var at := _out * (_half_out + margin)
	for sgn in [-1.0, 1.0]:
		_frame_block(at + _perp * sgn * 2.3 + Vector3(0, 2.1, 0), 1.8, 4.2, 1.2)
	_frame_block(at + Vector3(0, 3.6, 0), 6.4, 1.2, 1.2)
	_collar_rocks(at)
	if ground.is_valid():
		var mouth := global_position + _out * (_half_out + margin + 1.6)
		var g: Vector3 = ground.call(mouth.x, mouth.z)
		if g.y != -INF:
			Seams.scatter(self, g, 3.6, 1.0, ground, seed_v + 11, "rock", 20)
			Seams.scatter(self, g, 2.6, 0.8, ground, seed_v + 12, "debris", 10)
			Seams.contact_shadow(self, to_local(g), 2.2, 0.5)


## Kehys kivistä: pielet ovat päällekkäin pinottuja kiviä, jotka lepäävät lattian todellisella korkeudella (ei leijuvia), ja holvi nojaa pieliin.
## Jokainen kivi menee edellisen sisään (porrasväli alle kiven korkeuden), joten pinossa ei ole rakoja eikä tukemattomia osia.
func _collar_rocks(at: Vector3) -> void:
	for sgn in [-1.0, 1.0]:
		for col in 2:
			var lat := 1.85 + float(col) * 0.75
			var base := _ground_local(at + _perp * sgn * lat)
			var h := -0.25
			var k := 0
			while h < 3.9:
				var wdt := _rng.randf_range(1.3, 1.7) - float(k) * 0.05
				var r := PropKit.make("rock", _rng, wdt, "width", Vector3(1.0, _rng.randf_range(0.8, 1.0), 1.0))
				_tint_rock(r)
				add_child(r)
				r.position = Vector3(at.x, 0, at.z) + _perp * sgn * (lat + _rng.randf_range(-0.12, 0.12)) + _out * _rng.randf_range(-0.2, 0.4) + Vector3(0, base + h, 0)
				r.rotation.y = _rng.randf() * TAU
				h += wdt * 0.55
				k += 1
	# holvi: kiviä pielten päällä, päällekkäin, korkeus pielten yläpäähän
	var tx := -2.5
	while tx <= 2.5:
		var wd := _rng.randf_range(1.2, 1.5)
		var rt := PropKit.make("rock", _rng, wd, "width", Vector3(1.0, 0.8, 1.0))
		_tint_rock(rt)
		add_child(rt)
		rt.position = Vector3(at.x, 0, at.z) + _perp * tx + _out * _rng.randf_range(-0.2, 0.3) + Vector3(0, _arch_y(at), 0)
		rt.rotation.y = _rng.randf() * TAU
		tx += wd * 0.6
	# sora lattialla pielten juurella
	for sgn2 in [-1.0, 1.0]:
		for i in 5:
			var pb := PropKit.make("pebble", _rng, _rng.randf_range(0.3, 0.7), "width")
			_tint_rock(pb)
			add_child(pb)
			var pp: Vector3 = at + _perp * sgn2 * _rng.randf_range(1.5, 3.2) + _out * _rng.randf_range(-0.8, 1.0)
			pb.position = Vector3(pp.x, _ground_local(pp), pp.z)
			pb.rotation.y = _rng.randf() * TAU


## Lattian paikallinen y-koordinaatti kohdassa p (huoneen koordinaatit); ilman ground-funktiota huoneen lattia.
func _ground_local(p: Vector3) -> float:
	if ground.is_valid():
		var wp := to_global(p)
		var g: Vector3 = ground.call(wp.x, wp.z)
		if g.y != -INF:
			return to_local(g).y
	return 0.0


## Holvin kivien korkeus: pielten yläpää (sama pino kuin pielissä).
func _arch_y(at: Vector3) -> float:
	var top := -INF
	for sgn in [-1.0, 1.0]:
		top = maxf(top, _ground_local(at + _perp * sgn * 1.85))
	return maxf(top, 0.0) + 3.3


## Luolan kallion väri kivelle (ei sammalta): kehyksen kivet sulautuvat ympäröivään luolaan.
func _tint_rock(n: Node3D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.38, 0.33, 0.30)
	m.roughness = 1.0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = m


## Näkymätön törmäyspalkki: leveys oven sivusuunnassa, korkeus, syvyys oven suunnassa.
func _frame_block(center: Vector3, across: float, height: float, depth: float) -> void:
	var m := Node3D.new()
	m.position = center
	add_child(m)
	_collider(m, Vector3(depth, height, across) if absf(_out.x) > 0.5 else Vector3(across, height, depth), Vector3.ZERO)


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


# --- Luolakitin huone (style "cave") ------------------------------------------------------------------
# Kenneyn luolastokitin palat (assets/Models/GLB format): huoneen kehä (room-small), kolme aukkoa tukitaan seinäpaloilla (template-wall, yksi ritiläportilla
# gate-metal-bars) ja oven puolella on avoin kaari (gate). Kallion materiaali on alueen tyylitelty luolashader (cave.look), joten huone sulautuu luolaan;
# kitin metalli- ja puuosat saavat tyylioppaan materiaalit (Stylize). Kattona ja kaiverruksena on SDF:n kallio. Keskellä arkku (Region), ympärillä aarteita.

const KIT := "res://assets/Models/GLB format/"
const GATE_CLEAR := 0.8   # kehyskivien siirto ulospäin portin takaa (F8 13:56:45, 16:06:14, 19:13:51)


func _kit(piece: String) -> Node3D:
	return (load(KIT + piece + ".glb") as PackedScene).instantiate() as Node3D


func _rockify(n: Node3D, mat: Material) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat


func _collide(n: Node3D) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).create_trimesh_collision()


func _ready_cave() -> void:
	_rng.seed = seed_v
	match door:
		"+x": _out = Vector3(1, 0, 0)
		"-x": _out = Vector3(-1, 0, 0)
		"+z": _out = Vector3(0, 0, 1)
		"-z": _out = Vector3(0, 0, -1)
	_perp = Vector3(-_out.z, 0, _out.x)
	_half_out = 6.0
	variant = pick_variant("cave", seed_v)
	_rng.randi()   # kitin ja kierron arvonta kuluttavat saman verran satunnaislukuja kuin ennen (muu sisustus ei muutu)
	_rng.randi()
	var rock: Material = CaveWorld.make_material({}, look)
	var room := _kit(str(variant["kit"]))
	room.position = Vector3(0, 0.03, 0)
	room.rotation.y = float(int(variant["rot"])) * PI * 0.5
	add_child(room)
	_rockify(room, rock)
	_collide(room)
	var dirs: Array = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]
	var barred := false
	var perp_seen := 0
	for d in dirs:
		var dv: Vector3 = d
		var yaw := atan2(dv.x, dv.z)
		if dv.is_equal_approx(_out):
			var gate := _kit("gate")
			gate.position = dv * 5.5
			gate.rotation.y = yaw
			add_child(gate)
			Stylize.apply(gate)
			_collide(gate)
		elif not barred and dv.dot(_out) == 0.0 and perp_seen == int(variant["bars"]):
			barred = true
			var bars := _kit("gate-metal-bars")
			bars.position = dv * 5.5
			bars.rotation.y = yaw
			add_child(bars)
			Stylize.apply(bars)
			_collide(bars)
		else:
			if dv.dot(_out) == 0.0:
				perp_seen += 1
			var wall := _kit("template-wall")
			wall.position = dv * 5.55
			wall.rotation.y = yaw
			add_child(wall)
			_rockify(wall, rock)
			_collide(wall)
	# tunnelin suun sauma: kivikasa ja irtokiviä (sama ratkaisu kuin muissa huoneissa)
	var margin := float(DataDB.rooms["margin"])
	var at := _out * (_half_out + margin)
	_collar_rocks(at + _out * GATE_CLEAR)   # kehyskivet portin ulkopuolelle: portti (1,4 m syvä, 4,4 m leveä) ei leikkaa niitä
	if ground.is_valid():
		var mouth := global_position + _out * (_half_out + margin + 1.6)
		var g: Vector3 = ground.call(mouth.x, mouth.z)
		if g.y != -INF:
			Seams.scatter(self, g, 3.2, 1.0, ground, seed_v + 11, "rock", 14)
	_cave_treasure()
	_cave_arms()
	var brazier_sides: Array = [-1.0, 1.0] if int(variant["braziers"]) >= 2 else [-1.0 if int(variant["brazier_side"]) == 0 else 1.0]
	for sx in brazier_sides:
		_brazier(_perp * float(sx) * 3.0 - _out * 2.6)
	call_deferred("_settle")


## Arkun ympärillä aarteita: harkkoja, kolikoita, kruunu ja pikari (Kenneyn/Quaterniuksen luolastoaarrepaketti, assets/props).
func _cave_treasure() -> void:
	for i in 3:
		var ang := 0.5 + float(i) * 2.1
		var ing := PropKit.make("ingots", _rng, 0.55, "width")
		ing.position = Vector3(cos(ang) * 1.5, 0.0, sin(ang) * 1.5)
		ing.rotation.y = _rng.randf() * TAU
		add_child(ing)
		ing.set_meta("grounded", true)
	for i in 9:
		var ca := _rng.randf() * TAU
		var cr := _rng.randf_range(1.2, 2.6)
		var coin := PropKit.make("coin", _rng, 0.2, "width")
		coin.position = Vector3(cos(ca) * cr, 0.0, sin(ca) * cr)
		coin.rotation.y = _rng.randf() * TAU
		add_child(coin)
		coin.set_meta("grounded", true)
	var crown := PropKit.make("crown", _rng, 0.45, "width")
	crown.position = Vector3(1.1, 0.0, -0.9)
	crown.rotation.y = 0.7
	add_child(crown)
	crown.set_meta("grounded", true)
	var cup := PropKit.make("chalice", _rng, 0.34, "height")
	cup.position = Vector3(-1.2, 0.0, -0.7)
	add_child(cup)
	cup.set_meta("grounded", true)


## Aarrekasan asevarusteet (KayKit-aseet): kaksi asetta makaa vaakasuorassa lattialla ja kilpi nojaa kasaa vasten. Oma satunnaislukugeneraattori, jotta muu huone ei muutu.
## Lattia on tasainen pisteen ympärillä (huoneen koordinaatit): epätasaiselle kohdalle ei sijoiteta (esine upottaisi tai leijuisi).
func _flat_at(p: Vector3) -> bool:
	var y0 := _ground_local(p)
	for k in 8:
		var d := Vector3(cos(TAU * float(k) / 8.0), 0, sin(TAU * float(k) / 8.0)) * 0.8
		if absf(_ground_local(p + d) - y0) > 0.1:
			return false
	return true


func _cave_arms() -> void:
	var arng := RandomNumberGenerator.new()
	arng.seed = seed_v + 77
	# paikka oven vastakkaisella sivulla: kolikot ja arkku ovat huoneen keskellä (säde enintään 2,6 m), soihtualustat ovat sivuilla oven puolella
	var spots: Array = [_perp * -3.2 + _out * -1.2, _perp * -3.2 + _out * 0.9]
	for i in 2:
		if not _flat_at(spots[i]):
			continue
		var w := PropKit.make("weapon" if i == 0 else "monster_weapon", arng, 0.8, "height")   # malli on pystyssä: korkeus = aseen pituus
		var lay := Node3D.new()
		add_child(lay)
		lay.name = "ArmsWeapon"
		lay.position = spots[i]
		lay.rotation.y = arng.randf_range(0.0, PI)
		w.rotation.x = -PI * 0.5   # pystyssä mallinnettu ase kaadetaan lattialle
		lay.add_child(w)
		var box: Array = []
		PropKit._bounds(w, Transform3D.IDENTITY, box)
		if not box.is_empty():
			w.position.y = -(box[0] as AABB).position.y   # pohja lattiaan
		lay.set_meta("grounded", true)
	if not _flat_at(_perp * 3.2 + _out * -0.8):
		return
	var sh := PropKit.make("shield", arng, 0.7, "height")   # kilpi makaa lattialla kupera puoli ylöspäin
	var holder := Node3D.new()
	add_child(holder)
	holder.name = "ArmsShield"
	holder.position = _perp * 3.2 + _out * -0.8
	holder.rotation.y = arng.randf_range(0.0, PI)
	sh.rotation.x = -PI * 0.5
	holder.add_child(sh)
	var sbox: Array = []
	PropKit._bounds(sh, Transform3D.IDENTITY, sbox)
	if not sbox.is_empty():
		sh.position.y = -(sbox[0] as AABB).position.y
	holder.set_meta("grounded", true)


func _brazier(local: Vector3) -> void:
	if Props.exists("Brazier"):
		var b := Props.make("Brazier", 1.0)
		b.position = local
		add_child(b)
		b.set_meta("grounded", true)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.28)
	l.light_energy = 1.8
	l.omni_range = 9.0
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.position = local + Vector3(0, 1.3, 0)
	l.add_to_group("light_sources")
	add_child(l)
