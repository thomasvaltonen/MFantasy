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
	# kuilun poikki viritetyt seittitasot (vaakasuorat) eri korkeuksilla: näkyvät alhaalta katsoessa
	for k in 3:
		var h := 4.0 + float(k) * (shaft_h - 6.0) / 3.0
		var sheet := PropKit.make("web_mat", _rng, 4.2)
		add_child(sheet)
		sheet.position = to_local(Vector3(float(base[0]), base_y + h, float(base[1])))
	# langat: kuilun yläpäästä alas eri pituisina, päässä kääröjä
	for i in 10:
		var ang := _rng.randf() * TAU
		var rr := _rng.randf_range(0.3, 1.9)
		var len := _rng.randf_range(2.0, 7.0)
		var top := Vector3(cos(ang) * rr, -0.4, sin(ang) * rr)
		var line := MeshInstance3D.new()
		line.mesh = PropKit._tube_mesh([top, top + Vector3(_rng.randf_range(-0.1, 0.1), -len * 0.5, 0), top + Vector3(0, -len, 0)], 0.018)
		line.material_override = web
		_mound.add_child(line)
		if i % 2 == 0:
			var c := PropKit.make("cocoon", _rng, _rng.randf_range(0.9, 1.6), "height")
			_mound.add_child(c)
			c.position = top + Vector3(0, -len - 1.1, 0)
	# pesän pohja ylhäällä: kääröjä ja munia reunalla
	for i in 7:
		var a2 := TAU * float(i) / 7.0
		var e := PropKit.make("cocoon" if i % 3 else "egg", _rng, _rng.randf_range(0.9, 1.4), "height")
		add_child(e)
		e.position = _floor_local(float(base[0]) + cos(a2) * float(den.get("ring", 5.6)), float(base[1]) + sin(a2) * float(den.get("ring", 5.6)))
	# saaliin jäänteet kuilun juurella (alla): luut ja tyhjät kääreet
	for i in 8:
		var b := PropKit.make("bone", _rng, _rng.randf_range(0.4, 0.9), "width")
		add_child(b)
		var p := _floor_local(float(base[0]) + _rng.randf_range(-2.2, 2.2), float(base[1]) + _rng.randf_range(-2.2, 2.2))
		b.position = p + Vector3(0, 0.03, 0)
		b.rotation.y = _rng.randf() * TAU
	for i in 2:
		var husk := PropKit.make("cocoon", _rng, 1.3, "height")
		add_child(husk)
		var q := _floor_local(float(base[0]) + _rng.randf_range(-1.6, 1.6), float(base[1]) + _rng.randf_range(-1.6, 1.6))
		husk.position = q
		husk.rotation = Vector3(PI * 0.5, _rng.randf() * TAU, 0)
	var l := OmniLight3D.new()
	l.light_color = Color(0.6, 0.85, 0.7)
	l.light_energy = 0.4
	l.omni_range = 7.0
	l.position = Vector3(0, 0.8, 0)
	l.add_to_group("light_sources")
	add_child(l)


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
	if flat < float(_enc.get("trigger_radius", 6.0)):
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
