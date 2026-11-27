class_name TribeDress
extends RefCounted
## Heimopesän ilme: matelijoilla munaryppäät luukehässä, hämähäkeillä seitit ja munapussit. Koriste (ei törmäystä); kaikki sijoitetaan lattiapintaan.

static var _mats: Dictionary = {}


static func _mat(key: String, col: Color, alpha := 1.0, rough := 0.7) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(col.r, col.g, col.b, alpha)
		m.roughness = rough
		if alpha < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats[key] = m
	return _mats[key]


## Yksi ryväs: `kind` "reptile" (munat luiden keskellä) tai "spider" (munapussit ja seitit). `region` antaa lattian, `center` on kammion keskus (y = katon puoleinen vihje).
static func cluster(region: Node3D, holder: Node3D, kind: String, center: Vector3, rng: RandomNumberGenerator) -> void:
	if kind == "stone":
		_stones(region, holder, center, rng)
		return
	var egg := SphereMesh.new()
	egg.radius = 0.5
	egg.height = 1.0
	egg.radial_segments = 10
	egg.rings = 5
	var spider := kind == "spider"
	var mat := _mat("sac", Color(0.78, 0.76, 0.70)) if spider else _mat("egg", Color(0.66, 0.62, 0.46), 1.0, 0.45)
	for i in 7:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * 1.0
		var g: Vector3 = region.floor_near(center.x + cos(a) * rr, center.z + sin(a) * rr, center.y)
		if g.y == -INF:
			continue
		var s := rng.randf_range(0.28, 0.46)
		var mi := MeshInstance3D.new()
		mi.mesh = egg
		mi.material_override = mat
		mi.scale = Vector3(s, s * (1.0 if spider else 1.35), s)
		mi.position = g + Vector3(0, s * (0.35 if spider else 0.55), 0)
		mi.rotation = Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.25, 0.25))
		holder.add_child(mi)
	if spider:
		_webs(region, holder, center, rng)
		return
	for i in 7:   # luukehä pesän ympärillä
		var a := TAU * float(i) / 7.0 + rng.randf_range(-0.2, 0.2)
		var g: Vector3 = region.floor_near(center.x + cos(a) * 1.5, center.z + sin(a) * 1.5, center.y)
		if g.y == -INF or not region._flat_spot(g, 0.6, 0.12):
			continue   # luu vain tasaiseen kohtaan
		var b := PropKit.make("bone", rng, rng.randf_range(0.9, 1.2), "width")
		holder.add_child(b)
		b.position = g + Vector3(0, 0.06, 0)
		b.rotation.y = a


## Golemien heimo: seisovien kivien kehä, keskellä matala laatta ja pieniä kivikasoja ("siemenkivet").
static func _stones(region: Node3D, holder: Node3D, center: Vector3, rng: RandomNumberGenerator) -> void:
	for i in 7:
		var a := TAU * float(i) / 7.0 + rng.randf_range(-0.15, 0.15)
		var g: Vector3 = region.floor_near(center.x + cos(a) * 2.2, center.z + sin(a) * 2.2, center.y)
		if g.y == -INF or absf(g.y - center.y) > 1.8:
			continue
		var st := PropKit.make("rock", rng, rng.randf_range(0.55, 0.75), "width", Vector3(1.0, rng.randf_range(2.4, 3.2), 0.8))
		holder.add_child(st)
		var low := g.y
		for off in [Vector2(0.35, 0), Vector2(-0.35, 0), Vector2(0, 0.35), Vector2(0, -0.35)]:
			var q: Vector3 = region.floor_near(g.x + off.x, g.z + off.y, g.y + 1.0)
			if q.y != -INF:
				low = minf(low, q.y)
		st.set_meta("prop_role", "standing_stone")
		st.position = Vector3(g.x, low - 0.2, g.z)   # pystykivi on istutettu maahan: jalanjäljen alimman kohdan mukaan, ettei mikään reuna jää ilmaan
		st.rotation.y = a
	var mid: Vector3 = region.floor_near(center.x, center.z, center.y)
	if mid.y != -INF and region._flat_spot(mid, 0.7, 0.2):
		var slab := PropKit.make("rock", rng, 1.2, "width", Vector3(1.0, 0.3, 0.9))
		holder.add_child(slab)
		slab.position = mid
	for i in 3:
		var a := rng.randf() * TAU
		var g: Vector3 = region.floor_near(center.x + cos(a) * rng.randf_range(0.9, 1.7), center.z + sin(a) * rng.randf_range(0.9, 1.7), center.y)
		if g.y == -INF or not region._flat_spot(g, 0.4, 0.12):
			continue
		for k in 3:
			var p := PropKit.make("pebble", rng, 0.3 - k * 0.07, "width")
			holder.add_child(p)
			p.position = g + Vector3(0, k * 0.1, 0)


## Seitit: muutama pyöröverkko (säteet ja kehät) lattian rajassa pystytasossa, ohuet puoliläpinäkyvät säikeet.
static func _webs(region: Node3D, holder: Node3D, center: Vector3, rng: RandomNumberGenerator) -> void:
	var mat := _mat("web", Color(0.85, 0.85, 0.88), 0.32)
	var xf: Array[Transform3D] = []   # kaikki ryppään säikeet yhteen MultiMeshiin: yksi piirtokutsu
	for w in 4:
		var a := TAU * float(w) / 4.0 + rng.randf_range(-0.4, 0.4)
		var g: Vector3 = region.floor_near(center.x + cos(a) * rng.randf_range(1.8, 3.0), center.z + sin(a) * rng.randf_range(1.8, 3.0), center.y)
		if g.y == -INF:
			continue
		var rad := rng.randf_range(0.8, 1.3)
		var hub := g + Vector3(0, rad * 0.95, 0)
		var side := Vector3(-sin(a), 0, cos(a))   # verkon taso on kohtisuorassa kammion keskustaan päin
		var pts: Array = []
		for k in 9:
			var t := TAU * float(k) / 9.0 + rng.randf_range(-0.15, 0.15)
			pts.append((side * cos(t) + Vector3.UP * sin(t)) * rad * rng.randf_range(0.85, 1.1))
		for k in 9:
			_strand(xf, hub, hub + pts[k])
			for ring in [0.3, 0.55, 0.8]:
				_strand(xf, hub + pts[k] * ring, hub + pts[(k + 1) % 9] * ring)
		_strand(xf, hub + pts[2], hub + pts[2] * 1.7 + Vector3(0, 0.5, 0))   # kannatinsäie ylöspäin
	if xf.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _strand_shape()
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(node)


static var _strand_mesh: CylinderMesh


static func _strand_shape() -> CylinderMesh:
	if _strand_mesh == null:
		_strand_mesh = CylinderMesh.new()
		_strand_mesh.top_radius = 0.004
		_strand_mesh.bottom_radius = 0.004
		_strand_mesh.height = 1.0
		_strand_mesh.radial_segments = 3
		_strand_mesh.rings = 0
	return _strand_mesh


static func _strand(xf: Array[Transform3D], a: Vector3, b: Vector3) -> void:
	var d := b - a
	if d.length() < 0.02:
		return
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT).normalized()
	xf.append(Transform3D(Basis(x, y * d.length(), x.cross(y)), a + d * 0.5))
