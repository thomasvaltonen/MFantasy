class_name Nest
extends StaticBody3D
## Pesä: kohde, jonka pelaaja voi tuhota. Tuhottu pesä ei enää tuota asukkaita, ja siitä saa palkinnon.

signal destroyed(nest: Nest)

var nest_id := ""
var species := ""
var hp := 45.0
var max_hp := 45.0
var is_destroyed := false
var style := "camp"            # lajikohtainen ulkoasu (data/ecology.json -> nest_style)
var ground: Callable             # (x, z) -> lattiapiste maailmassa; osat asetetaan lattiaan sen avulla
var _mound: Node3D               # pesän ydin: isku kohdistuu tähän ja se romahtaa tuhoutuessa
var _decor: Node3D
var _glow: StandardMaterial3D
var _glow_base := 0.6
var _fire: OmniLight3D
var _rng := RandomNumberGenerator.new()
const PLATFORM_R := 5.5


func _ready() -> void:
	add_to_group("nests")
	add_to_group("inspectables")
	collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.0
	shape.height = 2.0
	cs.shape = shape
	cs.position.y = 1.0
	add_child(cs)
	_rng.seed = hash(nest_id + species)
	_mound = Node3D.new()
	add_child(_mound)
	_decor = Node3D.new()
	add_child(_decor)
	_glow = StandardMaterial3D.new()
	match style:
		"web":
			_build_web()
		"bones":
			_build_bones()
		"stones":
			_build_stones()
		"roost":
			_build_roost()
		_:
			_build_camp()
	_glow_base = _glow.emission_energy_multiplier


# --- Rakennusosat ----------------------------------------------------------------------

func _mat(c: Color, rough := 0.95, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emit
	return m


## Lisää osan paikkaan (lx, lz) pesän paikallisessa tasossa niin, että sen pohja on lattiassa.
func _put(parent: Node3D, mi: Node3D, lx: float, lz: float, lift := 0.0) -> void:
	var gy := 0.0
	if ground.is_valid():
		var g: Vector3 = ground.call(global_position.x + lx, global_position.z + lz)
		gy = g.y - global_position.y
	mi.position = Vector3(lx, gy + lift, lz)
	parent.add_child(mi)


func _mesh(m: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	return mi


func _cyl(r_top: float, r_bot: float, h: float, segs := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_top
	c.bottom_radius = r_bot
	c.height = h
	c.radial_segments = segs
	return c


func _light(col: Color, energy: float, rng_m: float, y: float) -> void:
	_fire = OmniLight3D.new()
	_fire.light_color = col
	_fire.light_energy = energy
	_fire.omni_range = rng_m
	_fire.omni_attenuation = 1.3
	_fire.shadow_enabled = false
	_fire.add_to_group("light_sources")
	_fire.position = Vector3(0, y, 0)
	add_child(_fire)


## Leiri: totem keskellä, tulisija, teltat ja tukkipenkit.
func _build_camp() -> void:
	var wood := _mat(Color(0.28, 0.19, 0.11))
	var hide := _mat(Color(0.36, 0.26, 0.17))
	var stone := _mat(Color(0.2, 0.18, 0.16))
	_glow = _mat(Color(1.0, 0.55, 0.2), 0.8, 2.5)
	var pole := _mesh(_cyl(0.12, 0.16, 2.6), wood)
	_put(_mound, pole, 0.0, 0.0, 1.3)
	var skull := _mesh(SphereMesh.new(), _mat(Color(0.8, 0.76, 0.66)))
	(skull.mesh as SphereMesh).radius = 0.22
	(skull.mesh as SphereMesh).height = 0.4
	_put(_mound, skull, 0.0, 0.0, 2.7)
	for i in 3:
		var ang := TAU * i / 3.0 + 0.4
		var tent := _mesh(_cyl(0.0, 1.35, 1.9, 4), hide)
		_put(_decor, tent, cos(ang) * 3.4, sin(ang) * 3.4, 0.95)
		tent.rotation.y = ang + PI * 0.25
	# tulisija
	for i in 8:
		var a := TAU * i / 8.0
		var st := _mesh(SphereMesh.new(), stone)
		(st.mesh as SphereMesh).radius = 0.2
		(st.mesh as SphereMesh).height = 0.28
		_put(_decor, st, 1.6 + cos(a) * 0.55, sin(a) * 0.55, 0.1)
	var flame := _mesh(_cyl(0.0, 0.3, 0.7, 6), _glow)
	_put(_decor, flame, 1.6, 0.0, 0.4)
	for i in 3:
		var log := _mesh(_cyl(0.1, 0.1, 1.2, 6), wood)
		_put(_decor, log, 1.6 + cos(float(i) * 2.1) * 1.9, sin(float(i) * 2.1) * 1.9, 0.12)
		log.rotation = Vector3(0, float(i) * 1.1, PI * 0.5)
	_light(Color(1.0, 0.6, 0.25), 2.6, 11.0, 1.2)
	_fire.position.x = 1.6


## Seitit ja kotelot: valkoharmaat kotelot ja lattialle levinnyt seitti.
func _build_web() -> void:
	var cocoon := _mat(Color(0.72, 0.72, 0.68), 0.8)
	_glow = _mat(Color(0.55, 0.62, 0.5), 0.8, 0.35)
	var core := _mesh(SphereMesh.new(), _glow)
	(core.mesh as SphereMesh).radius = 0.7
	(core.mesh as SphereMesh).height = 2.2
	_put(_mound, core, 0.0, 0.0, 1.1)
	var web := _mat(Color(0.9, 0.9, 0.88, 0.35), 1.0)
	web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	web.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 4:
		var disc := _mesh(_cyl(PLATFORM_R * 0.7 - float(i) * 0.6, PLATFORM_R * 0.7 - float(i) * 0.6, 0.02, 12), web)
		_put(_decor, disc, 0.0, 0.0, 0.05 + float(i) * 0.01)
	for i in 6:
		var ang := TAU * i / 6.0 + _rng.randf() * 0.4
		var rr := _rng.randf_range(2.0, 3.8)
		var cc := _mesh(SphereMesh.new(), cocoon)
		(cc.mesh as SphereMesh).radius = _rng.randf_range(0.28, 0.45)
		(cc.mesh as SphereMesh).height = _rng.randf_range(1.0, 1.7)
		_put(_decor, cc, cos(ang) * rr, sin(ang) * rr, (cc.mesh as SphereMesh).height * 0.5)
	_light(Color(0.6, 0.8, 0.65), 0.35, 6.0, 1.4)


## Luut ja oljet: luukasa keskellä, olkipedit ja kallot.
func _build_bones() -> void:
	var bone := _mat(Color(0.8, 0.76, 0.64))
	var straw := _mat(Color(0.55, 0.45, 0.22))
	_glow = _mat(Color(0.8, 0.25, 0.15), 0.8, 0.6)
	for i in 10:
		var ang := _rng.randf() * TAU
		var rr := _rng.randf_range(0.0, 0.8)
		var b := _mesh(_cyl(0.07, 0.09, _rng.randf_range(0.9, 1.5), 6), bone)
		_put(_mound, b, cos(ang) * rr, sin(ang) * rr, 0.65 + _rng.randf() * 0.4)
		b.rotation = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf() * TAU, _rng.randf_range(-1.0, 1.0))
	var ember := _mesh(SphereMesh.new(), _glow)
	(ember.mesh as SphereMesh).radius = 0.18
	(ember.mesh as SphereMesh).height = 0.3
	_put(_mound, ember, 0.0, 0.0, 0.15)
	for i in 4:
		var ang2 := TAU * i / 4.0 + 0.5
		var bed := _mesh(_cyl(1.0, 1.15, 0.22, 10), straw)
		_put(_decor, bed, cos(ang2) * 3.1, sin(ang2) * 3.1, 0.11)
	for i in 6:
		var ang3 := _rng.randf() * TAU
		var rr3 := _rng.randf_range(1.8, 4.2)
		var sk := _mesh(SphereMesh.new(), bone)
		(sk.mesh as SphereMesh).radius = 0.2
		(sk.mesh as SphereMesh).height = 0.34
		_put(_decor, sk, cos(ang3) * rr3, sin(ang3) * rr3, 0.15)
	_light(Color(0.9, 0.3, 0.2), 0.8, 7.0, 0.8)


## Kivet: seisovat kivet kehässä ja kiviröykkiö keskellä.
func _build_stones() -> void:
	var rock := _mat(Color(0.24, 0.22, 0.2))
	_glow = _mat(Color(0.45, 0.4, 0.34), 0.9, 0.05)
	for i in 4:
		var c := _mesh(BoxMesh.new(), rock if i % 2 == 0 else _glow)
		var sz := 1.4 - float(i) * 0.25
		(c.mesh as BoxMesh).size = Vector3(sz, 0.6, sz * 0.9)
		_put(_mound, c, 0.0, 0.0, 0.3 + float(i) * 0.55)
		c.rotation.y = float(i) * 0.7
	for i in 7:
		var ang := TAU * i / 7.0
		var st := _mesh(BoxMesh.new(), rock)
		(st.mesh as BoxMesh).size = Vector3(0.7, _rng.randf_range(1.6, 2.6), 0.5)
		_put(_decor, st, cos(ang) * 3.6, sin(ang) * 3.6, (st.mesh as BoxMesh).size.y * 0.5)
		st.rotation = Vector3(_rng.randf_range(-0.08, 0.08), ang, _rng.randf_range(-0.08, 0.08))


## Pesäkuoppa: oksista ja luista tehty kehä, jossa munia.
func _build_roost() -> void:
	var twig := _mat(Color(0.3, 0.22, 0.14))
	var bone := _mat(Color(0.78, 0.74, 0.62))
	_glow = _mat(Color(0.85, 0.8, 0.65), 0.7, 0.4)
	for i in 14:
		var ang := TAU * i / 14.0
		var tw := _mesh(_cyl(0.07, 0.09, 1.6, 5), twig if i % 3 != 0 else bone)
		_put(_decor, tw, cos(ang) * 2.0, sin(ang) * 2.0, 0.4)
		tw.rotation = Vector3(PI * 0.5 + 0.3, 0, 0)
		tw.rotation.y = -ang
	for i in 3:
		var egg := _mesh(SphereMesh.new(), _glow)
		(egg.mesh as SphereMesh).radius = 0.4
		(egg.mesh as SphereMesh).height = 0.75
		var a2 := TAU * i / 3.0
		_put(_mound, egg, cos(a2) * 0.55, sin(a2) * 0.55, 0.38)
	_light(Color(0.9, 0.7, 0.45), 0.5, 6.0, 1.0)


## Pelaajan isku osuu pesään.
func hit(damage: float) -> void:
	if is_destroyed:
		return
	hp -= damage
	Fx.shake.emit(0.05, 0.1)
	_mound.scale = Vector3(1.08, 0.92, 1.08)
	create_tween().tween_property(_mound, "scale", Vector3.ONE * clampf(0.4 + hp / max_hp * 0.6, 0.4, 1.0), 0.2)
	_glow.emission_energy_multiplier = 2.0
	create_tween().tween_property(_glow, "emission_energy_multiplier", _glow_base, 0.3)
	if hp <= 0.0:
		is_destroyed = true
		var tw := create_tween()
		tw.tween_property(_mound, "scale", Vector3(1.0, 0.15, 1.0), 0.6)
		if _fire != null:
			tw.tween_property(_fire, "light_energy", 0.0, 0.6)
		(get_child(0) as CollisionShape3D).disabled = true
		destroyed.emit(self)


func show_destroyed() -> void:
	is_destroyed = true
	_mound.scale = Vector3(1.0, 0.15, 1.0)
	_glow.emission_energy_multiplier = 0.0
	if _fire != null:
		_fire.light_energy = 0.0
	(get_child(0) as CollisionShape3D).disabled = true


const inspect_kind := "nest"


func appraise_lines(level: int) -> Array:
	var lines: Array = ["Pesä"]
	if is_destroyed:
		lines.append("Tuhottu. Se ei enää tuota asukkaita.")
		return lines
	if level >= 2:
		lines.append("Kestävyys  %d / %d" % [maxf(hp, 0.0), max_hp])
	if level >= 3:
		var st: Dictionary = GameState.world.nest(GameState.world.current_region, nest_id) if GameState.world != null else {}
		var fid := Factions.of(species)
		lines.append("Ryhmittymä: %s   ·   asukkaita noin %d / %d" % [str(Factions.cfg()["factions"][fid]["name"]) if fid != "" else "?", int(round(float(st.get("pop", 0.0)))), int(st.get("cap", 0))])
	if level >= 4:
		lines.append("Tuhoaminen palkitsee aarteella. Vartijat puolustavat sitä.")
	return lines
