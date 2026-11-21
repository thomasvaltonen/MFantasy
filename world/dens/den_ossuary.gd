class_name DenOssuary
extends Nest
## Luuluola: yksinäinen laji nukkuu kuopassa, jota ympäröi sen itse kasaama luu- ja kivivalli (`den.heaps`, valli kaartaa pesän ympäri, aukko sisäänkäynnin puolella).
## Pesä on elämäntavan jälki: iso olento raahaa saaliinsa jäänteet ja kivet kasaan ja nukkuu niiden suojassa. Havaitseminen: matala kuorsaus ja luukasat, jotka näkyvät
## kauas. Kohtaaminen: asukas nukkuu (huomaa huonosti); hiipimällä pääsee pitkälle, mutta valli rajaa tilan.

var den: Dictionary = {}


func _build_den() -> void:
	den = den_data
	_glow = _mat(Color(0.8, 0.75, 0.65), 0.9, 0.1)
	_glow_base = _glow.emission_energy_multiplier
	_mound = Node3D.new()
	add_child(_mound)
	_sites.clear()
	for h in den.get("heaps", []):
		var site := _flat_site(float(h[0]), float(h[1]))
		if site.x == INF:
			continue
		_sites.append(site)
		var base := _floor_local(site.x, site.y)
		var pile := PropKit.make("bone_pile", _rng, _rng.randf_range(1.6, 2.3), "width")
		add_child(pile)
		pile.position = base + Vector3(0, 0.03, 0)
		pile.rotation.y = _rng.randf() * TAU
		_settle_strict(pile)
		if _rng.randf() < 0.6:
			var rock := PropKit.make("rock", _rng, _rng.randf_range(0.9, 1.4), "width")
			add_child(rock)
			rock.position = base + Vector3(_rng.randf_range(-0.8, 0.8), 0.0, _rng.randf_range(-0.8, 0.8))
			rock.rotation.y = _rng.randf() * TAU
			_settle_strict(rock)
	var bed := PropKit.make("straw_pile", _rng, 2.2, "width")   # pesäkuoppa: tallattu olkivuode keskellä
	add_child(bed)
	_settle_strict(bed)
	if abandoned:
		_go_cold()


var _sites: Array[Vector2] = []


func _flat_site(x: float, z: float) -> Vector2:
	if not ground.is_valid():
		return Vector2(x, z)
	for r in [0.0, 0.8, 1.6]:
		for k in (1 if r == 0.0 else 8):
			var a := TAU * float(k) / 8.0
			var cx: float = x + cos(a) * float(r)
			var cz: float = z + sin(a) * float(r)
			if Placement.fits(ground, cx, cz, 1.0):
				return Vector2(cx, cz)
	return Vector2(INF, INF)


func _settle_strict(n: Node3D) -> void:
	if ground.is_valid() and n.is_inside_tree():
		if not Placement.settle_node(n, ground, 1.0, 0.12, true):
			n.queue_free()


func hit_points() -> Array:
	var out: Array = []
	for m in _sites:
		out.append(to_global(_floor_local(m.x, m.y)) + Vector3(0, 0.6, 0))
	return out
