class_name Nest
extends StaticBody3D
## Pesä: kohde, jonka pelaaja voi tuhota. Tuhottu pesä ei enää tuota asukkaita, ja siitä saa palkinnon.

signal destroyed(nest: Nest)
signal cue_emitted(kind: String)   # varoitusvihje (ääni, pöly, tärinä), ennen kuin väijytys tai herääminen laukeaa

const ALARM_LEAD := 0.8

var nest_id := ""
var species := ""
var hp := 45.0
var max_hp := 45.0
var is_destroyed := false
var abandoned := false         # hylätty pesä: ei asukkaita, ei tulta; ympäristökerrontaa ja riskialtis lepopaikka
var zones: Array = []          # vyöhykkeet pesän paikallisessa tasossa: [{kind, off: [dx, dz]}] (makuu, vartio, ruoka, jätökset)
var style := "camp"            # lajikohtainen ulkoasu (data/ecology.json -> nest_style)
var den_data: Dictionary = {}  # pesäkohtainen rakenne (data/regions.json -> nests[].den), vain pesäluokan itsensä käyttöön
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
var org: Dictionary = {}           # pesäluokka ja hälytysportaat (core/organization.gd, data/organization.json)
var _full := false                 # koko pesä hälytetty (porras 5)
var _roused_t := 0.0               # asukas kaatui taistelussa: pesä valvoo, uusi huomio nostaa koko pesän (luokan mukaan)
var _reinf_cd := 0.0
var _calm_t := 0.0
var _engaged: Array = []           # asukkaat, joiden huomio aloitti nykyisen kohtaamisen
var _losses := 0                    # asukkaat, jotka pelaaja on kaatanut pesän ollessa valppaana: kolmas ei tule yksin
var _loss_t := 0.0
var _squad_told := false
var _sent: Array = []              # pesän lähettämät (tutkimaan tai avuksi): niiden huomio ei värvää lisää
const PLATFORM_R := 5.5
const Silk := preload("res://world/silk.gd")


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
	if org.is_empty():
		org = Organization.tier_of("", nest_id, 6.0)
	Events.enemy_died.connect(_org_resident_died)
	_build_den()


## Pesän ulkoasu ja rakenne. Perusluokka on vain koti-ankkuri (paikka, asukkaat, kestävyys, vihjeet); jokainen uusi pesä on oma luokkansa
## (`world/dens/`), joka ylikirjoittaa tämän eikä jaa muiden pesien geometriaa tai scenea (docs/core/decisions.md: pesä on elämäntavan jälki).
## Tämä oletus on vanhojen alueiden alustapesiä varten (lajikohtainen tyyli) ja uusitaan alue kerrallaan.
func _build_den() -> void:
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
	_zone_props()
	if abandoned:
		_go_cold()
	_settle()
	_seams()


## Pesän aarteen paikka (oletus: ankkurin vieressä).
func reward_point() -> Vector3:
	return global_position + Vector3(0.0, 0.0, 1.8)


## Pisteet, joihin pelaajan isku voi osua tuhotakseen pesän (oletus: ankkuri). Hajautetut pesät palauttavat omat osansa.
func hit_points() -> Array:
	return [global_position]


## Asettaa osan lattialle jalanjäljen mukaan (kalteva kohta: korkein piste, jolloin osa uppoaa matalammalta puolelta eikä leiju).
func settle_part(n: Node3D) -> void:
	if ground.is_valid() and n.is_inside_tree():
		Placement.settle_node(n, ground, 1.0, INF, true)   # tasapainotettu: rinteessä ilmaa ja upotusta enintään puolet korkeuserosta


## Maailman xz-piste lattialle pesän paikallisessa koordinaatistossa (apu pesäluokille).
func _floor_local(x: float, z: float) -> Vector3:
	if ground.is_valid():
		var g: Vector3 = ground.call(x, z)
		if g.y != -INF:
			return to_local(g)
	return to_local(Vector3(x, global_position.y, z))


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
		if mi.has_meta("radius"):
			rad = clampf(float(mi.get_meta("radius")) * 0.8, 0.1, 1.2)
		elif mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
			var sz := (mi as MeshInstance3D).mesh.get_aabb().size
			rad = clampf(maxf(sz.x, sz.z) * 0.4, 0.1, 1.2)
		var hs := Placement.heights(ground, global_position.x + lx, global_position.z + lz, rad)
		var ry := Placement.rest_y(hs)
		gy = (ry if ry != -INF else global_position.y) - global_position.y
	mi.position = Vector3(lx, gy + lift, lz)
	if lift > 0.15:
		mi.set_meta("stacked", true)   # tarkoituksella päällekkäin (kasa, tukit): tukena ovat muut osat, ei lattia (proppitarkistus ei vaadi lattiakosketusta)
	parent.add_child(mi)
	# lattialla lepäävä osa (pohja alle 25 cm lattiasta) merkitään testattavaksi (tests/test_placement.gd)
	var half_h := 0.0
	if mi.has_meta("height"):
		half_h = 0.0   # mallin origo on pohjassa (PropKit)
	elif mi is MeshInstance3D and (mi as MeshInstance3D).mesh != null:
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


## Malli roolista (data/props.json); koko metreinä. Pesän osat käyttävät valmiita malleja, vain puuttuvat roolit ovat primitiivejä.
func _prop(role: String, size: float, mode := "height", stretch := Vector3.ONE) -> Node3D:
	return PropKit.make(role, _rng, size, mode, stretch)


## Leiri: totemi keskellä, tulisija, teltat ja tukkipenkit.
func _build_camp() -> void:
	_glow = _mat(Color(1.0, 0.55, 0.2), 0.8, 2.5)
	var totem := _prop("pole", 0.9, "width", Vector3(0.8, 2.8, 0.7))   # pystyyn nostettu kivi totemina (kivikitti vain raunioissa, decisions.md 5.12.)
	_put(_mound, totem, 0.0, 0.0)
	var th := float(totem.get_meta("height")) if totem.has_meta("height") else 2.6
	_put(_mound, _prop("skull", 0.4), 0.0, 0.0, th)
	for i in 3:
		var ang := TAU * i / 3.0 + 0.4
		var tent := _prop("hide_shelter", 2.0, "width")
		_put(_decor, tent, cos(ang) * 3.4, sin(ang) * 3.4)
		tent.rotation.y = ang + PI * 0.5   # aukko kohti nuotiota
	# tulisija
	for i in 8:
		var a := TAU * i / 8.0
		_put(_decor, _prop("pebble", 0.4, "width"), 1.6 + cos(a) * 0.55, sin(a) * 0.55)
	_put(_decor, PropKit.make("flame", _rng, 0.8, "height", Vector3.ONE, _glow), 1.6, 0.0, 0.1)
	for i in 3:
		var seat := _prop("rock", 0.9, "width", Vector3(1.0, 0.45, 0.6))   # istuinkivet nuotion ympärillä
		_put(_decor, seat, 1.6 + cos(float(i) * 2.1) * 1.9, sin(float(i) * 2.1) * 1.9)
		seat.rotation.y = float(i) * 1.1
	_light(Color(1.0, 0.6, 0.25), 2.6, 11.0, 1.2)
	_fire.position.x = 1.6
	Sfx.attach_loop("fire_loop", self, Vector3(1.6, 0.6, 0.0))   # nuotion ääni kuuluu vain lähellä


## Seitit ja kotelot: kotelot ja lattialle levinnyt seitti.
func _build_web() -> void:
	_glow = _mat(Color(0.55, 0.62, 0.5), 0.8, 0.35)
	_put(_mound, PropKit.make("cocoon", _rng, 2.4, "height", Vector3(1.4, 1.0, 1.4), _glow), 0.0, 0.0)
	for i in 2:
		_put(_decor, PropKit.make("web_mat", _rng, (PLATFORM_R * 0.7 - float(i) * 0.6) * 2.0), 0.0, 0.0, 0.03 + float(i) * 0.012)
	for i in 6:
		var ang := TAU * i / 6.0 + _rng.randf() * 0.4
		var rr := _rng.randf_range(2.0, 3.8)
		_put(_decor, _prop("cocoon", _rng.randf_range(1.0, 1.7)), cos(ang) * rr, sin(ang) * rr)
	# kallioon kiinni kudotut verkot pesäalustan reunoille ja pari lattiaseittiä
	_spin_rock_webs()
	for i in 2:
		var ma := _rng.randf() * TAU
		var mr := _rng.randf_range(2.0, PLATFORM_R + 1.0)
		_put(_decor, PropKit.make("web_mat", _rng, _rng.randf_range(2.0, 3.6)), cos(ma) * mr, sin(ma) * mr, 0.05 + float(i) * 0.01)
	_light(Color(0.6, 0.8, 0.65), 0.35, 6.0, 1.4)


func _spin_rock_webs() -> void:
	var region := get_parent() as Region
	if region == null or region.cave == null or not ground.is_valid():
		return
	var silk := Silk.new(region.cave, global_position, PLATFORM_R + 10.0, _rng)
	for i in 4:
		var a := TAU * float(i) / 4.0 + _rng.randf() * 0.8
		var g: Vector3 = ground.call(global_position.x + cos(a) * PLATFORM_R * 0.8, global_position.z + sin(a) * PLATFORM_R * 0.8)
		if g.y != -INF:
			silk.spin(g)
	var mat := _mat(Color(0.72, 0.74, 0.76), 0.9, 0.1)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.45
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := silk.mesh(mat)
	if node != null:
		node.top_level = true   # the threads are in world coordinates
		_decor.add_child(node)


## Luut ja oljet: luukasa keskellä, olkipedit ja kallot.
func _build_bones() -> void:
	_glow = _mat(Color(0.8, 0.25, 0.15), 0.8, 0.6)
	for i in 10:
		var ang := _rng.randf() * TAU
		var rr := _rng.randf_range(0.0, 0.8)
		var b := _prop("bone", _rng.randf_range(0.9, 1.5), "width")
		_put(_mound, b, cos(ang) * rr, sin(ang) * rr, _rng.randf() * 0.2)
		b.rotation = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf() * TAU, _rng.randf_range(-1.0, 1.0))
	_put(_mound, PropKit.make("ember", _rng, 0.4, "height", Vector3.ONE, _glow), 0.0, 0.0)
	for i in 4:
		var ang2 := TAU * i / 4.0 + 0.5
		var bed := _prop("straw_pile", 1.8, "width")
		_put(_decor, bed, cos(ang2) * 3.1, sin(ang2) * 3.1)
		bed.rotation.y = ang2
	for i in 6:
		var ang3 := _rng.randf() * TAU
		var rr3 := _rng.randf_range(1.8, 4.2)
		_put(_decor, _prop("skull", 0.3), cos(ang3) * rr3, sin(ang3) * rr3)
	_light(Color(0.9, 0.3, 0.2), 0.8, 7.0, 0.8)


## Kivet: seisovat kivet kehässä ja kiviröykkiö keskellä.
func _build_stones() -> void:
	_glow = _mat(Color(0.45, 0.4, 0.34), 0.9, 0.05)
	for i in 4:
		var c := _prop("rock", 1.5 - float(i) * 0.3, "width", Vector3(1.0, 0.55, 1.0))
		_put(_mound, c, 0.0, 0.0, float(i) * 0.5)
		c.rotation.y = float(i) * 0.7
	for i in 7:
		var ang := TAU * i / 7.0
		var st := _prop("rock", 0.8, "width", Vector3(0.9, _rng.randf_range(2.0, 3.2), 0.7))
		_put(_decor, st, cos(ang) * 3.6, sin(ang) * 3.6)
		st.rotation = Vector3(_rng.randf_range(-0.08, 0.08), ang, _rng.randf_range(-0.08, 0.08))


## Pesäkuoppa: oksista ja luista tehty kehä, jossa munia.
func _build_roost() -> void:
	_glow = _mat(Color(0.85, 0.8, 0.65), 0.7, 0.4)
	for i in 14:
		var ang := TAU * i / 14.0
		var tw := _prop("branch" if i % 3 != 0 else "bone", 0.9 if i % 3 != 0 else 1.6, "width")   # kehä luukasoista ja luista
		_put(_decor, tw, cos(ang) * 2.0, sin(ang) * 2.0)
		if i % 3 == 0:
			tw.rotation = Vector3(PI * 0.5 + 0.3, 0, 0)
			tw.set_meta("grounded", true)
		tw.rotation.y = -ang   # kallistettu osa asetetaan lattiaan kierron jälkeisen pohjan mukaan (_settle)
	for i in 3:
		var a2 := TAU * i / 3.0
		_put(_mound, PropKit.make("egg", _rng, 0.8, "height", Vector3.ONE, _glow), cos(a2) * 0.55, sin(a2) * 0.55)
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
			if not Placement.settle_node(node, ground, 1.2, 0.45):
				node.queue_free()   # alustan reunalla jyrkkä lattia: osa jätetään pois (ei leijuntaa)


## Siirtymävyöhyke: pesän alusta sulautuu kallioon irtokivillä ja kosketusvarjolla (docs/core/style.md).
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
	match style:
		"camp":
			# varasto: säkkejä ja saviastioita (ei laatikoita: ne olivat liian hienoja ja menivät päällekkäin) sekä teurastettu saalis
			for i in 5:
				var sa := 3.54 + (float(i) - 2.0) * 0.17   # säkit teltta-aukkojen välissä (teltat 0,4 / 2,5 / 4,6 rad): eivät leikkaa telttoja
				var sr := 4.5 + float(i % 2) * 0.55
				_put(_decor, _prop("sack", 0.5), cos(sa) * sr, sin(sa) * sr)
			for i in 4:
				var b := _prop("bone", 0.7, "width")
				_put(_decor, b, _rng.randf_range(-3.5, 0.5), _rng.randf_range(-3.5, -1.0), 0.05)
				b.rotation.y = _rng.randf() * TAU
		"web":
			# kääritty saalis lattialla ja luita kääreiden vieressä
			for i in 3:
				var w := _prop("cocoon", 1.5)
				_put(_decor, w, -3.0 + float(i) * 1.1, -3.4, 0.3)
				w.rotation = Vector3(PI * 0.5, _rng.randf() * TAU, 0)
				w.set_meta("grounded", true)
				var b2 := _prop("bone", 0.5, "width")
				_put(_decor, b2, -3.0 + float(i) * 1.1 + 0.4, -3.2, 0.05)
				b2.rotation.y = 0.6
		"bones":
			# isoja luita ja nahkojen jäänteitä: iso peto syö täällä
			for i in 5:
				var rib := _prop("bone", 1.3, "width")
				_put(_decor, rib, _rng.randf_range(-4.5, 4.5), _rng.randf_range(-4.5, 4.5), 0.1)
				rib.rotation = Vector3(_rng.randf_range(0.0, 0.5), _rng.randf() * TAU, 0)
		"stones":
			# kivenmuruja ja louhitun kiven kasa: paikka, jossa kivi on työstetty
			for i in 9:
				var ch := _prop("pebble", _rng.randf_range(0.3, 0.55), "width")
				_put(_decor, ch, _rng.randf_range(-4.5, 4.5), _rng.randf_range(-4.5, 4.5))
				ch.rotation.y = _rng.randf() * TAU
		"roost":
			# saaliin luita pesän ympärillä
			for i in 6:
				var rb := _prop("bone", 0.8, "width")
				_put(_decor, rb, _rng.randf_range(-4.0, 4.0), _rng.randf_range(-4.0, 4.0), 0.05)
				rb.rotation.y = _rng.randf() * TAU


## Solmut, joita isku ja tuhoutuminen skaalaavat. Oletus: pesän ydin. Hajautettu pesä (petipaikat salin laidoilla) skaalaa jokaisen paikan omassa pisteessään:
## koko ytimen skaalaus veisi paikat kohti salin keskustaa (F8 13:54:17: teltat siirtyivät lyödessä).
func _pulse_nodes() -> Array:
	return [_mound]


## Pelaajan isku osuu pesään.
func hit(damage: float) -> void:
	if is_destroyed:
		return
	hp -= damage
	Fx.shake.emit(0.05, 0.1)
	var hit_s := Vector3.ONE * clampf(0.4 + hp / max_hp * 0.6, 0.4, 1.0)
	for pn in _pulse_nodes():
		pn.scale = Vector3(1.08, 0.92, 1.08)
		create_tween().tween_property(pn, "scale", hit_s, 0.2)
	_glow.emission_energy_multiplier = 2.0
	create_tween().tween_property(_glow, "emission_energy_multiplier", _glow_base, 0.3)
	if hp <= 0.0:
		is_destroyed = true
		var tw := create_tween()
		for pn in _pulse_nodes():
			tw.parallel().tween_property(pn, "scale", Vector3(1.0, 0.15, 1.0), 0.6)
		if _fire != null:
			tw.tween_property(_fire, "light_energy", 0.0, 0.6)
		tw.tween_callback(_collapse_to_remains)
		_glow.emission_energy_multiplier = 0.0
		(get_child(0) as CollisionShape3D).disabled = true
		destroyed.emit(self)
		for e in residents:
			if is_instance_valid(e) and (e as Enemy).ambusher:
				(e as Enemy).spring()


## Vyöhykkeiden esineet: makuupaikka, ruokavarasto ja tähteet, jätökset (sijoitus kammion muodon mukaan).
func _zone_props() -> void:
	for z in zones:
		var o: Array = z["off"]
		var lx := float(o[0])
		var lz := float(o[1])
		match str(z["kind"]):
			"lying":
				var beds := 2 if style == "camp" else 1
				for i in beds:
					var role := "straw_pile" if style in ["camp", "bones"] else ("cocoon" if style == "web" else "egg")
					var b := _prop(role, 1.4 if role == "straw_pile" else 1.0, "width" if role == "straw_pile" else "height")
					var bx := lx + float(i) * 0.9
					var bz := lz + float(i) * 0.6
					if style == "camp" and Vector2(bx - 1.6, bz).length() < 2.6:
						bx = 1.6 + (bx - 1.6 if absf(bx - 1.6) > 0.1 else 1.0) * 2.8 / maxf(Vector2(bx - 1.6, bz).length(), 0.5)   # pois nuotiosta
					_put(_decor, b, bx, bz)
					b.rotation.y = _rng.randf() * TAU
			"food":
				for i in 2:
					_put(_decor, _prop("sack", 0.5), lx + float(i) * 0.5, lz)
				var bn := _prop("bone", 0.6, "width")
				_put(_decor, bn, lx - 0.4, lz + 0.5, 0.05)
				bn.rotation.y = _rng.randf() * TAU
			"waste":
				_put(_decor, PropKit.make("ash", _rng, 1.0), lx, lz)
				for i in 3:
					var sk := _prop("pebble", 0.25, "width")
					_put(_decor, sk, lx + _rng.randf_range(-0.8, 0.8), lz + _rng.randf_range(-0.8, 0.8))


## Hylätty pesä: tuli sammunut, ääni pois, rakenne romahtanut osittain.
func _go_cold() -> void:
	if _fire != null:
		_fire.light_energy = 0.0
		_fire.remove_from_group("light_sources")
	_glow.emission_energy_multiplier = 0.0
	for p in find_children("*", "AudioStreamPlayer3D", true, false):
		p.queue_free()
	for pn in _pulse_nodes():
		pn.scale = Vector3(1.0, 0.6, 1.0)
	(get_child(0) as CollisionShape3D).disabled = true   # hylättyä pesää ei tuhota (ei palkintoa)


## Tuhoutuneen pesän jäänteet: rakenne piiloon ja tilalle palanut laikku ja muutama hajallaan oleva kappale (luu, kivi, oksa), ei litistettyjä paloja eikä hehkua.
## Jäänteet ovat deterministiset pesän paikasta.
var _ruins: Node3D


func _collapse_to_remains() -> void:
	if _ruins != null:
		return
	for pn in _pulse_nodes():
		(pn as Node3D).visible = false
	_ruins = Node3D.new()
	_ruins.name = "Remains"
	add_child(_ruins)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(global_position.x * 10.0), int(global_position.z * 10.0), "remains"])
	var char_mat := StandardMaterial3D.new()
	char_mat.albedo_color = Color(0.08, 0.07, 0.07)
	char_mat.roughness = 1.0
	var pts: Array = hit_points()
	if pts.is_empty():
		pts = [global_position]   # esim. kuilupesällä ei ole omia iskupisteitä
	for hpt in pts:
		var base := to_local(hpt as Vector3)
		var fl := _floor_local(base.x, base.z)
		var scorch := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = rng.randf_range(0.9, 1.4)
		cm.bottom_radius = cm.top_radius
		cm.height = 0.03
		cm.radial_segments = 9
		scorch.mesh = cm
		scorch.material_override = char_mat
		scorch.position = fl + Vector3(0, 0.02, 0)
		scorch.scale = Vector3(rng.randf_range(0.85, 1.2), 1.0, rng.randf_range(0.85, 1.2))
		scorch.rotation.y = rng.randf() * TAU
		_ruins.add_child(scorch)
		for i in rng.randi_range(3, 5):
			var role: String = ["bone", "pebble", "branch", "rock", "bone"][rng.randi() % 5]
			var piece := PropKit.make(role, rng, rng.randf_range(0.18, 0.4) if role != "rock" else 0.35, "width")
			_ruins.add_child(piece)
			var ang := rng.randf() * TAU
			var rr := rng.randf_range(0.5, 1.5)
			var wp := _floor_local(base.x + cos(ang) * rr, base.z + sin(ang) * rr)
			piece.position = wp + Vector3(0, 0.03, 0)
			piece.rotation.y = rng.randf() * TAU
			if ground.is_valid() and is_inside_tree() and not Placement.settle_node(piece, ground, 1.0, 0.2, true):
				piece.queue_free()


func show_destroyed() -> void:
	is_destroyed = true
	_collapse_to_remains()
	_glow.emission_energy_multiplier = 0.0
	if _fire != null:
		_fire.light_energy = 0.0
	(get_child(0) as CollisionShape3D).disabled = true


const inspect_kind := "nest"


func appraise_lines(level: int) -> Array:
	var lines: Array = ["Den"]
	if is_destroyed:
		var n: Dictionary = GameState.world.nest(GameState.world.current_region, nest_id) if GameState.world != null else {}
		match Succession.phase(n):
			"ruin":
				lines.append("Destroyed. Something may move in. A body left here would draw its own kind.")
			"claim":
				lines.append("Destroyed, but claimed: %s scouts are about." % str(DataDB.monsters[str(n["succ"]["claim"])]["name"]))
			_:
				lines.append("Destroyed. It no longer produces inhabitants.")
		return lines
	if level >= 3:
		var st: Dictionary = GameState.world.nest(GameState.world.current_region, nest_id) if GameState.world != null else {}
		var fid := Factions.of(species)
		lines.append("Faction: %s   ·   about %d / %d inhabitants" % [str(Factions.cfg()["factions"][fid]["name"]) if fid != "" else "?", int(round(float(st.get("pop", 0.0)))), int(st.get("cap", 0))])
	if level >= 4:
		lines.append("Once nothing lives in it, it will not stand for long.")
	return lines


# --- Kohtaaminen: pesä on tilanne, ei koriste ------------------------------------------------
# Pesän tyyli määrää, miten asukkaat puolustavat kotiaan (ecology.json -> nest_styles):
#   ambush: asukkaat piilossa ja hyökkäävät yhtäkkiä, kun pelaaja astuu sisään (trigger_radius), mutta varoitusvihjeet kuuluvat jo ennen (warn_radius)
#   sleep: asukkaat nukkuvat (huomaavat huonosti; hiipimällä pääsee pitkälle)
#   dormant: asukkaat seisovat liikkumatta kuin kiveä, kunnes pelaaja tulee liian lähelle
#   alarm: ei enää käytössä (6.12.2026): huomio leviää pesäluokan hälytysportain (data/organization.json, resident_alert)
# Tuhottu pesä ei enää väijytä eikä varoita.

## Asettaa asukkaan tyylin mukaiseen alkutilaan.
func configure(e: Enemy, is_guard: bool) -> void:
	if is_destroyed or e == null:
		return
	if not residents.has(e):
		residents.append(e)
	e.den_node = self   # asukkaan huomio ja taistelun ääni kulkevat pesän kautta (resident_alert, combat_heard)
	if bool(_enc.get("ambush", false)) and not triggered:
		e.hide_for_ambush()
	elif bool(_enc.get("sleep", false)):
		e.sleeping = true
	elif bool(_enc.get("dormant", false)) and not triggered:
		e.dormant = true


func _physics_process(delta: float) -> void:
	_org_tick(delta)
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
	if triggered:
		return
	var warn := float(_enc.get("warn_radius", 0.0))
	var trig := float(_enc.get("trigger_radius", 0.0))
	const CUE_INTERVAL := 3.2
	const WARNING_LEAD := 0.8
	if warn > 0.0 and flat < warn and _cue_t <= 0.0:
		_cue_t = CUE_INTERVAL
		_emit_cue()
	# Fast entry can cross both radii in one frame.
	if trig > 0.0 and flat < trig and not _player_calm(pl) and (warn <= 0.0 or _cue_t <= CUE_INTERVAL - WARNING_LEAD):
		_trigger()


## Just loaded or woke after death: no ambush springs yet.
func _player_calm(pl: Node) -> bool:
	return pl is Player and (pl as Player).arrival_safe_t > 0.0


func _emit_cue() -> void:
	var kind := str(_enc.get("cue", ""))
	cue_emitted.emit(kind)
	match kind:
		"skitter", "rustle":
			_dust(Color(0.8, 0.8, 0.75, 0.5))
			Sfx.play_at("voice_chitter", global_position, -2.0 if kind == "skitter" else -6.0, 0.5, 0.85 if kind == "skitter" else 0.7)   # väijytyksen varoitus kuuluu myös pimeässä
		"rumble":
			Fx.shake.emit(0.04, 0.5)
			Sfx.play("step_stone")
			_dust(Color(0.45, 0.4, 0.35, 0.6))
		"tapping":
			pass   # äänimerkki poistettu 22.11.: taisteluäänet eivät saa soida ilman tekoa (F8)
		"scrabble":
			_dust(Color(0.35, 0.3, 0.28, 0.5))
			Sfx.play_at("voice_chitter", global_position, -4.0, 0.5, 0.6)
		"thrum":
			_dust(Color(0.85, 0.85, 0.8, 0.4))
			Sfx.play_at("voice_chitter", global_position, -6.0, 0.5, 0.75)
		"snore":
			Sfx.play("breath_heavy", 0.5)   # matala rahina
		"crackle":
			pass
		"grave_whisper":
			Sfx.play_at("voice_wraith", global_position, -12.0, 0.5, 0.5)   # hautakumpu: matala kuiskaus ja lyhdyn värähdys, ei tulta eikä savua
	if _fire != null and kind in ["crackle", "snore", "grave_whisper"]:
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
		if not is_instance_valid(e):   # check before the cast: casting a freed resident is itself an error
			continue
		var en := e as Enemy
		if en == null or en.is_dead:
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


# --- Hälytysportaat (docs/plans/ecology/suunnitelma_ekosysteemi.md V2) -------------------------------------------------
# 1 normaali, 2 epäily (olennon oma valppaus), 3 paikallinen: huomaaja ja `investigate` lähintä tulevat katsomaan,
# 4 rajattu apu: taistelu pesän maalla tuo `reinforce` lisää jäähdytyksen välein, 5 koko pesä: ydin, linnakkeen vartija tai johtaja, valpas pesä.

func _player_node() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


## Pesän ydin: tunkeutuja täällä nostaa koko pesän. Pesämuoto voi määritellä oman (esim. hautakammio).
func _in_core(p: Vector3) -> bool:
	return _flat_dist(p) < float(den_data.get("core_r", org.get("core_r", 5.0))) and absf(p.y - global_position.y) < 6.0


func _alive_residents() -> Array:
	return residents.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Enemy).is_dead)


## Asukas huomasi pelaajan (Enemy._raise_alarm).
func resident_alert(src: Enemy) -> void:
	if is_destroyed or _full:
		return
	var pl := _player_node()
	if pl == null:
		return
	if _in_core(pl.global_position) or (bool(org.get("full_on_guard", false)) and (src.is_guard or src.is_leader)) \
			or (_roused_t > 0.0 and bool(org.get("full_when_roused", false))):
		_full_alarm(src)
		return
	if _flat_dist(pl.global_position) > float(org.get("respond_r", 26.0)) or _sent.has(src):
		return   # kaukana pesästä huomaaja on yksin; pesän lähettämä ei värvää lisää
	_engaged = _engaged.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Enemy).is_dead)
	if not _engaged.is_empty():
		combat_heard(src)   # kohtaaminen on jo käynnissä: uusi huomio on avunpyyntö (porras 4), ei uusi partio
		return
	_engaged.append(src)
	_calm_t = 0.0
	var team := _nearest_free(src, _answer_count("investigate"), pl.global_position)
	_form_squad(team)
	for en in team:
		_sent.append(en)
		if en.ambusher:
			en.spring()
		else:
			en.investigate(pl.global_position)


## Taistelu pesän maalla (asukkaaseen osui, se pakeni tai kaatui): rajattu apu jäähdytyksen välein.
func combat_heard(src: Enemy) -> void:
	if is_destroyed or _full or _reinf_cd > 0.0 or int(org.get("reinforce", 0)) <= 0:
		return
	var pl := _player_node()
	if pl == null or _flat_dist(pl.global_position) > float(org.get("respond_r", 26.0)):
		return
	_reinf_cd = float(org.get("reinforce_cd_s", 8.0))
	_calm_t = 0.0
	if _engaged.is_empty() and src != null:
		_engaged.append(src)
	var responders := _nearest_free(src, _answer_count("reinforce"), pl.global_position)
	if responders.is_empty():
		return
	_form_squad(responders)
	_sent.append_array(responders)
	cue_emitted.emit("reinforcements")
	_alarm_voice(src)
	get_tree().create_timer(ALARM_LEAD, false).timeout.connect(func() -> void:
		if is_destroyed or _full:
			return
		var target := _player_node()
		if target == null or _flat_dist(target.global_position) > float(org.get("respond_r", 26.0)):
			for en in responders:
				_sent.erase(en)
			return
		for en in responders:
			if is_instance_valid(en) and not en.is_dead:
				_rouse(en))


## How many answer a notice: after enough of them have fallen to the player the nest stops sending singles and sends a squad.
func _answer_count(key: String) -> int:
	var n := int(org.get(key, 1))
	if _losses >= int(org.get("squad_after", 2)):
		n = maxi(n, int(org.get("squad_size", 3)))
	return n


## A squad answers together (one notices, all join) and the player is shown which way it comes from.
func _form_squad(team: Array) -> void:
	if _losses < int(org.get("squad_after", 2)) or team.size() < 2:
		return
	var sid := "sq_%s_%d" % [nest_id, Time.get_ticks_msec()]
	for en in team:
		(en as Enemy).group_id = sid
		(en as Enemy).group_kind = "pack"
	get_tree().create_timer(90.0, false).timeout.connect(func() -> void:
		for en in team:
			if is_instance_valid(en) and (en as Enemy).group_id == sid:
				(en as Enemy).group_id = "")
	var pl := _player_node()
	if pl != null:
		Fx.incoming.emit(global_position - pl.global_position)
		if not _squad_told:
			_squad_told = true
			Events.message.emit("[The nest sends more than one now.]", "warn")


## Valveilla olevat, vapaat asukkaat lähimmästä alkaen (vartija ja johtaja pysyvät paikoillaan; nukkuvat ja piilossa olevat heräävät omista aisteistaan).
func _nearest_free(src: Enemy, n: int, pos: Vector3) -> Array:
	var cands: Array = []
	for x in _alive_residents():
		var en := x as Enemy
		if en == src or en.is_guard or en.is_leader or en.sleeping or en.dormant or _sent.has(en) or _engaged.has(en):
			continue
		if en.ambusher or en.state in [Enemy.S.IDLE, Enemy.S.WANDER, Enemy.S.SEARCH]:
			cands.append(en)   # piilossa väijyvä laukeaa (lajin väijytys säilyy, mutta vain pyydetty määrä)
	cands.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(pos) < b.global_position.distance_to(pos))
	return cands.slice(0, maxi(n, 0))


func _full_alarm(src: Enemy) -> void:
	if _full:
		return
	_full = true
	_calm_t = 0.0
	cue_emitted.emit("alarm")
	_alarm_voice(src)
	for x in _alive_residents():
		var en := x as Enemy
		if en == src:
			continue
		var delay := maxf(ALARM_LEAD, en.global_position.distance_to(src.global_position) / 12.0)   # sana kulkee pesän läpi
		get_tree().create_timer(delay, false).timeout.connect(func() -> void:
			if not is_destroyed and _full and is_instance_valid(en) and not en.is_dead:
				_rouse(en))


## Herättää asukkaan taisteluun sen tilan mukaan: väijyjä laukeaa, uinuva herää, muut tulevat tietäen tunkeutujan paikan.
func _rouse(en: Enemy) -> void:
	var p := _player_node() as Player
	if p != null and p.hidden_from_alarms():
		return   # nobody can say where the intruder is: a hidden or sleeping one stays as it is
	if en.ambusher:
		en.spring()
		return
	if en.dormant:
		en.wake()
	en.alarmed()


## Koko pesän hälytyksen ääni (pesämuoto voi antaa omansa).
func _alarm_voice(src: Enemy) -> void:
	Sfx.play_at("roar", src.global_position if is_instance_valid(src) else global_position, -9.0, 0.4)


func _org_resident_died(e: Node) -> void:
	var en := e as Enemy
	if en == null or is_destroyed or not residents.has(en):
		return
	var pl := _player_node()
	if pl != null and en.killed_by_player and (_roused_t > 0.0 or not _engaged.is_empty() or not _sent.is_empty() or _full):
		_losses += 1   # scouts that do not come back are a lesson
		_loss_t = 180.0
	if pl != null and _flat_dist(pl.global_position) < float(org.get("respond_r", 26.0)) and float(org.get("roused_s", 0.0)) > 0.0 and not _full:
		_roused_t = float(org["roused_s"])   # toveri ei palannut: pesä valvoo
	if not en.killed_by_enemy:   # a fight with another creature brings no help against the player, who may only be watching
		combat_heard(en)


func _org_tick(delta: float) -> void:
	_roused_t = maxf(0.0, _roused_t - delta)
	_reinf_cd = maxf(0.0, _reinf_cd - delta)
	_loss_t -= delta
	if _loss_t <= 0.0 and _losses > 0:
		_losses = 0
		_squad_told = false
	if not _full and _engaged.is_empty() and _sent.is_empty():
		return
	var any := false
	for x in _alive_residents():
		if (x as Enemy).state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.RECOVER, Enemy.S.SEARCH, Enemy.S.STAGGER]:
			any = true
			break
	_calm_t = 0.0 if any else _calm_t + delta
	if _calm_t > Organization.calm_s():
		_full = false
		_engaged.clear()
		_sent.clear()

