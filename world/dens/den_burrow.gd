class_name DenBurrow
extends Nest
## Kuonakummut: lämpöä rakastava väijyjä kasaa lattialle kovettuneen kuonan kupuja (`den.mounds`), joiden pohjassa on tumma suuaukko. Pesä on rakennettu jälki, ei kaiverrettu tila.
## Kummut ovat kiinteitä; niiden ympärillä on karstaa ja syötyjen jäänteitä, ja kuonan halkeamista hehkuu himmeää lämpöä.
## Havaitseminen: lämmin hehku ja lattiaa pitkin kuuluva rapina. Kohtaaminen: väijytys; kun pelaaja astuu kummuille (liipaisualue), asukkaat syöksyvät suuaukoista.

var den: Dictionary = {}
var _lights: Array = []
var _flicker_t := 0.0
var _sites: Array[Vector2] = []   # toteutuneet kumpujen paikat (xz)


func _build_den() -> void:
	den = den_data
	_glow = _mat(Color(1.0, 0.45, 0.15), 0.8, 1.6)
	_glow_base = _glow.emission_energy_multiplier
	_mound = Node3D.new()
	add_child(_mound)
	var crust := _mat(Color(0.16, 0.13, 0.12), 1.0)
	var cracks := _mat(Color(1.0, 0.42, 0.12), 0.6, 1.2)
	_sites.clear()
	for m0 in den.get("mounds", []):
		var m := _flat_site(float(m0[0]), float(m0[1]))
		if m.x == INF:
			continue   # ei tasaista paikkaa kummulle: kumpu jää rakentamatta (kuonakasa vaatii tasaisen alustan)
		_sites.append(m)
		var base := _floor_local(m.x, m.y)
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 10
		sm.rings = 5
		dome.mesh = sm
		dome.material_override = crust
		dome.scale = Vector3(1.9, 1.1, 1.9)
		dome.position = base + Vector3(0, 0.1, 0)
		_mound.add_child(dome)
		var body := StaticBody3D.new()   # kumpu on kiinteä
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 1.4
		cs.shape = sh
		cs.position = base + Vector3(0, 0.2, 0)
		body.add_child(cs)
		_mound.add_child(body)
		# suuaukko: tumma kiekko kummun kyljessä sisäänkäyntiä kohti, hehkuvia halkeamia yläosassa
		var out := Vector3(base.x, 0.0, base.z).normalized()
		var mouth := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.55
		cm.bottom_radius = 0.55
		cm.height = 0.12
		mouth.mesh = cm
		mouth.material_override = _mat(Color(0.02, 0.02, 0.02), 1.0)
		mouth.position = base + Vector3(0, 0.6, 0) + out * 1.6
		mouth.rotation = Vector3(PI * 0.5, atan2(out.x, out.z), 0)
		_mound.add_child(mouth)
		for k in 3:
			var cr := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.9, 0.04, 0.05)
			cr.mesh = bm
			cr.material_override = cracks
			var a := TAU * float(k) / 3.0 + 0.4
			cr.position = base + Vector3(cos(a) * 0.9, 1.0, sin(a) * 0.9)
			cr.rotation.y = -a
			_mound.add_child(cr)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.2)
		l.light_energy = 0.8
		l.omni_range = 5.0
		l.shadow_enabled = false
		l.position = base + Vector3(0, 1.4, 0)
		l.add_to_group("light_sources")
		_mound.add_child(l)
		_lights.append(l)
		var ash := PropKit.make("ash", _rng, 2.8)
		add_child(ash)
		ash.position = base
		var ang := _rng.randf() * TAU   # syödyn jäännös kummun vierellä (yksi, ettei osa leikkaa karstaa eikä toista luuta)
		var bn := PropKit.make("bone", _rng, _rng.randf_range(0.4, 0.7), "width")
		add_child(bn)
		bn.position = base + Vector3(cos(ang) * 2.7, 0.03, sin(ang) * 2.7)
		bn.rotation.y = _rng.randf() * TAU
		_settle_strict(bn)
	if abandoned:
		_go_cold()


## Lähin tasainen paikka suunnitellun kohdan ympäriltä (rengas 0–2,4 m): kumpu ja karsta tarvitsevat 1,3 m tasaisen jalanjäljen.
func _flat_site(x: float, z: float) -> Vector2:
	if not ground.is_valid():
		return Vector2(x, z)
	for r in [0.0, 0.8, 1.6, 2.4]:
		for k in (1 if r == 0.0 else 8):
			var a := TAU * float(k) / 8.0
			var cx: float = x + cos(a) * float(r)
			var cz: float = z + sin(a) * float(r)
			if Placement.fits(ground, cx, cz, 1.3):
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


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_destroyed:
		return
	_flicker_t -= delta
	if _flicker_t <= 0.0:
		_flicker_t = 0.15
		for l in _lights:
			(l as OmniLight3D).light_energy = 0.8 + _rng.randf_range(-0.2, 0.2)
