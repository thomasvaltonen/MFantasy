extends "res://debug/ruins_blockout.gd"
## Real dwarf stonework for the city block-out, built with the pieces and builders of the earlier mock-up.
## A node of this kind is placed and turned where a site stands; its builders work in the node's own space.
## Where the masonry meets the cave it is broken back around the rock, measured from the real cave shape.

var cave: CaveWorld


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
		var b: AABB = (node.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
		for i in mesh.mesh.get_surface_count():
			mesh.set_surface_override_material(i, _shaded(mesh.mesh.surface_get_material(i)))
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
