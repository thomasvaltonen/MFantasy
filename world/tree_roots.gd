class_name TreeRoots
extends RefCounted
## Use the lower surface of the model for physical roots. Trees of the same
## model share the shape resource and use the exact render transform.

static var _shapes: Dictionary[String, ConcavePolygonShape3D] = {}


static func attach(body: StaticBody3D, asset_id: String, tree_transform: Transform3D) -> void:
	if not _shapes.has(asset_id):
		var height := float(Outdoor.asset_defs()[asset_id].get("root_height", 0.0))
		var mesh := Outdoor._mesh_of(Outdoor.MESHY + asset_id + ".glb") if height > 0.0 else null
		_shapes[asset_id] = _make_shape(mesh, height) if mesh != null else null
	var shape := _shapes[asset_id]
	if shape == null:
		return
	var root_surface := CollisionShape3D.new()
	root_surface.name = "Roots"
	root_surface.shape = shape
	root_surface.transform = body.transform.affine_inverse() * tree_transform
	body.add_child(root_surface)


static func _make_shape(mesh: Mesh, top: float) -> ConcavePolygonShape3D:
	var cutoff := mesh.get_aabb().position.y + top
	var faces := mesh.get_faces()
	var roots := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		if minf(a.y, minf(b.y, c.y)) <= cutoff:
			roots.append_array([a, b, c])
	if roots.is_empty():
		return null
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(roots)
	return shape
