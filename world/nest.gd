class_name Nest
extends StaticBody3D
## Pesä: kohde, jonka pelaaja voi tuhota. Tuhottu pesä ei enää tuota asukkaita, ja siitä saa palkinnon.

signal destroyed(nest: Nest)
signal cue_emitted(kind: String)   # varoitusvihje (ääni, pöly, tärinä), ennen kuin väijytys tai herääminen laukeaa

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
var residents: Array = []           # pesän asukkaat (Enemy), joita tyylin kohtaaminen ohjaa
var triggered := false
var _cue_t := 0.0
var _enc: Dictionary = {}          # kohtaamisen asetukset (ecology.json -> nest_styles)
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
	_enc = DataDB.ecology.get("nest_styles", {}).get(style, {})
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
	_remains()
	_settle()
	_seams()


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
		# lattia osan pohjan alueelta useasta pisteestä (core/placement.gd), osa upotetaan muutaman sentin
		var rad := 0.3
		if mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
			var sz := (mi as MeshInstance3D).mesh.get_aabb().size
			rad = clampf(maxf(sz.x, sz.z) * 0.4, 0.1, 1.2)
		var hs := Placement.heights(ground, global_position.x + lx, global_position.z + lz, rad)
		var ry := Placement.rest_y(hs)
		gy = (ry if ry != -INF else global_position.y) - global_position.y
	mi.position = Vector3(lx, gy + lift, lz)
	parent.add_child(mi)
	# lattialla lepäävä osa (pohja alle 25 cm lattiasta) merkitään testattavaksi (tests/test_placement.gd)
	var half_h := 0.0
	if mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
		half_h = (mi as MeshInstance3D).mesh.get_aabb().size.y * 0.5 * mi.scale.y
	if lift - half_h < 0.25:
		mi.set_meta("grounded", true)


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


## Asettaa lattialla lepäävät osat uudelleen niiden todellisen (kierron jälkeisen) pohjan mukaan: pohja lattian keskiarvoon miinus upotus.
func _settle() -> void:
	if not ground.is_valid():
		return
	for root in [_mound, _decor]:
		for n in root.get_children():
			var node := n as Node3D
			if node == null or not node.has_meta("grounded"):
				continue
			var bb := _bounds_of(node)
			if bb.size == Vector3.ZERO:
				continue
			var c := bb.get_center()
			var hs := Placement.heights(ground, c.x, c.z, clampf(minf(bb.size.x, bb.size.z) * 0.4, 0.05, 1.2))
			var ry := Placement.rest_y(hs)
			if ry == -INF:
				continue
			node.global_position.y += ry - bb.position.y


func _bounds_of(node: Node3D) -> AABB:
	var bb := AABB()
	var first := true
	var meshes: Array = [node] if node is MeshInstance3D else []
	meshes.append_array(node.find_children("*", "MeshInstance3D", true, false))
	for mi in meshes:
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		bb = b if first else bb.merge(b)
		first = false
	return bb


## Siirtymävyöhyke: pesän alusta sulautuu kallioon irtokivillä ja kosketusvarjolla (docs/style.md).
func _seams() -> void:
	if not ground.is_valid():
		return
	var floor_p: Vector3 = ground.call(global_position.x, global_position.z)
	if floor_p.y == -INF:
		return
	var local := Vector3(0, floor_p.y - global_position.y, 0)
	Seams.contact_shadow(_decor, local, 2.4, 0.45)
	var kind := "moss" if style in ["web", "roost"] else ("debris" if style in ["camp", "bones"] else "rock")
	Seams.scatter(_decor, floor_p, PLATFORM_R + 1.6, PLATFORM_R - 1.2, ground, hash(nest_id + style), kind, 26)


## Ympäristökerronta: tilasta näkee, kuka siellä asuu ja mitä se tekee (saaliin jäänteet, varastot, kääreet, kivenmurut).
func _remains() -> void:
	var bone := _mat(Color(0.78, 0.74, 0.62))
	match style:
		"camp":
			# varasto: laatikoita ja säkkejä sekä teurastettu saalis
			var crate := load("res://assets/village/Prop_Crate.gltf") as PackedScene
			for i in 3:
				if crate == null:
					break
				var c := crate.instantiate() as Node3D
				c.scale = Vector3.ONE * 0.7
				_put(_decor, c, -3.8 + float(i) * 0.5, 2.2 - float(i) * 0.4, 0.0)
				c.rotation.y = _rng.randf() * TAU
			for i in 3:
				var sack := _mesh(SphereMesh.new(), _mat(Color(0.5, 0.42, 0.3)))
				(sack.mesh as SphereMesh).radius = 0.3
				(sack.mesh as SphereMesh).height = 0.5
				_put(_decor, sack, -2.6 + float(i) * 0.45, 3.2, 0.25)
			for i in 4:
				var b := _mesh(_cyl(0.05, 0.06, 0.7, 5), bone)
				_put(_decor, b, _rng.randf_range(-3.5, 0.5), _rng.randf_range(-3.5, -1.0), 0.15)
				b.rotation = Vector3(PI * 0.5, _rng.randf() * TAU, 0)
		"web":
			# kääritty saalis lattialla ja luita kääreiden vieressä
			var wrap := _mat(Color(0.8, 0.8, 0.76))
			for i in 3:
				var w := _mesh(SphereMesh.new(), wrap)
				(w.mesh as SphereMesh).radius = 0.3
				(w.mesh as SphereMesh).height = 1.5
				_put(_decor, w, -3.0 + float(i) * 1.1, -3.4, 0.2)
				w.rotation = Vector3(PI * 0.5, _rng.randf() * TAU, 0)
				var b2 := _mesh(_cyl(0.04, 0.05, 0.5, 5), bone)
				_put(_decor, b2, -3.0 + float(i) * 1.1 + 0.4, -3.2, 0.25)
				b2.rotation = Vector3(PI * 0.5, 0.6, 0)
		"bones":
			# isoja luita ja nahkojen jäänteitä: iso peto syö täällä
			for i in 5:
				var rib := _mesh(_cyl(0.05, 0.06, 1.3, 5), bone)
				_put(_decor, rib, _rng.randf_range(-4.5, 4.5), _rng.randf_range(-4.5, 4.5), 0.5)
				rib.rotation = Vector3(_rng.randf_range(0.4, 1.2), _rng.randf() * TAU, 0)
		"stones":
			# kivenmuruja ja louhitun kiven kasa: paikka, jossa kivi on työstetty
			var rock := _mat(Color(0.22, 0.2, 0.18))
			for i in 9:
				var ch := _mesh(BoxMesh.new(), rock)
				(ch.mesh as BoxMesh).size = Vector3(_rng.randf_range(0.2, 0.5), _rng.randf_range(0.15, 0.35), _rng.randf_range(0.2, 0.45))
				_put(_decor, ch, _rng.randf_range(-4.5, 4.5), _rng.randf_range(-4.5, 4.5), 0.12)
				ch.rotation.y = _rng.randf() * TAU
		"roost":
			# saaliin luita ja höyheniä pesän ympärillä
			for i in 6:
				var rb := _mesh(_cyl(0.04, 0.05, 0.8, 5), bone)
				_put(_decor, rb, _rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0), 0.1)
				rb.rotation = Vector3(PI * 0.5, _rng.randf() * TAU, 0)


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
		for e in residents:
			if is_instance_valid(e) and (e as Enemy).ambusher:
				(e as Enemy).spring()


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


# --- Kohtaaminen: pesä on tilanne, ei koriste ------------------------------------------------
# Pesän tyyli määrää, miten asukkaat puolustavat kotiaan (ecology.json -> nest_styles):
#   ambush: asukkaat piilossa ja hyökkäävät yhtäkkiä, kun pelaaja astuu sisään (trigger_radius), mutta varoitusvihjeet kuuluvat jo ennen (warn_radius)
#   sleep: asukkaat nukkuvat (huomaavat huonosti; hiipimällä pääsee pitkälle)
#   dormant: asukkaat seisovat liikkumatta kuin kiveä, kunnes pelaaja tulee liian lähelle
#   alarm: ensimmäisen huomio hälyttää koko pesän
# Tuhottu pesä ei enää väijytä eikä varoita.

## Asettaa asukkaan tyylin mukaiseen alkutilaan.
func configure(e: Enemy, is_guard: bool) -> void:
	if is_destroyed or e == null:
		return
	if not residents.has(e):
		residents.append(e)
	if bool(_enc.get("ambush", false)) and not triggered:
		e.hide_for_ambush()
	elif bool(_enc.get("sleep", false)):
		e.sleeping = true
	elif bool(_enc.get("dormant", false)) and not triggered:
		e.dormant = true


func _physics_process(delta: float) -> void:
	if is_destroyed or _enc.is_empty():
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null:
		return
	var flat := Vector2(pl.global_position.x - global_position.x, pl.global_position.z - global_position.z).length()
	var vertical := absf(pl.global_position.y - global_position.y)
	if vertical > 6.0:
		return
	_cue_t -= delta
	var warn := float(_enc.get("warn_radius", 0.0))
	if warn > 0.0 and flat < warn and flat > float(_enc.get("trigger_radius", 0.0)) and _cue_t <= 0.0 and not triggered:
		_cue_t = 3.2
		_emit_cue()
	var trig := float(_enc.get("trigger_radius", 0.0))
	if trig > 0.0 and flat < trig and not triggered:
		_trigger()


func _emit_cue() -> void:
	var kind := str(_enc.get("cue", ""))
	cue_emitted.emit(kind)
	match kind:
		"skitter", "rustle":
			Sfx.play("dodge")        # hento kahina seinillä
			_dust(Color(0.8, 0.8, 0.75, 0.5))
		"rumble":
			Fx.shake.emit(0.04, 0.5)
			Sfx.play("step")
			_dust(Color(0.45, 0.4, 0.35, 0.6))
		"snore":
			Sfx.play("eat")          # matala rahina
		"crackle":
			Sfx.play("swing")        # nuotion rätinä, liikettä
	if _fire != null and kind in ["crackle", "snore"]:
		var tw := create_tween()
		tw.tween_property(_fire, "light_energy", _fire.light_energy * 1.6, 0.15)
		tw.tween_property(_fire, "light_energy", _fire.light_energy, 0.4)


## Pieni pölypilvi katosta: näkyvä vihje (esim. väijytyksestä).
func _dust(col: Color) -> void:
	var p := GPUParticles3D.new()
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, -1, 0)
	mat.spread = 25.0
	mat.initial_velocity_min = 0.3
	mat.initial_velocity_max = 0.8
	mat.gravity = Vector3(0, -0.8, 0)
	mat.scale_min = 0.05
	mat.scale_max = 0.12
	mat.color = col
	p.process_material = mat
	var qm := SphereMesh.new()
	qm.radius = 0.5
	qm.height = 1.0
	p.draw_pass_1 = qm
	p.amount = 24
	p.lifetime = 1.6
	p.one_shot = true
	p.emitting = true
	p.position = Vector3(_rng.randf_range(-3, 3), 3.5, _rng.randf_range(-3, 3))
	add_child(p)
	get_tree().create_timer(2.2).timeout.connect(p.queue_free)


func _trigger() -> void:
	triggered = true
	cue_emitted.emit("trigger")
	for e in residents:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.is_dead:
			continue
		var delay := _rng.randf_range(0.05, 0.7)
		if en.ambusher:
			get_tree().create_timer(delay).timeout.connect(func() -> void:
				if is_instance_valid(en):
					en.spring())
		elif en.dormant:
			get_tree().create_timer(delay).timeout.connect(func() -> void:
				if is_instance_valid(en):
					en.wake()
					en.alarmed())
