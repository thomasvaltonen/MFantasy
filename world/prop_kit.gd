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
static func make(role: String, rng: RandomNumberGenerator, size: float, mode: String = "height", stretch: Vector3 = Vector3.ONE, mat: Material = null) -> Node3D:
	if role in DataDB.props["procedural"]:
		return procedural(role, rng, size, mat)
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


# --- Proseduraaliset roolit (tyylioppaan matta pinta, palettiväri, ei erillisiä malleja) ---------------------------------

static var _tex_cache: Dictionary = {}


static func _matte(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 1.0
	return m


static func _wrap(node: Node3D, radius: float, height: float) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(node)
	holder.set_meta("radius", radius)
	holder.set_meta("height", height)
	return holder


## Pohjaorigoinen proseduraalinen osa. size = korkeus (cocoon, egg, flame, ember) tai halkaisija (web_mat, ash). mat = valinnainen pääpinta
## (pesä käyttää omaa hehkumateriaaliaan, jolloin sen pulssi näkyy osassa).
static func procedural(role: String, rng: RandomNumberGenerator, size: float, mat: Material = null) -> Node3D:
	var holder := Node3D.new()
	holder.set_meta("prop_role", role)
	match role:
		"cocoon":
			# pitkänomainen silkkikotelo: kapseli ja kaksi tummempaa sidenauhaa
			var body := MeshInstance3D.new()
			var cm := CapsuleMesh.new()
			cm.height = size
			cm.radius = size * 0.24
			body.mesh = cm
			body.material_override = mat if mat != null else _matte(Color(0.74, 0.73, 0.68))
			body.position.y = size * 0.5
			holder.add_child(body)
			for k in 2:
				var band := MeshInstance3D.new()
				var tm := TorusMesh.new()
				tm.inner_radius = size * 0.235
				tm.outer_radius = size * 0.265
				band.mesh = tm
				band.material_override = _matte(Color(0.52, 0.5, 0.46))
				band.position.y = size * (0.35 + 0.3 * float(k))
				holder.add_child(band)
			holder.set_meta("radius", size * 0.26)
			holder.set_meta("height", size)
		"egg":
			var body2 := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = size * 0.35
			sm.height = size * 0.7
			body2.mesh = sm
			body2.scale = Vector3(1.0, 1.4, 1.0)
			body2.material_override = mat if mat != null else _matte(Color(0.82, 0.78, 0.66))
			body2.position.y = size * 0.5
			holder.add_child(body2)
			holder.set_meta("radius", size * 0.35)
			holder.set_meta("height", size)
		"ember":
			# hiillos: muutama matala hehkuva kyhmy
			var glow := mat if mat != null else _ember_mat()
			for k in 3:
				var e := MeshInstance3D.new()
				var es := SphereMesh.new()
				es.radius = size * rng.randf_range(0.22, 0.34)
				es.height = es.radius * 1.3
				e.mesh = es
				e.material_override = glow
				e.position = Vector3(rng.randf_range(-0.5, 0.5) * size, es.height * 0.5, rng.randf_range(-0.5, 0.5) * size)
				holder.add_child(e)
			holder.set_meta("radius", size * 0.6)
			holder.set_meta("height", size * 0.4)
		"flame":
			# liekki: hiukkasvirta ja kapea hehkukartio
			var cone := MeshInstance3D.new()
			var cy := CylinderMesh.new()
			cy.top_radius = 0.0
			cy.bottom_radius = size * 0.28
			cy.height = size * 0.8
			cy.radial_segments = 6
			cone.mesh = cy
			cone.material_override = mat if mat != null else _ember_mat()
			cone.position.y = size * 0.4
			holder.add_child(cone)
			var ps := CPUParticles3D.new()
			ps.amount = 14
			ps.lifetime = 0.9
			ps.direction = Vector3.UP
			ps.spread = 12.0
			ps.initial_velocity_min = size * 0.4
			ps.initial_velocity_max = size * 0.9
			ps.gravity = Vector3(0, size * 0.2, 0)
			ps.scale_amount_min = 0.06
			ps.scale_amount_max = 0.14
			var pm := SphereMesh.new()
			pm.radius = 0.5
			pm.height = 1.0
			pm.radial_segments = 6
			pm.rings = 3
			ps.mesh = pm
			ps.material_override = _ember_mat()
			ps.position.y = size * 0.1
			holder.add_child(ps)
			holder.set_meta("radius", size * 0.3)
			holder.set_meta("height", size)
		"ash":
			holder.add_child(_decal("ash", size, Color(0.04, 0.035, 0.03), 0.8))
			holder.set_meta("radius", size * 0.5)
			holder.set_meta("height", 0.03)
		"footprint":
			holder.add_child(_decal("foot", size, Color(0.08, 0.06, 0.05), 0.75))
			holder.set_meta("radius", size * 0.5)
			holder.set_meta("height", 0.03)
		"web_sheet":
			# pystysuora seittilevy: pohja lattiassa, korkeus 1,3 x leveys (size = leveys)
			var sh := _decal("web", size, Color(0.92, 0.92, 0.88), 0.5)
			sh.rotation.x = PI * 0.5
			sh.scale = Vector3(1.0, 1.0, 1.3)
			sh.position.y = size * 0.65
			holder.add_child(sh)
			holder.set_meta("radius", size * 0.5)
			holder.set_meta("height", size * 1.3)
		"web_mat":
			holder.add_child(_decal("web", size, Color(0.92, 0.92, 0.88), 0.6))
			holder.set_meta("radius", size * 0.5)
			holder.set_meta("height", 0.03)
	return holder


static func _ember_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.45, 0.15)
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.15)
	m.emission_energy_multiplier = 2.0
	return m


## Litteä läpikuultava levy proseduraalisella kuviolla (tuhka: pehmeä läiskä; seitti: säteet ja renkaat).
static func _decal(kind: String, size: float, col: Color, alpha: float) -> MeshInstance3D:
	if not _tex_cache.has(kind):
		var n := 128
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var u := (float(x) + 0.5) / float(n) * 2.0 - 1.0
				var v := (float(y) + 0.5) / float(n) * 2.0 - 1.0
				var r := sqrt(u * u + v * v)
				var a := 0.0
				if kind == "ash":
					a = clampf(1.0 - r, 0.0, 1.0)
					a = a * a * (3.0 - 2.0 * a)
				elif kind == "foot":
					# kaksi soikeaa painaumaa (kärki ja kanta)
					var e1 := (u * u) / 0.12 + ((v + 0.45) * (v + 0.45)) / 0.06
					var e2 := (u * u) / 0.2 + ((v - 0.3) * (v - 0.3)) / 0.18
					a = 1.0 if minf(e1, e2) < 1.0 else 0.0
				elif r < 1.0:
					var ang := atan2(v, u)
					var spoke := 1.0 - clampf(absf(sin(ang * 4.0)) * 9.0, 0.0, 1.0)   # 8 sädettä
					var ring := 1.0 - clampf(absf(sin(r * 14.0)) * 7.0, 0.0, 1.0)
					a = clampf(maxf(spoke, ring * 0.8), 0.0, 1.0) * clampf((1.0 - r) * 3.0, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_tex_cache[kind] = ImageTexture.create_from_image(img)
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	m.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(col.r, col.g, col.b, alpha)
	mat.albedo_texture = _tex_cache[kind]
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = 0.02
	return m
