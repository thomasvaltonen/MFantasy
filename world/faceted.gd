class_name Faceted
extends RefCounted
## Small flat-shaded meshes built in code for effects with real volume: lumps of rock or soil and tapering tubes (roots,
## silk), in the same faceted look as the rest of the world.


## A jagged lump about `radius` across.
static func rock(radius: float, rng: RandomNumberGenerator, squash := 1.0) -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var points: Array[Vector3] = []
	for v in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		var p: Vector3 = (v as Vector3).normalized() * radius * rng.randf_range(0.65, 1.3)
		points.append(Vector3(p.x, p.y * squash, p.z))
	var st := _begin()
	for f in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
			[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		for i in [f[0], f[2], f[1]]:   # Godot's front faces wind clockwise
			st.add_vertex(points[i])
	st.generate_normals()
	return st.commit()


## A tube along `path`, `radii[i]` thick at each point.
static func tube(path: PackedVector3Array, radii: PackedFloat32Array, sides := 5) -> ArrayMesh:
	var st := _begin()
	add_tube(st, path, radii, sides)
	st.generate_normals()
	return st.commit()


static func begin() -> SurfaceTool:
	return _begin()


static func add_tube(st: SurfaceTool, path: PackedVector3Array, radii: PackedFloat32Array, sides := 3) -> void:
	var rings: Array = []
	for i in path.size():
		var along := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(along)
		var ring := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			ring.append(path[i] + (side * cos(a) + up * sin(a)) * radii[i])
		rings.append(ring)
	for i in path.size() - 1:
		var a: PackedVector3Array = rings[i]
		var b: PackedVector3Array = rings[i + 1]
		for k in sides:
			var n := (k + 1) % sides
			for v in [a[k], b[k], a[n], a[n], b[k], b[n]]:
				st.add_vertex(v)


static func material(color: Color, glow := 0.12) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = color * glow   # a little of its own light, or it is lost on the cave floor
	return m


static func instance(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	return st
