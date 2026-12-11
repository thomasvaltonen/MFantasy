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
	var holder := PropHolder.new()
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
	var lod := LodUtil.ranges_for(maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) * s)
	LodUtil.apply(inner, lod.x, lod.y)   # etäisyystasot (kolmiobudjetti)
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


## The cemetery kit is painted for a lamplit crypt and reads bright violet under the open sky: give it field stone.
const WEATHERED := ["gravestone", "grave_slab", "grave_statue", "crypt_column"]


static func weather(node: Node3D, role: String) -> void:
	if not role in WEATHERED:
		return
	var stone := _matte(Color(0.43, 0.42, 0.38))
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = stone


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


## Kotelon pinnan piste suuntaan `d` (yksikkövektori): ellipsoidi, jota kohina möykyttää. Pohja ei mene maan alle.
static func _cocoon_point(noise: FastNoiseLite, d: Vector3, a: float, b: float) -> Vector3:
	var f := 0.9 + 0.14 * noise.get_noise_3dv(d * 1.7) + 0.05 * noise.get_noise_3dv(d * 5.0 + Vector3(7, 3, 1))   # pysyy vanhan koon sisällä
	return Vector3(d.x * a * f, maxf(b + d.y * b * f, 0.0), d.z * a * f)


static func _cocoon_body(noise: FastNoiseLite, a: float, b: float) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 18
	sphere.rings = 11
	var arrays := sphere.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)   # tasapinnat: sama särmikäs tyyli kuin muualla
	for i in indices:
		st.add_vertex(_cocoon_point(noise, verts[i].normalized(), a, b))
	st.generate_normals()
	return st.commit()


## Ohuet juosteet: spiraalit pinnan päällä, kukin oman kallistuksensa mukaan.
static func _cocoon_strands(noise: FastNoiseLite, rng: RandomNumberGenerator, a: float, b: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 11:
		var y0 := rng.randf_range(-0.9, 0.5)
		var rise := rng.randf_range(0.15, 0.55) * (1.0 if rng.randf() < 0.5 else -1.0)
		var start := rng.randf() * TAU
		var sweep := rng.randf_range(0.7, 1.4) * TAU
		var width := b * rng.randf_range(0.012, 0.028)
		var prev: Array = []
		for j in 33:
			var t := float(j) / 32.0
			var y := clampf(y0 + rise * t, -0.93, 0.93)
			var r := sqrt(1.0 - y * y)
			var ang := start + sweep * t
			var p := _cocoon_point(noise, Vector3(cos(ang) * r, y, sin(ang) * r), a, b)
			var out := (p - Vector3(0, b, 0)).normalized() * b * 0.014
			var half := Vector3(0, width * sin(PI * clampf(t, 0.04, 0.96)), 0)
			var cur := [p + out - half, p + out + half]
			if not prev.is_empty():
				for v in [prev[0], prev[1], cur[1], prev[0], cur[1], cur[0]]:
					st.add_vertex(v)
			prev = cur
	st.generate_normals()
	return st.commit()


## Pohjaorigoinen proseduraalinen osa. size = korkeus (cocoon, egg, flame, ember) tai halkaisija (web_mat, ash). mat = valinnainen pääpinta
## (pesä käyttää omaa hehkumateriaaliaan, jolloin sen pulssi näkyy osassa).
static func procedural(role: String, rng: RandomNumberGenerator, size: float, mat: Material = null) -> Node3D:
	var holder := PropHolder.new()
	holder.set_meta("prop_role", role)
	match role:
		"shrine_lamp":
			# a stone post carrying an open iron lantern; unlit until someone strikes a spark in it
			var stone := mat if mat != null else _matte(Color(0.45, 0.44, 0.4))
			var iron := _matte(Color(0.12, 0.12, 0.13))
			var parts := [[0.26, 0.3, 0.07, 6, stone], [0.12, 0.17, 0.64, 6, stone], [0.27, 0.23, 0.05, 4, stone]]
			var y := 0.0
			for part in parts:
				var h := size * float(part[2])
				var post := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius = float(part[0])
				cyl.bottom_radius = float(part[1])
				cyl.height = h
				cyl.radial_segments = int(part[3])
				cyl.rings = 0
				post.mesh = cyl
				post.material_override = part[4]
				post.position.y = y + h * 0.5
				holder.add_child(post)
				y += h
			for k in 4:
				var bar := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.04, size * 0.14, 0.04)
				bar.mesh = box
				bar.material_override = iron
				bar.position = Vector3(0.17 if k % 2 else -0.17, y + size * 0.07, 0.17 if k < 2 else -0.17)
				holder.add_child(bar)
			var cap := MeshInstance3D.new()
			var roof := CylinderMesh.new()
			roof.top_radius = 0.0
			roof.bottom_radius = 0.31
			roof.height = size * 0.1
			roof.radial_segments = 4
			roof.rings = 0
			cap.mesh = roof
			cap.material_override = iron
			cap.position.y = y + size * 0.19
			cap.rotation.y = PI * 0.25
			holder.add_child(cap)
			holder.set_meta("radius", 0.3)
			holder.set_meta("height", size)
		"cocoon":
			# silkkikotelo: epätasainen, särmikäs muna ja pintaa myötäilevät seitinjuosteet
			var a := size * 0.27
			var b := size * 0.5
			var noise := FastNoiseLite.new()
			noise.seed = rng.randi()
			noise.frequency = 0.9
			var body := MeshInstance3D.new()
			body.mesh = _cocoon_body(noise, a, b)
			body.material_override = mat if mat != null else _matte(Color(0.64, 0.62, 0.5))
			holder.add_child(body)
			var strands := MeshInstance3D.new()
			strands.mesh = _cocoon_strands(noise, rng, a, b)
			var strand_m := _matte(Color(0.78, 0.77, 0.7))
			strand_m.cull_mode = BaseMaterial3D.CULL_DISABLED
			strands.material_override = strand_m
			holder.add_child(strands)
			holder.set_meta("radius", a)
			holder.set_meta("height", size)
		"egg":
			var egg_noise := FastNoiseLite.new()
			egg_noise.seed = rng.randi()
			egg_noise.frequency = 0.6
			var body2 := MeshInstance3D.new()
			body2.mesh = _cocoon_body(egg_noise, size * 0.35, size * 0.5)
			body2.material_override = mat if mat != null else _matte(Color(0.55, 0.52, 0.42))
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
		"hide_shelter":
			# alkeellinen vinosuoja: kaksi ristikkäistä keppiä ja niiden päälle viritetty nahka (ei valmista telttaa)
			var w := size
			var hm := _matte(Color(0.33, 0.25, 0.18))
			var skin := MeshInstance3D.new()
			var pr := PrismMesh.new()
			pr.size = Vector3(w, w * 0.55, w * 0.7)
			skin.mesh = pr
			skin.material_override = hm
			skin.position.y = w * 0.275
			skin.scale = Vector3(1.0, 1.0, 1.0)
			holder.add_child(skin)
			for sx in [-1.0, 1.0]:
				var pole := MeshInstance3D.new()
				var pc := CylinderMesh.new()
				pc.top_radius = 0.025
				pc.bottom_radius = 0.045
				pc.height = w * 0.95
				pole.mesh = pc
				pole.material_override = _matte(Color(0.24, 0.17, 0.11))
				pole.position = Vector3(sx * w * 0.22, w * 0.5, 0.0)
				pole.rotation = Vector3(0.0, 0.0, -sx * 0.5)
				holder.add_child(pole)
			holder.set_meta("radius", w * 0.5)
			holder.set_meta("height", w * 0.55)
		"straw_pile":
			# olkikasa: matalia, epäsäännöllisiä kasoja (kartiomaisia, ei skaalattuja palloja) ja muutama irtonainen korsi
			var sm2 := _matte(Color(0.46, 0.37, 0.2))
			for k in 4:
				var blob := MeshInstance3D.new()
				var bc := CylinderMesh.new()
				var hh := size * rng.randf_range(0.14, 0.22)
				bc.height = hh
				bc.bottom_radius = size * rng.randf_range(0.22, 0.34)
				bc.top_radius = bc.bottom_radius * rng.randf_range(0.25, 0.5)
				bc.radial_segments = 7
				bc.rings = 1
				blob.mesh = bc
				blob.material_override = sm2
				blob.position = Vector3(rng.randf_range(-0.28, 0.28) * size, hh * 0.5, rng.randf_range(-0.2, 0.2) * size)
				blob.rotation.y = rng.randf() * TAU
				holder.add_child(blob)
			holder.set_meta("radius", size * 0.45)
			holder.set_meta("height", size * 0.22)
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


## Kyhmyinen pitkänomainen kääre: pyörähdyspinta, jonka säde vaihtelee (ei kapselia).
static func _lumpy_mesh(size: float, rng: RandomNumberGenerator) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 14
	var segs := 12
	var ph1 := rng.randf() * TAU
	var ph2 := rng.randf() * TAU
	var tilt := rng.randf_range(-0.12, 0.12) * size
	var grid: Array = []
	for i in rings + 1:
		var t := float(i) / float(rings)
		var base := pow(sin(PI * clampf(t * 0.92 + 0.04, 0.0, 1.0)), 0.65)
		var row: Array = []
		for j in segs:
			var a := TAU * float(j) / float(segs)
			var lump := 1.0 + 0.14 * sin(a * 3.0 + t * 7.0 + ph1) + 0.10 * sin(a * 2.0 - t * 11.0 + ph2)
			var r := size * 0.24 * base * lump
			row.append(Vector3(cos(a) * r + tilt * t * (1.0 - t), size * t, sin(a) * r))
		grid.append(row)
	for i in rings:
		for j in segs:
			var j2 := (j + 1) % segs
			var p00: Vector3 = grid[i][j]
			var p01: Vector3 = grid[i][j2]
			var p10: Vector3 = grid[i + 1][j]
			var p11: Vector3 = grid[i + 1][j2]
			for v in [p00, p10, p01, p01, p10, p11]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## Ohut putki pisteiden läpi (säikeet ja langat).
static func _tube_mesh(pts: Array, radius: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 4
	var rings: Array = []
	var n := pts.size()
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var ref := Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT
		var u := t.cross(ref).normalized()
		var w := t.cross(u).normalized()
		var ring: Array = []
		for k in sides:
			var ang := TAU * float(k) / float(sides)
			ring.append((pts[i] as Vector3) + (u * cos(ang) + w * sin(ang)) * radius)
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			for v in [rings[i][k], rings[i + 1][k], rings[i][k2], rings[i][k2], rings[i + 1][k], rings[i + 1][k2]]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


static func _ember_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.45, 0.15)
	m.roughness = 1.0
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.15)
	m.emission_energy_multiplier = 2.0
	return m


## Epäsäännöllinen kehäseitti: säteet epätasaisin välein, kehälangat kaareutuvat säteiden välissä sisäänpäin ja niiden väli kasvaa ulospäin,
## osa kehälangoista puuttuu (ei puhdasta ympyrää eikä kuviota, joka toistuu).
static func _web_alpha(u: float, v: float, n: int) -> float:
	var r := sqrt(u * u + v * v)
	var ang := fposmod(atan2(v, u), TAU)
	var spokes := [0.0, 0.52, 1.19, 1.71, 2.42, 2.95, 3.58, 4.1, 4.77, 5.4, 5.86]
	var px := 2.0 / float(n)   # yhden pikselin leveys
	# lähin säde (kulmaetäisyys kaarena)
	var best := 9.0
	var lo: float = spokes[spokes.size() - 1] - TAU
	var hi: float = spokes[0]
	for i in spokes.size():
		var sa: float = spokes[i]
		best = minf(best, absf(ang - sa) * r)
		if sa <= ang:
			lo = sa
			hi = float(spokes[(i + 1) % spokes.size()]) + (TAU if i + 1 >= spokes.size() else 0.0)
	var spoke_a := 1.0 - clampf(best / (px * 1.6), 0.0, 1.0)
	# kehälangat: säde kaareutuu sisäänpäin sektorin keskellä
	var frac := clampf((ang - lo) / maxf(hi - lo, 0.001), 0.0, 1.0)
	var sag := 1.0 - 0.07 * sin(PI * frac)
	var ring_a := 0.0
	var k := 1
	var rk := 0.12
	while rk < 0.97:
		var skip := (k * 7 + int(lo * 3.0)) % 5 == 0   # osa kehälangoista katkeaa sektoreittain
		if not skip:
			var d := absf(r / sag - rk)
			ring_a = maxf(ring_a, 1.0 - clampf(d / (px * 1.2), 0.0, 1.0))
		rk += 0.07 + 0.012 * float(k)
		k += 1
	var edge := clampf((1.0 - r) * 5.0, 0.0, 1.0)
	return clampf(maxf(spoke_a, ring_a * 0.85), 0.0, 1.0) * edge * clampf(r * 9.0, 0.35, 1.0)


## Litteä läpikuultava levy proseduraalisella kuviolla (tuhka: pehmeä läiskä; seitti: säteet ja renkaat).
static func _decal(kind: String, size: float, col: Color, alpha: float) -> MeshInstance3D:
	if not _tex_cache.has(kind):
		var n := 256 if kind == "web" else 128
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
					a = _web_alpha(u, v, n)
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
