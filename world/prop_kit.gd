class_name PropKit
extends RefCounted
## Rekvisiittakirjasto (data/props.json): valmiit mallit rooleittain. `make` palauttaa Node3D:n, jonka origo on mallin pohjan keskellä
## (Placement-testit olettavat tämän) ja joka on sovitettu tyylioppaan matta pintaan (`Stylize`).
## Puuttuvat roolit (`missing`) saavat väliaikaisen primitiivin (`placeholder`), joka on merkitty testattavaksi ja listattu raportoitavaksi.

static var _cache: Dictionary = {}


static func roles() -> Dictionary:
	return DataDB.props["roles"]


static func _scene(path: String) -> PackedScene:
	if not _cache.has(path):
		var ps := load(path) as PackedScene
		_cache[path] = ps
		_stylize_shared(ps)
	return _cache[path]


## Tyylioppaan matta pinta kerran mallin jaettuihin materiaaleihin (ei instanssikohtaisia kopioita).
static func _stylize_shared(ps: PackedScene) -> void:
	var tmp := ps.instantiate()
	for n in tmp.find_children("*", "MeshInstance3D", true, false):
		var mesh := (n as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as StandardMaterial3D
			if m != null:
				m.roughness = maxf(m.roughness, Stylize.MIN_ROUGHNESS)
				m.metallic = 0.0
				var c := m.albedo_color
				m.albedo_color = Color.from_hsv(c.h, c.s * Stylize.SATURATION, c.v, c.a)
	tmp.free()


static func _bounds(node: Node, xf: Transform3D, acc: Array) -> void:
	var t := xf
	if node is Node3D:
		t = xf * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var b: AABB = t * (node as MeshInstance3D).get_aabb()
		if acc.is_empty():
			acc.append(b)
		else:
			acc[0] = (acc[0] as AABB).merge(b)
	for c in node.get_children():
		_bounds(c, t, acc)


## size: mallin korkeus (mode "height") tai suurin vaakamitta (mode "width") metreinä. stretch venyttää (esim. pystyyn nostettu kivi).
static func make(role: String, rng: RandomNumberGenerator, size: float, mode: String = "height", stretch: Vector3 = Vector3.ONE) -> Node3D:
	var list: Array = roles()[role]
	var path := str(list[rng.randi() % list.size()])
	var model := _scene(path).instantiate() as Node3D
	var acc: Array = []
	_bounds(model, Transform3D.IDENTITY, acc)
	var holder := Node3D.new()
	holder.set_meta("prop_role", role)
	if acc.is_empty():
		return holder
	var bb: AABB = acc[0]
	var ref := bb.size.y if mode == "height" else maxf(bb.size.x, bb.size.z)
	var s := size / maxf(ref, 0.0001)
	var inner := Node3D.new()
	inner.add_child(model)
	model.position = Vector3(-bb.get_center().x, -bb.position.y, -bb.get_center().z)
	inner.scale = Vector3(s, s, s) * stretch
	holder.add_child(inner)
	holder.set_meta("radius", maxf(bb.size.x, bb.size.z) * s * 0.5 * maxf(stretch.x, stretch.z))
	holder.set_meta("height", bb.size.y * s * stretch.y)
	return holder


## Väliaikainen primitiivi puuttuvalle roolille (data/props.json -> missing); testi sallii vain nämä.
static func placeholder(mi: MeshInstance3D, role: String) -> MeshInstance3D:
	assert(DataDB.props["missing"].has(role), "tuntematon puuttuva rooli: " + role)
	mi.set_meta("placeholder", role)
	return mi
