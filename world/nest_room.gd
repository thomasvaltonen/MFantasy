class_name NestRoom
extends Node3D
## Pesähuone: pesätyypin oma suljettu kokonaisuus (kuten aarrehuone). SDF kaivertaa suorakulmaisen tyhjän tilan (`rooms`, reunus MARGIN joka sivulle),
## ja huoneen sisään rakennetaan tyypin oma kuori ja rakenteet, joita tavallisessa luolassa ei ole. Kuori sulkee kaiverruksen kulmat näkyvistä
## ja sillä on oma törmäys (trimesh), joten luolan pinta ei tule sen läpi. Käytävän pää liittyy kuoreen kaulalla, joka peittää sauman.
## Kynnys: käytävällä huoneen edessä on tyypin merkkejä (jäljet, rakenteen ensimmäiset osat), jotka tihenevät oveen päin.
## Tyypit: "palisade" (paaluaita ja vuotakatto), "silk" (seittikotelo), "ribs" (kylkiluuholvi). Origo on huoneen lattian keskellä.

const MARGIN := 2.0

var kind := "palisade"
var across := 12.0
var along := 12.0
var door := "-z"          # sivu, jolla sisäänkäynti on (käytävä lähtee tähän suuntaan)
var approach := 14.0      # käytävän kynnysosan pituus metreinä
var seed_v := 1
var ground: Callable      # (x, z) -> lattiapiste maailmassa
var _rng := RandomNumberGenerator.new()
var _out := Vector3.ZERO
var _in := Vector3.ZERO
var _perp := Vector3.ZERO
var _skin: Material
var _half_out := 6.0      # huoneen puolikas oven suunnassa


func _ready() -> void:
	add_to_group("nest_rooms")
	_rng.seed = seed_v
	match door:
		"+x": _out = Vector3(1, 0, 0)
		"-x": _out = Vector3(-1, 0, 0)
		"+z": _out = Vector3(0, 0, 1)
		"-z": _out = Vector3(0, 0, -1)
	_in = -_out
	_perp = Vector3(-_out.z, 0, _out.x)
	_half_out = along * 0.5
	match kind:
		"silk":
			_build_silk()
		"ribs":
			_build_ribs()
		_:
			_build_palisade()
	_build_threshold()


func _p(u: float, v: float, y: float) -> Vector3:
	return _in * u + _perp * v + Vector3(0, y, 0)


# --- Yhteiset ------------------------------------------------------------------------

func _material(c: Color, rough := 0.95, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


func _textured(c: Color, freq: float, contrast: float) -> StandardMaterial3D:
	var m := _material(c)
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = freq
	n.seed = seed_v
	var tex := NoiseTexture2D.new()
	tex.noise = n
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1).darkened(contrast), Color(1, 1, 1)])
	tex.color_ramp = g
	m.albedo_texture = tex
	m.uv1_scale = Vector3(3, 3, 1)
	return m


## Parametrinen pinta: fn(a, b) -> paikallinen piste (a: 0..1 kehällä, b: 0..1 pystysuunnassa). skip(keskipiste) -> true jättää ruudun pois (aukko).
func _surface(fn: Callable, na: int, nb: int, skip: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in na:
		for j in nb:
			var p00: Vector3 = fn.call(float(i) / na, float(j) / nb)
			var p10: Vector3 = fn.call(float(i + 1) / na, float(j) / nb)
			var p01: Vector3 = fn.call(float(i) / na, float(j + 1) / nb)
			var p11: Vector3 = fn.call(float(i + 1) / na, float(j + 1) / nb)
			if skip.is_valid() and bool(skip.call((p00 + p11) * 0.5)):
				continue
			var u0 := float(i) / na * 4.0
			var u1 := float(i + 1) / na * 4.0
			var v0 := float(j) / nb * 2.0
			var v1 := float(j + 1) / nb * 2.0
			var pts: Array = [p00, p01, p10, p10, p01, p11]
			var uvs: Array = [Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v0), Vector2(u1, v0), Vector2(u0, v1), Vector2(u1, v1)]
			for k in 6:
				st.set_uv(uvs[k])
				st.add_vertex(pts[k])
	st.generate_normals()
	return st.commit()


## Lisää verkon näkyviin ja trimesh-törmäyksellä (molemmin puolin).
func _add_shell(mesh: Mesh, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape() as ConcavePolygonShape3D
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)


## Kaula: putki huoneen kuoren aukosta käytävän suulle (peittää kuoren ja kaiverruksen välisen taskun ja sauman luolan tunneliin).
## Sisäosa on kuoren materiaalia, ulko-osa luolan kallion väriä ja käytävän säteen kokoinen (1,8 m), joten liitos käytävään ei näy putkena.
func _neck(mat: Material, y_c: float, r0: float, _r1: float) -> void:
	var s0 := _half_out - 0.6
	var s1 := _half_out + MARGIN + 0.45
	var r_end := 1.82
	var rock := _material(Color(0.36, 0.31, 0.28))
	for part in 2:
		var b0 := 0.0 if part == 0 else 0.5
		var b1 := 0.5 if part == 0 else 1.0
		var fn := func(a: float, b: float) -> Vector3:
			var t := lerpf(b0, b1, b)
			var s := lerpf(s0, s1, t)
			var r := lerpf(r0, r_end, smoothstep(0.0, 1.0, t))
			var ang := a * TAU
			return _out * s + _perp * (cos(ang) * r) + Vector3(0, y_c + sin(ang) * r, 0)
		_add_shell(_surface(fn, 20, 3, Callable()), mat if part == 0 else rock)
	# kiviä ja soraa suulle: sauma luolaan pehmenee (kuten aarrehuoneissa)
	if ground.is_valid():
		var mouth := to_global(_out * (_half_out + MARGIN + 1.4))
		var g: Vector3 = ground.call(mouth.x, mouth.z)
		if g.y != -INF:
			Seams.scatter(self, g, 3.0, 1.2, ground, seed_v + 21, "rock", 14)


## Lattian paikallinen y kohdassa p (huoneen koordinaatit); ilman ground-funktiota 0.
func _ground_local(p: Vector3) -> float:
	if ground.is_valid():
		var wp := to_global(p)
		var g: Vector3 = ground.call(wp.x, wp.z)
		if g.y != -INF:
			return to_local(g).y
	return 0.0


## Asettaa osan paikalliseen pisteeseen; grounded: pohja lattian todelliseen korkeuteen (Placement).
func _mark(node: Node3D, local: Vector3, grounded := true, extra_y := 0.0) -> void:
	add_child(node)
	node.position = local
	if grounded and ground.is_valid():
		var wp := to_global(local)
		var hs := Placement.heights(ground, wp.x, wp.z, 0.25)
		if not hs.is_empty():
			var ry := Placement.rest_y(hs)
			if ry != -INF:
				node.position.y = to_local(Vector3(wp.x, ry, wp.z)).y + extra_y


func _light(c: Color, energy: float, rng_m: float, at: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.light_energy = energy
	l.omni_range = rng_m
	l.omni_attenuation = 1.3
	l.shadow_enabled = false
	l.position = at
	l.add_to_group("light_sources")
	add_child(l)


## Tuubi pisteiden läpi; bulge: paksuin keskellä, kapenee päihin.
func _tube(pts: Array, radius: float, mat: Material, sides := 6, bulge := false) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var rings: Array = []
	for i in n:
		var t: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var ref := Vector3.UP if absf(t.y) < 0.9 else Vector3.RIGHT
		var a := t.cross(ref).normalized()
		var b := t.cross(a).normalized()
		var rad := radius * (0.55 + 0.45 * sin(PI * float(i) / maxf(float(n - 1), 1.0))) if bulge else radius
		var ring: Array = []
		for k in sides:
			var ang := TAU * float(k) / sides
			ring.append((pts[i] as Vector3) + (a * cos(ang) + b * sin(ang)) * rad)
		rings.append(ring)
	for i in n - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			for v in [rings[i][k], rings[i + 1][k], rings[i][k2], rings[i][k2], rings[i + 1][k], rings[i + 1][k2]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _ceil_y_ellipsoid(u: float, v: float, a: float, b: float, cy: float, vr: float) -> float:
	var q := 1.0 - (v / a) * (v / a) - (u / b) * (u / b)
	return cy + vr * sqrt(maxf(q, 0.0))


# --- Seittikotelo ---------------------------------------------------------------------

## Pyöreä, kyhmyinen seittikotelo: pehmeä kuori, jonka pinnalla seittilevyjä, katosta riippuu säikeitä ja koteloita.
func _build_silk() -> void:
	var a := across * 0.5
	var b := along * 0.5
	var cy := 1.0
	var vr := 4.3
	var lat0 := asin(-cy / vr)
	_skin = _textured(Color(0.34, 0.33, 0.37), 0.04, 0.35)
	var fn := func(u: float, w: float) -> Vector3:
		var lat := lerpf(lat0, PI * 0.5, w)
		var th := u * TAU
		var bump := 1.0 + 0.07 * sin(5.0 * th + 3.0 * lat) + 0.05 * sin(3.0 * th - 2.0 * lat)
		return _in * (b * cos(lat) * cos(th) * bump) + _perp * (a * cos(lat) * sin(th) * bump) + Vector3(0, cy + vr * sin(lat), 0)
	var opening := func(c: Vector3) -> bool:
		return c.dot(_in) < -b * 0.4 and absf(c.dot(_perp)) < 1.9 and c.y < 3.4
	_add_shell(_surface(fn, 36, 14, opening), _skin)
	_neck(_skin, 1.6, 1.7, 2.0)
	# kynnys: tiheä seittiverho oviaukossa (useita päällekkäisiä levyjä)
	for i in 5:
		var sh := PropKit.make("web_sheet", _rng, _rng.randf_range(2.4, 3.2))
		add_child(sh)
		sh.position = _out * (_half_out - 0.2 + float(i) * 0.55) + _perp * _rng.randf_range(-0.2, 0.2)
		sh.rotation.y = atan2(_out.x, _out.z) + PI * 0.5 + _rng.randf_range(-0.2, 0.2)
	var web := _material(Color(0.88, 0.88, 0.84), 0.9)
	# seittilevyjä seinustoilla ja seittiä lattialla
	for i in 12:
		var th := TAU * float(i) / 12.0 + _rng.randf() * 0.3
		var pos := _p(cos(th) * b * 0.82, sin(th) * a * 0.82, 0.0)
		if pos.dot(_out) > b * 0.5 and absf(pos.dot(_perp)) < 2.4:
			continue   # ei oven eteen
		var sh2 := PropKit.make("web_sheet", _rng, _rng.randf_range(2.6, 3.8))
		_mark(sh2, pos)
		sh2.rotation.y = th + PI * 0.5 + (_rng.randf() - 0.5) * 0.3
	for i in 6:
		var mpos := _p(_rng.randf_range(-b * 0.6, b * 0.6), _rng.randf_range(-a * 0.6, a * 0.6), 0.0)
		_mark(PropKit.make("web_mat", _rng, _rng.randf_range(2.4, 4.4)), mpos, true, 0.03 + float(i) * 0.012)
	# säikeet katosta lattiaan (kiinni molemmista päistä) ja katosta riippuvat kotelot (kiinni säikeestä)
	for i in 16:
		var u := _rng.randf_range(-b * 0.7, b * 0.7)
		var v := _rng.randf_range(-a * 0.7, a * 0.7)
		var top := _ceil_y_ellipsoid(u, v, a, b, cy, vr) - 0.1
		var base := _p(u, v, 0.0)
		_tube([base, base + Vector3(_rng.randf_range(-0.15, 0.15), top * 0.5, _rng.randf_range(-0.15, 0.15)), base + Vector3(0, top, 0)], 0.035, web, 4)
	for i in 7:
		var u2 := _rng.randf_range(-b * 0.6, b * 0.6)
		var v2 := _rng.randf_range(-a * 0.6, a * 0.6)
		var top2 := _ceil_y_ellipsoid(u2, v2, a, b, cy, vr) - 0.05
		var len := _rng.randf_range(1.2, 2.2)
		var cocoon := PropKit.make("cocoon", _rng, len, "height")
		add_child(cocoon)
		cocoon.position = _p(u2, v2, top2 - len - 0.6)
		_tube([_p(u2, v2, top2), _p(u2, v2, top2 - 0.6)], 0.03, web, 4)
	_light(Color(0.6, 0.85, 0.7), 0.5, 9.0, Vector3(0, 3.0, 0))


# --- Paaluaita ja vuotakatto ----------------------------------------------------------

## Pyöreä aitaus: teroitetut paalut tiheässä kehässä, taakse pimeä lankkuseinä ja ylle vuotakatto savuaukolla; portti kahden korkean paalun välissä.
func _build_palisade() -> void:
	var rad := across * 0.5
	var wall_h := 3.5
	var wood := _textured(Color(0.26, 0.19, 0.13), 0.09, 0.4)
	var hide := _textured(Color(0.38, 0.30, 0.22), 0.05, 0.3)
	_skin = wood
	var wall_fn := func(u: float, w: float) -> Vector3:
		var th := u * TAU
		return _in * (cos(th) * (rad + 0.25)) + _perp * (sin(th) * (rad + 0.25)) + Vector3(0, -0.2 + (wall_h + 0.2) * w, 0)
	var gate := func(c: Vector3) -> bool:
		return c.dot(_in) < -rad * 0.5 and absf(c.dot(_perp)) < 1.9
	_add_shell(_surface(wall_fn, 40, 2, gate), wood)
	var roof_fn := func(u: float, w: float) -> Vector3:
		var th := u * TAU
		var r := lerpf(rad + 0.25, 1.3, w)
		return _in * (cos(th) * r) + _perp * (sin(th) * r) + Vector3(0, lerpf(wall_h, 5.35, pow(w, 0.8)), 0)
	_add_shell(_surface(roof_fn, 40, 5, Callable()), hide)
	_neck(wood, 1.6, 1.7, 2.0)
	# paalut kehässä (MultiMesh): ei raoja, vaihteleva korkeus
	var stake := CylinderMesh.new()
	stake.top_radius = 0.03
	stake.bottom_radius = 0.2
	stake.height = 1.0
	stake.radial_segments = 6
	stake.rings = 1
	var xs: Array = []
	var n := int(TAU * (rad - 0.1) / 0.42)
	for i in n:
		var th := TAU * float(i) / n
		var pos := _p(cos(th) * (rad - 0.1), sin(th) * (rad - 0.1), 0.0)
		if pos.dot(_out) > rad * 0.5 and absf(pos.dot(_perp)) < 2.3:
			continue
		var h := _rng.randf_range(3.2, 4.6)
		xs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1, h, 1)), pos + Vector3(0, h * 0.5 - 0.15, 0)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = stake
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _material(Color(0.34, 0.25, 0.17))
	add_child(mmi)
	# portti: kaksi korkeaa paalua, poikkipuu ja luita riippumassa
	var post_m := _material(Color(0.3, 0.21, 0.14))
	for gx in [-1.55, 1.55]:
		var post := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.12
		pm.bottom_radius = 0.22
		pm.height = 4.4
		post.mesh = pm
		post.material_override = post_m
		add_child(post)
		post.position = _out * (_half_out - 0.15) + _perp * float(gx) + Vector3(0, 2.2, 0)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(3.6, 0.22, 0.22) if absf(_out.z) > 0.5 else Vector3(0.22, 0.22, 3.6)
	beam.mesh = bm
	beam.material_override = post_m
	add_child(beam)
	beam.position = _out * (_half_out - 0.15) + Vector3(0, 3.7, 0)
	for i in 5:
		var bone := PropKit.make("bone", _rng, _rng.randf_range(0.5, 0.9), "width")
		add_child(bone)
		bone.position = _out * (_half_out - 0.25) + _perp * (-1.3 + float(i) * 0.65) + Vector3(0, 3.5 - _rng.randf_range(0.0, 0.3), 0)
		bone.rotation = Vector3(0, _rng.randf() * TAU, PI * 0.5)
	_light(Color(1.0, 0.6, 0.3), 1.6, 10.0, Vector3(0, 2.4, 0))


# --- Kylkiluuholvi ---------------------------------------------------------------------

## Pitkä holvi: kalvomainen kuori ja vaalea kylkiluukaari joka 1,7 m, selkäranka katossa; kaari kehystää myös sisäänkäynnin.
func _build_ribs() -> void:
	var a := across * 0.5
	var b := along * 0.5
	var cy := 0.6
	var vr := 4.2
	var lat0 := asin(-cy / vr)
	_skin = _textured(Color(0.30, 0.16, 0.14), 0.05, 0.3)
	var fn := func(u: float, w: float) -> Vector3:
		var lat := lerpf(lat0, PI * 0.5, w)
		var th := u * TAU
		return _in * (b * cos(lat) * cos(th)) + _perp * (a * cos(lat) * sin(th)) + Vector3(0, cy + vr * sin(lat), 0)
	var opening := func(c: Vector3) -> bool:
		return c.dot(_in) < -b * 0.55 and absf(c.dot(_perp)) < 1.9 and c.y < 3.4
	_add_shell(_surface(fn, 36, 14, opening), _skin)
	_neck(_skin, 1.6, 1.7, 2.0)
	var bone_m := _material(Color(0.78, 0.74, 0.64), 0.9)
	var k := -b + 1.4
	while k <= b - 1.0:
		var s := sqrt(maxf(1.0 - (k / b) * (k / b), 0.0))
		var arc: Array = []
		for j in 15:
			var lat := lerpf(lat0, PI - lat0, float(j) / 14.0)
			arc.append(_p(k, a * s * cos(lat) * 0.97, cy + vr * s * sin(lat) * 0.97 - 0.05))
		_tube(arc, 0.17, bone_m, 6, true)
		k += 1.7
	var spine: Array = []
	for j in 19:
		var u := lerpf(-b + 0.5, b - 0.5, float(j) / 18.0)
		spine.append(_p(u, 0.0, cy + vr * sqrt(maxf(1.0 - (u / b) * (u / b), 0.0)) * 0.97 - 0.12))
	_tube(spine, 0.2, bone_m, 6)
	# kynnyskaaret: sisäänkäynnin kehys kaulan päällä
	for i in 2:
		var arc2: Array = []
		for j in 11:
			var ang := PI * float(j) / 10.0
			arc2.append(_out * (_half_out + 0.4 + float(i) * 1.0) + _perp * (cos(ang) * 2.1) + Vector3(0, 1.0 + sin(ang) * 2.8, 0))
		_tube(arc2, 0.2, bone_m, 6, true)
	_light(Color(0.9, 0.35, 0.25), 0.8, 9.0, Vector3(0, 2.2, 0))


# --- Kynnys ----------------------------------------------------------------------------

## Käytävän kynnysosa: merkkejä tyypin kielellä, tiheys kasvaa oveen päin (s = etäisyys ovesta, approach ... 0).
func _build_threshold() -> void:
	var s := approach
	var door_at := _half_out + MARGIN
	while s > 1.5:
		var f := 1.0 - s / approach   # 0 kaukana, 1 ovella
		var at := _out * (door_at + s)
		match kind:
			"silk":
				if _rng.randf() < 0.35 + f * 0.6:
					var sh := PropKit.make("web_sheet", _rng, _rng.randf_range(2.4, 3.2))
					_mark(sh, at + _perp * _rng.randf_range(-0.5, 0.5))
					sh.rotation.y = atan2(_out.x, _out.z) + PI * 0.5 + _rng.randf_range(-0.3, 0.3)
				if _rng.randf() < 0.3 + f * 0.5:
					_mark(PropKit.make("web_mat", _rng, _rng.randf_range(1.6, 3.0)), at + _perp * _rng.randf_range(-0.6, 0.6), true, 0.03)
			"ribs":
				for q in (1 + int(f * 3.0)):
					var b2 := PropKit.make("bone", _rng, _rng.randf_range(0.5, 1.0 + f), "width")
					_mark(b2, at + _perp * _rng.randf_range(-1.2, 1.2) + _out * _rng.randf_range(-1.0, 1.0), true, 0.05)
					b2.rotation.y = _rng.randf() * TAU
				if _rng.randf() < 0.25 + f * 0.4:
					_mark(PropKit.make("pebble", _rng, _rng.randf_range(0.3, 0.6), "width"), at + _perp * _rng.randf_range(-1.2, 1.2))
			_:
				for sgn in [-1.0, 1.0]:
					var pole_at := at + _perp * float(sgn) * 0.95
					if absf(_ground_local(pole_at) - _ground_local(at)) > 0.2:
						continue   # lattia nousee seinää kohti: tolppa jäisi seinän sisään
					if _rng.randf() < 0.3 + f * 0.7:
						var pole := MeshInstance3D.new()
						var pm := CylinderMesh.new()
						pm.top_radius = 0.03
						pm.bottom_radius = 0.1
						pm.height = 1.2 + f * 1.4
						pole.mesh = pm
						pole.material_override = _material(Color(0.3, 0.22, 0.15))
						_mark(pole, pole_at, true, pm.height * 0.5 - 0.05)
				if _rng.randf() < 0.4 + f * 0.5:
					var bn := PropKit.make("bone", _rng, _rng.randf_range(0.4, 0.8), "width")
					_mark(bn, at + _perp * _rng.randf_range(-1.1, 1.1), true, 0.05)
					bn.rotation.y = _rng.randf() * TAU
		s -= 3.2 * lerpf(1.0, 0.35, f)
