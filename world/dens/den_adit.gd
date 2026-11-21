class_name DenAdit
extends Nest
## Kaivoskäytävä: kristallia louhiva yhdyskunta on kaivanut salin seinästä suoran pääkäytävän (`den.mouth`) ja siitä haaroja päättyviin työpintoihin (`den.faces`).
## Pesä on työn jälki: murskekasa suun edessä, työkalut ja säkit suun vieressä, kristallilohkareet ja yksinkertainen unipaikka jokaisella työpinnalla.
## Havaitseminen: käytävästä kuuluu tasaista naputusta ja siitä näkyy himmeä sininen hohde. Kohtaaminen: työläiset ovat työpinnoilla; ensimmäisen huomio hälyttää muut
## (kantavat uloskäytävää kohti), eikä pesällä ole yllätystä.

var den: Dictionary = {}
var _lights: Array = []
var _tap_t := 0.0


func _build_den() -> void:
	den = den_data
	_glow = _mat(Color(0.5, 0.7, 1.0), 0.8, 1.2)
	_glow_base = _glow.emission_energy_multiplier
	_mound = Node3D.new()
	add_child(_mound)
	var mouth: Array = den.get("mouth", [0, 0])
	var axis: Array = den.get("axis", [1, 0])
	var out := Vector2(-float(axis[0]), -float(axis[1]))   # suulta salia kohti
	var mp := Vector2(float(mouth[0]), float(mouth[1]))
	# murskekasa ja irtokiviä suun edessä (työn jäte)
	for i in 9:
		var q := mp + out * _rng.randf_range(0.8, 3.2) + Vector2(-out.y, out.x) * _rng.randf_range(-1.8, 1.8)
		var pb := PropKit.make("pebble", _rng, _rng.randf_range(0.25, 0.6), "width")
		add_child(pb)
		pb.position = _floor_local(q.x, q.y)
		pb.rotation.y = _rng.randf() * TAU
		_settle_part_strict(pb)
	# työkalut ja säkit suun vieressä
	var side := Vector2(-out.y, out.x)
	for k in 3:
		var role: String = ["camp_tool", "sack", "camp_goods"][k]
		var q2 := mp + out * 1.6 + side * (2.4 if k % 2 == 0 else -2.4) + out * float(k) * 0.5
		var pr := PropKit.make(role, _rng, 0.6 if role != "camp_tool" else 0.7, "height")
		add_child(pr)
		pr.position = _floor_local(q2.x, q2.y) + Vector3(0, 0.03, 0)
		pr.rotation.y = _rng.randf() * TAU
		_settle_part_strict(pr)
	# työpinnat: kristallilohkareet, himmeä hohde, unipaikka
	for f in den.get("faces", []):
		var base := _floor_local(float(f[0]), float(f[1]))
		var l := OmniLight3D.new()
		l.light_color = Color(0.5, 0.7, 1.0)
		l.light_energy = 0.9
		l.omni_range = 6.0
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		l.position = base + Vector3(0, 1.2, 0)
		l.add_to_group("light_sources")
		_mound.add_child(l)
		_lights.append(l)
		for j in 3:
			var mn := PropKit.make("mineral", _rng, _rng.randf_range(0.5, 0.9), "height")
			add_child(mn)
			mn.position = base + Vector3(_rng.randf_range(-1.0, 1.0), 0.0, _rng.randf_range(-1.0, 1.0))
			mn.rotation.y = _rng.randf() * TAU
			_settle_part_strict(mn)
		var bed := PropKit.make("straw_pile", _rng, 1.1, "width")
		add_child(bed)
		bed.position = base + Vector3(0.9, 0.0, 0.9)
		_settle_part_strict(bed)
	if abandoned:
		_go_cold()


## Osa lattialle jalanjäljen mukaan; porras tai jyrkkä kohta jalanjäljen alla: osa poistetaan (proppitarkistus).
func _settle_part_strict(n: Node3D) -> void:
	if ground.is_valid() and n.is_inside_tree():
		if not Placement.settle_node(n, ground, 1.0, 0.25, true):
			n.queue_free()


func hit_points() -> Array:
	var out: Array = []
	for f in den.get("faces", []):
		out.append(to_global(_floor_local(float(f[0]), float(f[1]))))
	return out


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_destroyed:
		return
	# naputus: työläiset louhivat tasaisesti, valo värähtelee hieman
	_tap_t -= delta
	if _tap_t <= 0.0:
		_tap_t = 0.6
		for l in _lights:
			(l as OmniLight3D).light_energy = 0.9 + _rng.randf_range(-0.12, 0.12)
