class_name DenShaft
extends Nest
## Pystysuora kuilu: laji elää katossa ja saalistaa alapuolella ohi kulkevia. Pesä on kuilun yläpäässä (`den.lair`, koti-ankkuri on siellä), eikä sinne pääse
## kävellen. Havaitseminen: katosta riippuvat langat, kuilun poikki viritetyt seittitasot ja ylhäällä näkyvät kääröt sekä alapuolella saaliin jäänteet.
## Kohtaaminen: väijytys ylhäältä; kun pelaaja ylittää kuilun juuren (`den.base`), asukkaat putoavat hänen päälleen ja jahti jatkuu alhaalla.

var den: Dictionary = {}
var _dropped := false


func _build_den() -> void:
	den = den_data
	_glow = _mat(Color(0.55, 0.62, 0.5), 0.8, 0.3)
	_glow_base = _glow.emission_energy_multiplier
	_mound = Node3D.new()
	add_child(_mound)
	var base: Array = den.get("base", [0, 0])
	var base_y := float(den.get("base_y", 0.0))
	var top_y := to_local(Vector3(0, global_position.y, 0)).y   # pesän (ankkurin) taso = 0 paikallisesti
	var shaft_h := global_position.y - base_y
	var web := _mat(Color(0.88, 0.88, 0.84), 0.9)
	# seitit viritetään kuilun seinästä seinään: kiinnityspisteet haetaan säteillä, kun luola on rakennettu (ei leijuvia tasoja)
	var wt := Timer.new()   # Timer vapautuu solmun mukana (await jäisi roikkumaan vapautetun solmun jälkeen)
	wt.wait_time = 0.15
	wt.one_shot = true
	add_child(wt)
	wt.timeout.connect(_spin_webs.bind(Vector3(float(base[0]), base_y, float(base[1])), shaft_h, web))
	wt.start()
	# langat: kuilun yläpäästä alas eri pituisina, päässä kääröjä
	for i in 10:
		var ang := _rng.randf() * TAU
		var rr := _rng.randf_range(0.3, 1.9)
		var len := _rng.randf_range(2.0, 7.0)
		len = minf(len, shaft_h - 2.6)   # lanka ja kääre mahtuvat kuiluun (pitkä lanka vei kääreen lattian ja kallion sisään; proppitarkistus)
		if len < 1.0:
			continue
		var axis_l := to_local(Vector3(float(base[0]), global_position.y, float(base[1])))   # kuilun akseli (juuren x,z): langat riippuvat kuilussa, eivät pesän kohdalla kallion sisässä
		var top := Vector3(axis_l.x + cos(ang) * rr, -0.4, axis_l.z + sin(ang) * rr)
		var line := MeshInstance3D.new()
		line.mesh = PropKit._tube_mesh([top, top + Vector3(_rng.randf_range(-0.1, 0.1), -len * 0.5, 0), top + Vector3(0, -len, 0)], 0.018)
		line.material_override = web
		_mound.add_child(line)
		if i % 2 == 0:
			var c := PropKit.make("cocoon", _rng, _rng.randf_range(0.9, 1.6), "height")
			_mound.add_child(c)
			c.position = top + Vector3(0, -len - 1.1, 0)
			c.set_meta("stacked", true)   # riippuu langassa: tukena on lanka, ei lattia
	# pesän pohja ylhäällä: kääröjä ja munia reunalla
	for i in 7:
		var a2 := TAU * float(i) / 7.0
		var e := PropKit.make("cocoon" if i % 3 else "egg", _rng, _rng.randf_range(0.9, 1.4), "height")
		add_child(e)
		var ex := float(base[0]) + cos(a2) * float(den.get("ring", 5.6))
		var ez := float(base[1]) + sin(a2) * float(den.get("ring", 5.6))
		var eg: Vector3 = ground.call(ex, ez) if ground.is_valid() else Vector3(ex, -INF, ez)
		if eg.y == -INF or absf(eg.y - global_position.y) > 2.0:
			e.queue_free()   # ei lattiaa pesän tasolla: kääre jäisi kallion sisään (proppitarkistus)
			continue
		e.position = to_local(eg)
	# saaliin jäänteet kuilun juurella (alla): luut ja tyhjät kääreet
	for i in 8:
		var b := PropKit.make("bone", _rng, _rng.randf_range(0.4, 0.9), "width")
		add_child(b)
		var p := _base_floor_local(float(base[0]) + _rng.randf_range(-2.2, 2.2), float(base[1]) + _rng.randf_range(-2.2, 2.2), base_y)
		b.position = p + Vector3(0, 0.03, 0)
		b.rotation.y = _rng.randf() * TAU
		_settle_base(b, base_y)
	for i in 2:
		var husk := PropKit.make("cocoon", _rng, 1.3, "height")
		add_child(husk)
		var q := _base_floor_local(float(base[0]) + _rng.randf_range(-1.6, 1.6), float(base[1]) + _rng.randf_range(-1.6, 1.6), base_y)
		husk.position = q
		husk.rotation = Vector3(PI * 0.5, _rng.randf() * TAU, 0)
		_settle_base(husk, base_y)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.85, 0.7)
	l.light_energy = 0.4
	l.omni_range = 7.0
	l.position = Vector3(0, 0.8, 0)
	l.add_to_group("light_sources")
	add_child(l)


## Kuilun juuren lattia: pesän oma lattiakysely (`ground`) on sidottu pesän (ylhäällä olevan) tason vihjeeseen ja löytäisi kuilun yläpään reunan, joten juuren osat
## (luut, kääreet) leijuivat 2-3 m lattian yläpuolella. Haetaan lattia juuren omalla korkeusvihjeellä.
## Juuren osa lattialle jalanjäljen mukaan, tasapainotettuna (rinteessä ilmaa ja upotusta enintään puolet korkeuserosta); lattiakysely juuren omalla korkeusvihjeellä.
func _settle_base(n: Node3D, base_y: float) -> void:
	var reg: Object = ground.get_object() if ground.is_valid() else null
	if reg != null and reg.has_method("floor_physical") and n.is_inside_tree():
		if not Placement.settle_node(n, Callable(reg, "floor_physical").bind(base_y + 2.5), 1.0, 0.6, true):
			n.queue_free()   # porras tai jyrkkä kohta jalanjäljen alla (yli 0,6 m): luu jäisi toiselta puolelta ilmaan (proppitarkistus)


func _base_floor_local(x: float, z: float, base_y: float) -> Vector3:
	var reg: Object = ground.get_object() if ground.is_valid() else null
	if reg != null and reg.has_method("floor_physical"):
		var g: Vector3 = reg.call("floor_physical", x, z, base_y + 2.5)
		if g.y != -INF:
			return to_local(g)
	return _floor_local(x, z)


## Seitti: napa kuilun keskellä, säikeet napasta seinän kiinnityspisteisiin ja kehäsäikeet vierekkäisten pisteiden välillä (kaikki kiinni kalliossa).
func _spin_webs(axis: Vector3, shaft_h: float, web_mat: Material) -> void:
	if not is_inside_tree():
		return
	var space := get_world_3d().direct_space_state
	for k in 3:
		var h := 4.0 + float(k) * (shaft_h - 6.0) / 3.0
		var c := axis + Vector3(0, h, 0)
		var pts: Array = []
		var n := 11
		for i in n:
			var a := TAU * float(i) / float(n) + float(k) * 0.4
			var q := PhysicsRayQueryParameters3D.create(c, c + Vector3(cos(a), 0, sin(a)) * 6.5, 1)
			var hit := space.intersect_ray(q)
			pts.append((hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.03 if not hit.is_empty() else Vector3.ZERO)
		var good: Array = []
		for p in pts:
			if p != Vector3.ZERO:
				good.append(p)
		if good.size() < 5:
			continue
		for i in good.size():
			var p0: Vector3 = good[i]
			var p1: Vector3 = good[(i + 1) % good.size()]
			var spoke := MeshInstance3D.new()
			spoke.mesh = PropKit._tube_mesh([to_local(c), to_local(c.lerp(p0, 0.5)) + Vector3(0, -0.08, 0), to_local(p0)], 0.022)
			spoke.material_override = web_mat
			add_child(spoke)
			if p0.distance_to(p1) < 7.0:
				for t in [0.45, 0.75]:   # kehät: säikeet vierekkäisten kiinnityspisteiden välillä napaa kohti kaartuen
					var a1 := c.lerp(p0, t)
					var a2 := c.lerp(p1, t)
					var ring := MeshInstance3D.new()
					ring.mesh = PropKit._tube_mesh([to_local(a1), to_local(a1.lerp(a2, 0.5)) + Vector3(0, -0.06, 0), to_local(a2)], 0.017)
					ring.material_override = web_mat
					add_child(ring)


## Aarre putoaa kuilun juurelle (ylhäällä oleva pesä on ulottumattomissa).
func reward_point() -> Vector3:
	var b: Array = den.get("base", [0, 0])
	return Vector3(float(b[0]) + 1.8, float(den.get("base_y", 0.0)) + 0.5, float(b[1]))


func hit_points() -> Array:
	# pesä on ulottumattomissa; sitä ei voi tuhota lyömällä (kuilun alapäästä vain näkee sen)
	return []


func _physics_process(delta: float) -> void:
	if is_destroyed or _dropped:
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return
	var b: Array = den.get("base", [0, 0])
	var flat := Vector2(pl.global_position.x - float(b[0]), pl.global_position.z - float(b[1])).length()
	if absf(pl.global_position.y - float(den.get("base_y", 0.0))) > 4.0:
		return
	_cue_t -= delta
	if flat < float(_enc.get("warn_radius", 15.0)) and flat > float(_enc.get("trigger_radius", 6.0)) and _cue_t <= 0.0:
		_cue_t = 3.2
		_emit_cue()   # kahina katosta
	if flat < float(_enc.get("trigger_radius", 6.0)) and not _player_calm(pl):
		_drop(pl)


## Asukkaat putoavat pelaajan päälle ylhäältä.
func _drop(pl: Node3D) -> void:
	_dropped = true
	triggered = true
	cue_emitted.emit("trigger")
	var i := 0
	for e in residents:
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en == null or en.is_dead:
			continue
		var ang := TAU * float(i) / maxf(float(residents.size()), 1.0)
		en.global_position = pl.global_position + Vector3(cos(ang) * 1.6, 7.0 + float(i) * 1.2, sin(ang) * 1.6)
		en.velocity = Vector3.ZERO
		i += 1
		get_tree().create_timer(0.15 * float(i)).timeout.connect(func() -> void:
			if is_instance_valid(en):
				en.spring())
	Fx.shake.emit(0.05, 0.3)
