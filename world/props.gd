class_name Props
extends RefCounted
## Rekvisiittakirjasto: Dungeon-assets.fbx sisältää ~100 osaa yhdessä kohtauksessa.
## Jokainen osa on 100x skaalattu ja -90° X-kierretty, ja materiaalin tekstuuri (texture.png)
## pitää sitoa itse. Tämä luokka tuottaa valmiita, maahan keskitettyjä Node3D-osia.

const SOURCE := "res://assets/Dungeon-assets.fbx"
const PALETTE := "res://assets/texture.png"
## Rekvisiitan mittakaava goblinin (n. 1,1 m) maailmaan. Paketti on suunniteltu isommalle hahmolle.
const SCALE := 0.45

static var _src: Node
static var _mat: StandardMaterial3D


static func _ensure() -> void:
	if _src == null:
		_src = (load(SOURCE) as PackedScene).instantiate()
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load(PALETTE)
		_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
		_mat.roughness = 0.9


static func exists(prop_name: String) -> bool:
	_ensure()
	return _src.has_node(prop_name)


static func names() -> Array[String]:
	_ensure()
	var out: Array[String] = []
	for c in _src.get_children():
		if c is MeshInstance3D:
			out.append(c.name)
	return out


## Palauttaa Node3D:n, jonka origo on osan pohjan keskellä. extra_scale kertoo SCALE:n päälle.
static func make(prop_name: String, extra_scale: float = 1.0) -> Node3D:
	_ensure()
	var holder := Node3D.new()
	holder.name = prop_name
	var src := _src.get_node(prop_name) as MeshInstance3D
	var mi := MeshInstance3D.new()
	mi.mesh = src.mesh
	mi.material_override = _mat
	var s := 100.0 * SCALE * extra_scale
	mi.scale = Vector3.ONE * s
	mi.rotation_degrees = Vector3(-90, 0, 0)
	var bb := mi.mesh.get_aabb()
	var c := bb.get_center()
	mi.position = Vector3(-c.x * s, -bb.position.z * s, c.y * s)
	holder.add_child(mi)
	holder.set_meta("size", Vector3(bb.size.x, bb.size.z, bb.size.y) * s)  # leveys, korkeus, syvyys
	return holder


## Staattinen laatikkotörmäys osan mittojen mukaan.
static func add_box_collider(holder: Node3D, shrink: float = 0.9) -> StaticBody3D:
	var size: Vector3 = holder.get_meta("size")
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size * Vector3(shrink, 1.0, shrink)
	cs.shape = bs
	cs.position.y = size.y * 0.5
	body.add_child(cs)
	holder.add_child(body)
	return body


# --- Kokonaiset kohtaukset (patsaat yms.) -----------------------------------

static func _collect_bounds(n: Node, xf: Transform3D, boxes: Array) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		boxes.append(xf * (n as MeshInstance3D).get_aabb())
	for c in n.get_children():
		if c is Node3D:
			_collect_bounds(c, xf * (c as Node3D).transform, boxes)


## One tinted copy per source material and tint, kept for the session: a copy made per instance dies with it, and the renderer warns about the dead material.
static var _tint_cache: Dictionary = {}


static func _tinted(src: StandardMaterial3D, tint: Color) -> StandardMaterial3D:
	var key := [src, tint]
	if not _tint_cache.has(key):
		var cm: StandardMaterial3D = src.duplicate()
		cm.albedo_color = cm.albedo_color * tint
		_tint_cache[key] = cm
	return _tint_cache[key]


## Tuo GLB-kohtauksen, skaalaa sen annettuun korkeuteen (m) ja siirtää origon pohjan keskelle.
static func make_scene(path: String, target_height: float, tint: Color = Color.WHITE) -> Node3D:
	var inst: Node3D = (load(path) as PackedScene).instantiate()
	var boxes: Array = []
	_collect_bounds(inst, Transform3D.IDENTITY, boxes)
	var bb: AABB = boxes[0]
	for i in range(1, boxes.size()):
		bb = bb.merge(boxes[i])
	var s := target_height / maxf(bb.size.y, 0.0001)
	var holder := Node3D.new()
	holder.name = path.get_file().get_basename()
	inst.scale = Vector3.ONE * s
	var c := bb.get_center()
	inst.position = Vector3(-c.x * s, -bb.position.y * s, -c.z * s)
	holder.add_child(inst)
	holder.set_meta("size", bb.size * s)
	if tint != Color.WHITE:
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for si in m.mesh.get_surface_count():
				var src := m.mesh.surface_get_material(si)
				if src is StandardMaterial3D:
					m.set_surface_override_material(si, _tinted(src, tint))
	return holder
