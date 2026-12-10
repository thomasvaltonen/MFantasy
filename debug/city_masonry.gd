extends "res://debug/ruins_blockout.gd"
## Real dwarf stonework for the city block-out, built with the pieces and builders of the earlier mock-up.
## A node of this kind is placed and turned where a site stands; its builders work in the node's own space.
## Where the masonry meets the cave it is broken back around the rock, measured from the real cave shape.

var cave: CaveWorld

## The kit pieces come with 6 000 to 40 000 triangles and hundreds of them stand in view, so their shapes are taken
## from lighter copies (city_lite/make_lite.py) while the materials stay those of the originals.
const LITE := "res://debug/city_lite/dwarf_%s.glb"
static var _lite_meshes := {}


## The light shape of one mesh of a kit file, by node name ("" = the first).
static func _lite(id: String, part: String) -> Mesh:
	var key := id + "/" + part
	if not _lite_meshes.has(key):
		var scene := (load(LITE % id) as PackedScene).instantiate()
		for found in scene.find_children("*", "MeshInstance3D", true, false):
			if part == "" or found.name == part:
				_lite_meshes[key] = (found as MeshInstance3D).mesh
				break
		scene.free()
	return _lite_meshes[key]


func _kit_mesh(id: String, part := "") -> Array:
	var found: Array = super(id, part)
	return [_lite(id, part), found[1]]


func _ready() -> void:
	_noise.seed = 11
	_noise.frequency = 0.04


func _process(_delta: float) -> void:
	pass


func _unhandled_input(_event: InputEvent) -> void:
	pass


## Open space around a drawn point in metres (negative = inside the rock). Ground level and below is always built on.
func _room_at(p: Vector3) -> float:
	var world: Vector3 = global_transform * (p * Vector3(1.0, HEIGHT, 1.0))
	if world.y < 0.4:
		return 99.0
	return -cave.sdf.air(world)


## Same scale as in the mock-up: below 1 the stone is gone, up to about 1.45 it has come loose.
func _into_rock(p: Vector3, bare := false) -> float:
	if bare:
		return 99.0
	return 1.0 + (_room_at(p) - 0.2) * 0.5 + _noise.get_noise_3dv(p * 14.0) * 0.45


func _near_rock(at: Vector3, half: Vector3) -> bool:
	if _room_at(at) < 1.4:
		return true
	for i in 8:
		if _room_at(at + half * Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)) < 1.4:
			return true
	return false


## The mock-up measured models in world space, which only works at the origin; here the node is moved and turned.
func _model(id: String, at: Vector3, height: float, yaw := 0.0, solid := true) -> void:
	var node := (load(KIT % id) as PackedScene).instantiate() as Node3D
	add_child(node)
	var box := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := m as MeshInstance3D
		var full := mesh.mesh
		mesh.mesh = _lite(id, str(mesh.name))
		var b: AABB = (node.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, _shaded(full.surface_get_material(mini(i, full.get_surface_count() - 1))))
	var k := height / maxf(box.size.y, 0.01)
	var mid := box.get_center()
	node.scale = Vector3(k, k, k)
	node.rotation.y = yaw
	node.position = at - Basis(Vector3.UP, yaw) * Vector3(mid.x, box.position.y, mid.z) * k
	if height < 3.0:
		node.set_meta("floor", at.y)
	if solid:
		_collider(at + Vector3(0, height * 0.5, 0), Vector3(box.size.x * k * 0.8, height, box.size.z * k * 0.8), Basis(Vector3.UP, yaw).get_euler())


## A bracket is only kept where the wall it carries still stands, so none is left floating.
func _corbels(from: Vector3, to: Vector3, spacing := 2.2) -> void:
	var d := to - from
	var yaw := atan2(-d.z, d.x)
	var n := maxi(int(d.length() / spacing), 1)
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		if _room_at(p) < 2.0:
			continue
		_whole_box(p, Vector3(0.45, 0.35, 0.9), TRIM, false, yaw)
		_whole_box(p - Vector3(0, 0.34, 0), Vector3(0.38, 0.34, 0.55), TRIM, false, yaw)


## The gate over the chasm. Local +Z points back the way the player comes; the wall stands at z = 7 and the chasm
## spans z = 14 to 26.
func build_gate() -> void:
	_floor(-3.5, 3.5, 8.0, 32.0, 0.03)
	for x in [-3.3, 3.3]:
		_railing(Vector3(x, 0, 31.0), Vector3(x, 0, 9.0))
	for z in [15.0, 25.0]:
		_box(Vector3(0, -11.0, z), Vector3(5.0, 20.0, 1.6))
	_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -6.0, 20.0)), 8.4, 0.0, 5.0, 5.0)
	_pillar(Vector3(-3.2, 0, 31.4), 4.2, 1.0)
	_pillar(Vector3(3.2, 0, 31.4), 1.9, 1.0)
	_rubble(Vector3(3.9, 0, 30.4), 0.9, 9)
	_fire(Vector3(-2.2, 0, 29.8))
	# the gate: a high tower on one side, a broken stump on the other
	_door_wall_z(7.0, -16, 16, 14.0, 0.0, 7.0, 8.0, 0.0, 2.4)
	_box(Vector3(-5.5, 16.5, 7.0), Vector3(12, 5, 2.4))
	_clad(Vector3(-5.5, 14.0, 8.2), 12.0, 5.0)
	_box(Vector3(-5.5, 19.3, 7.0), Vector3(13, 0.7, 3.4), TRIM, false)
	_corbels(Vector3(-11.0, 18.7, 8.5), Vector3(0.0, 18.7, 8.5), 1.8)
	_stone(Vector3(-11.5, 0, 7.8), Vector3(7.0, 22.0, 5.0))
	_box(Vector3(-11.5, 22.4, 7.8), Vector3(8.2, 0.8, 6.2), TRIM, false)
	_corbels(Vector3(-14.5, 21.7, 10.5), Vector3(-8.5, 21.7, 10.5), 1.4)
	for y in [12.0, 17.0]:
		_window(Vector3(-11.5, y, 10.2), 0.0, 1.0, 2.4)
	_stone(Vector3(10.5, 0, 7.6), Vector3(5.0, 9.5, 4.2))
	_stub(Vector3(11.8, 9.5, 8.6), 4.0, 3.0)
	_rubble(Vector3(9.0, 9.4, 8.0), 1.6, 9)
	_stub(Vector3(5.5, 14.0, 7.0), 3.4, 0.0)
	_clad(Vector3(-2.0, 0, 8.2), 15.0, 13.0, 0.0, [[2.0, 7.0, 11.0]])
	_clad(Vector3(10.0, 0, 8.2), 9.0, 13.0)
	_clad(Vector3(0, 0, 5.8), 32.0, 13.0, PI, [[0.0, 7.0, 11.0]])
	_surround(Vector3(0, 0, 8.2), 7.0, 10.1)
	_surround(Vector3(0, 0, 5.8), 7.0, 10.1, PI)
	_banner(Vector3(-5.0, 17.5, 8.3), 0.0, 2.4, 7.0)
	_torch(Vector3(-5.2, 3.0, 8.6), 0.0)
	_torch(Vector3(5.2, 3.0, 8.6), 0.0)
	_model("guardian_statue", Vector3(-6.8, 0, 10.8), 8.5, 0.0)
	_fallen_statue(Vector3(7.4, 0, 10.2), 0.25)
	_lower()


## A height given as it should end up; the builders draw taller and _lower() presses the result down.
func _t(h: float) -> float:
	return h / HEIGHT


## A roofed building with masonry inside and out. `doors`: {"w"|"e"|"n"|"s": [offset from the middle of that side, width]}.
func _hall(x0: float, x1: float, z0: float, z1: float, height: float, doors: Dictionary, pointed := false) -> void:
	var h := _t(height)
	var head := _t(minf(height * 0.62, 5.6))
	_floor(x0, x1, z0, z1, 0.03)
	for side in ["w", "e", "n", "s"]:
		var along_z: bool = side == "w" or side == "e"
		var a := z0 if along_z else x0
		var b := z1 if along_z else x1
		var line: float = {"w": x0, "e": x1, "n": z0, "s": z1}[side]
		var mid := (a + b) * 0.5
		var gaps_out := []
		var gaps_in := []
		var out_yaw: float = {"s": 0.0, "n": PI, "e": PI * 0.5, "w": -PI * 0.5}[side]
		var flip: float = {"s": 1.0, "n": -1.0, "e": -1.0, "w": 1.0}[side]   # sign of the offset along the outer face
		if doors.has(side):
			var at: float = mid + doors[side][0]
			var w: float = doors[side][1]
			var spring := head - (w * 0.5 if pointed else w * 0.3)
			if along_z:
				_door_wall_x(line, a, b, h, at, w, spring, 0.0, 1.0, pointed)
			else:
				_door_wall_z(line, a, b, h, at, w, spring, 0.0, 1.0, pointed)
			gaps_out = [[(at - mid) * flip, w, head]]
			gaps_in = [[-(at - mid) * flip, w, head]]
			for face in [[0.55, out_yaw], [-0.55, out_yaw + PI]]:
				var o: Vector3 = Basis(Vector3.UP, out_yaw) * Vector3(0, 0, face[0])
				var p := Vector3(line, 0, at) if along_z else Vector3(at, 0, line)
				if not pointed:
					_surround(p + o, w, head, face[1])
		else:
			if along_z:
				_box(Vector3(line, h * 0.5, mid), Vector3(1.0, h, b - a))
			else:
				_box(Vector3(mid, h * 0.5, line), Vector3(b - a, h, 1.0))
		var base := Vector3(line, 0, mid) if along_z else Vector3(mid, 0, line)
		var out := Basis(Vector3.UP, out_yaw) * Vector3(0, 0, 0.5)
		_clad(base + out, b - a, h, out_yaw, gaps_out)
		_clad(base - out, b - a - 1.0, h, out_yaw + PI, gaps_in)
		# cornice and brackets outside
		_box(base + out + Vector3(0, h + 0.25, 0), Vector3(b - a + 1.4, 0.6, 1.0), TRIM, false, out_yaw)
		var run := Basis(Vector3.UP, out_yaw) * Vector3((b - a) * 0.5 - 0.6, 0, 0)
		_corbels(base + out * 1.5 - run + Vector3(0, h - 0.3, 0), base + out * 1.5 + run + Vector3(0, h - 0.3, 0), 2.2)
	_box(Vector3((x0 + x1) * 0.5, h + 0.55, (z0 + z1) * 0.5), Vector3(x1 - x0 + 1.0, 0.7, z1 - z0 + 1.0), STONE, false)
	var beams := maxi(int((x1 - x0) / 5.0), 1)
	for i in beams:
		var x := x0 + (i + 0.5) * (x1 - x0) / beams
		_box(Vector3(x, h - 0.15, (z0 + z1) * 0.5), Vector3(0.7, 0.7, z1 - z0 - 1.0), TRIM, false)


func build_courtyard() -> void:
	# a dry basin off the middle
	_piece("stone_bowl", "", Vector3(0, 0, 6.0), Vector3(6.0, _t(1.5), 6.0))
	_collider(Vector3(0, _t(0.75), 6.0), Vector3(4.4, _t(1.5), 4.4))
	_pillar(Vector3(0, 0.4, 6.0), _t(3.6), 1.1)
	for p in [[-15, -9, 6.0], [-13, 11, 4.5], [4, -13, 6.0], [9, 13, 6.0]]:
		_pillar(Vector3(p[0], 0, p[1]), _t(p[2]), 1.5)
	for p in [[-12, -2, 2.0], [11, -11, 3.5], [-3, 15, 1.4]]:
		_model("broken_stone_pillar", Vector3(p[0], 0, p[1]), _t(maxf(p[2], 1.8)), p[0] * 0.4)
	# what is left of the side buildings
	_stone(Vector3(-10.0, 0, 17.0), Vector3(1.8, _t(4.0), 6.0))
	_stub(Vector3(-14.5, 0, 19.0), _t(3.2), 0.0)
	_stub(Vector3(-10.0, _t(4.0), 15.5), 2.6, PI * 0.5)
	_stone(Vector3(3.0, 0, -18.0), Vector3(9.0, _t(5.0), 1.8))
	_stub(Vector3(-3.0, 0, -18.0), _t(3.0), 0.0)
	_window(Vector3(1.0, _t(2.2), -17.0), 0.0)
	_window(Vector3(5.0, _t(2.2), -17.0), 0.0)
	_banner(Vector3(3.0, _t(4.8), -17.0), 0.0, 1.6, 3.6)
	# three guardians on plinths, one of them down
	for z in [-3.5, 12.0]:
		var x: float = 16.0 + absf(z - 5.5) * 0.25
		_piece("stone_pedestal", "", Vector3(x, 0, z), Vector3(2.2, _t(1.2), 2.2))
		_collider(Vector3(x, _t(0.6), z), Vector3(2.0, _t(1.2), 2.0))
		_model("guardian_statue", Vector3(x, _t(1.2), z), _t(3.6), -PI * 0.5)
	_fallen_statue(Vector3(16.0, 0, 5.5), -PI * 0.5)
	_rubble(Vector3(-9.0, 0, 13.0), 1.6, 9)
	_rubble(Vector3(8.0, 0, -15.0), 1.2, 7)
	_lower()


func build_throne_hall() -> void:
	_hall(43.0, 69.0, -11.0, 11.0, 11.0, {"w": [0.0, 7.0], "e": [0.0, 3.5], "n": [-6.0, 3.0], "s": [6.0, 3.0]})
	for x in [49.0, 56.0, 63.0]:
		for z in [-6.0, 6.0]:
			_column(Vector3(x, 0, z), _t(11.0), 0.85)
	_floor(63.5, 68.5, -9.0, -2.5, _t(0.4), TRIM)
	_floor(64.5, 68.5, -8.0, -3.5, _t(0.8), TRIM)
	for x in [47.0, 54.0, 61.0]:
		_banner(Vector3(x, _t(9.0), -10.4), 0.0, 1.8, 5.5)
		_torch(Vector3(x + 3.0, _t(2.6), -10.4), 0.0)
	_model("guardian_statue", Vector3(46.0, 0, -8.6), _t(5.5), 0.0)
	_model("guardian_statue", Vector3(46.0, 0, 8.6), _t(5.5), PI)
	_rubble(Vector3(52.0, 0, 7.8), 1.0, 7)
	_lower()


## The seat itself, built along its own axis so that it can face down the hall.
func build_throne() -> void:
	_throne(Vector3(0, _t(0.8), 0))
	_lower()


func build_treasure_room() -> void:
	_hall(87.0, 100.0, -6.0, 6.0, 6.0, {"w": [0.0, 3.0], "n": [0.5, 3.0]})
	for z in [-3.5, 0.0, 3.5]:
		_model("stone_chest", Vector3(98.3, 0, z), 1.3, -PI * 0.5)
		_gold(Vector3(96.4, 0, z + 0.5), 45)
	_model("stone_pedestal", Vector3(93.0, 0, 4.4), 1.4)
	_model("stone_jar", Vector3(88.4, 0, 4.6), 1.5)
	_model("stone_urn", Vector3(98.6, 0, -4.8), 1.4)
	_torch(Vector3(99.4, _t(2.4), -1.8), -PI * 0.5)
	_lower()


## The one building in the pointed style.
func build_sanctuary() -> void:
	_hall(-11.0, 11.0, -61.0, -43.0, 12.0, {"s": [0.0, 5.0], "w": [0.0, 3.0], "e": [0.0, 3.0]}, true)
	_vault(Transform3D(Basis.IDENTITY, Vector3(0, 0, -52.0)), 20.8, _t(12.0) - 6.4, 17.0, true, 4)
	# one spire, seen from far off
	_stone(Vector3(-11.0, 0, -43.0), Vector3(4.0, _t(17.0), 4.0))
	_box(Vector3(-11.0, _t(17.0) + 0.4, -43.0), Vector3(5.2, 0.8, 5.2), TRIM, false)
	for y in [8.0, 14.0]:
		_window(Vector3(-11.0, y, -41.0), 0.0, 1.2, 2.6)
	for x in [-5.5, 5.5]:
		for z in [-48.0, -54.0]:
			_pillar(Vector3(x, 0, z), _t(8.0), 1.1)
	_floor(-2.5, 2.5, -59.5, -56.5, _t(0.5), TRIM)
	_piece("stone_altar", "", Vector3(0, _t(0.5), -58.0), Vector3(2.6, 1.4, 1.6))
	_collider(Vector3(0, _t(0.5) + 0.7, -58.0), Vector3(2.6, 1.4, 1.6))
	for x in [-6.5, 6.5]:
		_piece("stone_sarcophagus", "", Vector3(x, 0, -58.8), Vector3(3.0, 1.8, 1.6))
		_collider(Vector3(x, 0.9, -58.8), Vector3(3.0, 1.8, 1.6))
		_torch(Vector3(x, _t(2.6), -60.4), 0.0)
	_model("guardian_statue", Vector3(-3.6, 0, -41.4), _t(4.6), 0.0)
	_model("guardian_statue", Vector3(3.6, 0, -41.4), _t(4.6), 0.0)
	_lower()


func build_workshop() -> void:
	_hall(-14.0, 12.0, 43.0, 60.0, 7.5, {"n": [3.0, 6.0], "w": [0.0, 3.0], "e": [0.0, 3.0]})
	# the forge and its chimney
	_piece("stone_fire_pit", "", Vector3(6.5, 0, 54.5), Vector3(4.6, _t(1.3), 4.6))
	_collider(Vector3(6.5, _t(0.65), 54.5), Vector3(4.0, _t(1.3), 4.0))
	_stone(Vector3(6.5, _t(4.6), 54.5), Vector3(3.0, _t(2.9), 3.0), 0.0, false)
	_model("stone_workbench_anvil", Vector3(1.0, 0, 56.5), 1.6, 0.3)
	_model("stone_workbench_anvil", Vector3(-8.0, 0, 45.8), 1.6, 2.9)
	# half-made figures on their stands
	for x in [-11.0, -7.0, -3.0]:
		_piece("stone_pedestal", "", Vector3(x, 0, 56.8), Vector3(2.4, _t(0.5), 2.4))
		_collider(Vector3(x, _t(0.25), 56.8), Vector3(2.2, _t(0.5), 2.2))
	_model("guardian_statue", Vector3(-7.0, _t(0.5), 56.8), _t(3.0), PI)
	_stone(Vector3(-11.0, _t(0.5), 56.8), Vector3(1.4, _t(1.1), 1.2), 0.2)
	_stone(Vector3(-3.0, _t(0.5), 56.8), Vector3(1.5, _t(1.9), 1.3), -0.15)
	for p in [Vector3(10.6, 0, 45.0), Vector3(10.6, 0, 46.6), Vector3(9.2, 0, 44.6)]:
		_model("stone_barrel", p, 1.3, p.x)
	_torch(Vector3(-1.0, _t(2.6), 59.4), PI)
	_rubble(Vector3(-12.0, 0, 45.6), 1.0, 7)
	_lower()


## A bridge `length` long, running along local Z with its middle at the origin.
func build_bridge(length: float) -> void:
	_floor(-2.1, 2.1, -length * 0.5, length * 0.5, 0.05)
	for x in [-1.9, 1.9]:
		_railing(Vector3(x, 0, -length * 0.5 + 0.6), Vector3(x, 0, length * 0.5 - 0.6))
	_box(Vector3(0, -3.4, 0), Vector3(3.4, 5.4, 1.6))
	for z in [-3.0, 3.0]:
		_arch(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -4.0, z)), 4.4, 1.2, 3.4, 4.0)


## A carved panel in a stone frame, `width` along local X, facing local +Z.
func build_panel(width: float) -> void:
	_whole_box(Vector3(0, 2.1, 0), Vector3(width, 2.8, 0.35), CARVED, true, 0.0)
	for x in [-width * 0.5 - 0.3, width * 0.5 + 0.3]:
		_piece("ruined_pillar", "", Vector3(x, 0, 0), Vector3(0.7, 3.9, 0.7))
	_whole_box(Vector3(0, 3.9, 0), Vector3(width + 1.4, 0.5, 0.8), TRIM, false, 0.0)
	_whole_box(Vector3(0, 0.35, 0), Vector3(width + 0.4, 0.7, 0.7), TRIM, false, 0.0)


## One paving stone lying flat on the ground.
func pave(at: Vector3, size: Vector2, yaw: float) -> void:
	_piece("ruined_floor", "", Vector3(at.x, -0.22, at.z), Vector3(size.x, 0.25, size.y), yaw)


## A low kerb or a loose block of dressed stone.
func block(at: Vector3, size: Vector3, yaw: float) -> void:
	_piece("ruined_wall", "Plain", at, size, yaw)


## A support over a passage: two pillars and a lintel across local X; a broken one has lost a side and the lintel.
func build_support(half: float, broken: bool) -> void:
	_pillar(Vector3(-half, 0, 0), 4.4, 1.0)
	_pillar(Vector3(half, 0, 0), 1.8 if broken else 4.4, 1.0)
	if broken:
		_whole_box(Vector3(half - 0.5, 0.35, 2.0), Vector3(4.2, 0.7, 0.9), TRIM, true, 0.35)
	else:
		_whole_box(Vector3(0, 4.75, 0), Vector3(half * 2.0 + 1.4, 0.8, 1.1), TRIM, false, 0.0)
		_whole_box(Vector3(0, 4.2, 0), Vector3(half * 2.0 - 0.8, 0.35, 0.9), CARVED, false, 0.0)


func heap(at: Vector3, size: float, yaw: float) -> void:
	_piece("stone_rubble", "", at, Vector3(size, size * 0.45, size * 0.8), yaw)
