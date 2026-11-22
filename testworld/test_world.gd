class_name TestWorld
extends Node3D
## Testimaailma (vain kehitysversiossa): oma kohtaus ilman WorldStatea, maailmatallennusta tai ekosysteemiä.
## Siinä on vain sen hetken testattavat asemat, joista jokainen testaa yhden järjestelmän. Käytetään oletuksena paikkamerkkisisältöä
## (Luolaelukka-paikkamerkkivihollinen, perusesineet). Päivitä asemat, kun pyydät käyttäjää testaamaan jotain; poista vanhentuneet.
##
## Asemat (STATIONS): [otsikko, järjestelmä, rakennusfunktio]. Asemat sijoitetaan riviin x-suunnassa STATION_GAP:n välein.

const STATION_GAP := 40.0
const STATIONS := [
	["1  Hahmojen pinoutuminen", "Hahmo ei jää seisomaan toisen päällä: astu levylle, paikkamerkkivihollinen putoaa päällesi", "_station_stacking"],
	["2  Valo ja havainto", "Vihollisen näkökantama riippuu valotasosta: pimeä (hiivi C) vs. tulen ääressä; lukema näkyy kyltissä", "_station_light"],
	["3  Kamera ahtaassa", "Kamera ei mene seinän tai katon läpi: matala katto, kapea käytävä, ovi", "_station_camera"],
	["4  Pesän väijytys", "Väijytys varoittaa ennen laukeamista (ääni, pöly) ja laukeaa sisäänastuessa; paikkamerkkilaji", "_station_ambush"],
	["5  Sijoittelu", "Esineet lepäävät lattialla rinteessä ja askelmalla (ei leijumista)", "_station_placement"],
	["6  Vahinko ja hälytys", "Lyö nukkuvaa paikkamerkkiä: se herää ja aggroaa aina, lähellä olevat lajitoverit heräävät, kaukainen jää nukkumaan; tilat näkyvät kyltissä", "_station_damage"],
	["7  Läsnäolon syy", "Jokaisella on syy ja ankkuri: vartija pysyy paikallaan, kulkija matkaa merkille ja oleilee, poistuja katoaa perille päästyään; tutki F:llä (Arviointi taso 3) näet syyn", "_station_presence"],
	["8  Takaa-ajo", "Astu levylle: samannopeuksinen takaa-ajaja ei jää juoksemalla, hitaampi jää; matala käytävä (oikealla) pysäyttää ison takaa-ajajan", "_station_chase"],
	["9  Lepopaikan turvallisuus", "Vasen paikka on turvallinen, oikea vaarallinen (valo, raato, pesä lähellä). Haavoita itsesi levyllä ja lepää Z:lla; kyltti näyttää riskin (vain testissä)", "_station_rest"],
	["10  Lajien edut", "Astu levylle: ponnahtaja ja kaukohyökkääjä. Suoja (seinä) estää molemmat; ennakkovaroitus näkyy hehkuna", "_station_advantages"],
	["11  Intro", "Astu levylle katsoaksesi intron uudelleen (ohitus: pidä näppäintä pohjassa); intron jälkeen palataan tähän", "_station_intro"],
	["12  Kylläisyys", "Vasen saalistaja on kylläinen (makaa passiivisena), oikea nälkäinen (haistaa ja metsästää sinua); tilat näkyvät kyltissä, Arviointi (F) kertoo tilan", "_station_satiety"],
	["13  Ilmavirta", "Levyt vaihtavat ilmavirran suuntaa: myötätuuleen haju kantaa kauemmas, vastatuuleen hiipiminen auttaa; nälkäinen saalistaja idässä, lukemat kyltissä", "_station_airflow"],
	["14  Tekoälymallit", "Astu levylle: kaksi tuotua (tekoälygeneroitua, proseduraalisesti riggattua) vihollismallia ilmestyy eteesi ja liikkuu; näet kävelyn, hyökkäyksen ja kuoleman animaatiot", "_station_generated"],
]

var player: Player
var hud: Hud
var _readouts: Array = []   # [Label3D, Callable]


func _ready() -> void:
	Fx.reset()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Testimaailma ei tallenna mitään: väliaikainen tila vain HUD:n ja hahmon tarpeisiin, autosave pois.
	GameState.autosave_enabled = false
	GameState.world = WorldState.create(1, str(DataDB.regions["start_region"]))
	GameState.new_run(1)
	_environment()
	_floor()
	for i in STATIONS.size():
		var st: Array = STATIONS[i]
		var origin := Vector3(float(i) * STATION_GAP, 0.0, 0.0)
		_sign(origin + Vector3(0, 3.2, -6), "%s\n%s" % [st[0], st[1]])
		call(str(st[2]), origin)
	player = Player.new()
	player.position = Vector3(0, 0.3, 4)
	add_child(player)
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	hud.set_region_name("Testimaailma (kehitysversio)")
	GameState.world.play_seconds = 0.0   # kello alkaa aamusta: päiväaktiiviset lajit ovat liikkeellä
	Events.rest_visitor_requested.connect(_on_rest_visitor)


func _on_rest_visitor(pos: Vector3, src: Dictionary, close: bool) -> void:
	var e := Enemy.new()
	e.monster_id = str(src.get("species", "test_enemy"))
	e.region_id = "testworld"
	e.roamer_id = "rest"
	add_child(e)
	e.global_position = pos + Vector3(5.0 if close else 11.0, 0.1, 0.0)
	e.set_presence(str(src.get("reason", "hunting")), pos)
	e.hunt_player()


func _exit_tree() -> void:
	GameState.wind_override = Vector2.ZERO
	if Events.rest_visitor_requested.is_connected(_on_rest_visitor):
		Events.rest_visitor_requested.disconnect(_on_rest_visitor)
	GameState.autosave_enabled = true
	GameState.world = null


func _process(_delta: float) -> void:
	for r in _readouts:
		(r[0] as Label3D).text = str((r[1] as Callable).call())


# --- Yhteiset apurit ------------------------------------------------------------------

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.03, 0.04)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.6)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _box(pos: Vector3, size: Vector3, col: Color = Color(0.32, 0.3, 0.28)) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.95
	mi.material_override = mat
	body.add_child(mi)
	body.position = pos
	add_child(body)
	return body


func _floor() -> void:
	_box(Vector3(STATION_GAP * STATIONS.size() * 0.5 - 20.0, -0.5, 0), Vector3(STATION_GAP * STATIONS.size() + 40.0, 1.0, 60.0), Color(0.22, 0.2, 0.19))


func _sign(pos: Vector3, text: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 22
	l.pixel_size = 0.01
	l.outline_size = 8
	l.modulate = Color(1.0, 0.9, 0.6)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	add_child(l)


func _readout(pos: Vector3, fn: Callable) -> void:
	var l := Label3D.new()
	l.font_size = 28
	l.pixel_size = 0.01
	l.outline_size = 8
	l.modulate = Color(0.7, 1.0, 0.8)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	add_child(l)
	_readouts.append([l, fn])


## Levy, jonka päälle astuttaessa laukeaa toiminto (kerran per astuminen).
func _pad(pos: Vector3, on_enter: Callable) -> void:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 2
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3, 1, 3)
	cs.shape = bs
	a.add_child(cs)
	a.position = pos
	add_child(a)
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.5
	cm.bottom_radius = 1.5
	cm.height = 0.06
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.7, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.7, 0.2)
	mat.emission_energy_multiplier = 0.6
	mi.material_override = mat
	mi.position = pos + Vector3(0, 0.03, 0)
	add_child(mi)
	a.body_entered.connect(func(b: Node3D) -> void:
		if b is Player:
			on_enter.call())


func _enemy(pos: Vector3) -> Enemy:
	var e := Enemy.new()
	e.monster_id = "test_enemy"   # paikkamerkkivihollinen (perusmalli)
	e.region_id = "testworld"
	e.set_presence("home", pos)
	add_child(e)
	e.global_position = pos
	return e


func _light(pos: Vector3, energy: float, rng_m: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.6, 0.28)
	l.light_energy = energy
	l.omni_range = rng_m
	l.position = pos
	l.add_to_group("light_sources")
	add_child(l)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.6, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.6, 0.2)
	mat.emission_energy_multiplier = 3.0
	mi.material_override = mat
	mi.position = pos
	add_child(mi)


# --- Asemat ------------------------------------------------------------------------------

func _station_stacking(o: Vector3) -> void:
	_pad(o + Vector3(0, 0, 0), func() -> void:
		var e := _enemy(player.global_position + Vector3(0, 1.8, 0))
		e.nest_id = ""
		e.is_guard = false)


func _station_light(o: Vector3) -> void:
	# vasen puoli pimeä, oikea puoli tulen ääressä; vartiovihollinen tarkkailee kummassakin
	var dark_enemy := _enemy(o + Vector3(-9, 0.3, -2))
	dark_enemy.nest_id = ""
	var lit_enemy := _enemy(o + Vector3(9, 0.3, -2))
	lit_enemy.nest_id = ""
	_light(o + Vector3(7, 1.2, 1), 2.6, 11.0)
	_readout(o + Vector3(0, 2.2, 2), func() -> String:
		var cfg: Dictionary = DataDB.balance["world"]["detection"]
		var mult := Detection.sight_mult(player.light_level, cfg)
		var base := float(DataDB.monsters["test_enemy"]["sight_range"]) * (0.5 if player.sneaking else 1.0)
		return "valotaso %.2f\nnäkökantama %.1f m" % [player.light_level, base * mult])


func _station_camera(o: Vector3) -> void:
	# kapea käytävä matalalla katolla ja huone, jonka ovi on kapea
	_box(o + Vector3(0, 2.4, -4), Vector3(24, 0.5, 6), Color(0.28, 0.26, 0.25))        # matala katto (2,15 m)
	_box(o + Vector3(0, 1.0, -7.2), Vector3(24, 2.2, 0.5))                                # takaseinä
	_box(o + Vector3(0, 1.0, -0.8), Vector3(9, 2.2, 0.5))                                 # etuseinä (vasen)
	_box(o + Vector3(10, 1.0, -0.8), Vector3(4, 2.2, 0.5))                                # etuseinä (oikea)
	_box(o + Vector3(-8, 1.0, -4), Vector3(0.5, 2.2, 6))                                  # vasen pääty
	_box(o + Vector3(8, 1.0, -4), Vector3(0.5, 2.2, 6))                                   # keskiseinä (kapea käytävä)
	# kameran etäisyysvertailu: astu levylle, niin kameran etäisyys vaihtuu (0,8 / 1,0 normaali / 1,4 / 1,8 = entinen kauas ja korkealle)
	var presets := [[0.8, -12.0], [1.0, -6.0], [1.4, 0.0], [1.8, 6.0]]
	for pr in presets:
		var mult: float = pr[0]
		_pad(o + Vector3(float(pr[1]), 0, 6), func() -> void: player.camera_mult = mult)
		_sign(o + Vector3(float(pr[1]), 1.6, 6), "x%.1f" % mult)
	_readout(o + Vector3(0, 2.4, 9), func() -> String:
		var cp := CameraRig.params(1.0, player.camera_mult)
		return "kamera: etäisyys %.2f m, korkeus %.2f m (kerroin %.1f)" % [float(cp["distance"]), float(cp["height"]), player.camera_mult])


func _station_ambush(o: Vector3) -> void:
	_box(o + Vector3(0, 1.4, -9.5), Vector3(20, 2.8, 0.5))
	_box(o + Vector3(-10, 1.4, -4), Vector3(0.5, 2.8, 11))
	_box(o + Vector3(10, 1.4, -4), Vector3(0.5, 2.8, 11))
	var nest := Nest.new()
	nest.nest_id = "testworld_ambush"
	nest.species = "skirmisher"
	nest.style = "web"
	nest.ground = func(x: float, z: float) -> Vector3: return Vector3(x, 0.0, z)
	nest.position = o + Vector3(0, 0, -5)
	add_child(nest)
	for i in 3:
		var e := _enemy(nest.global_position + Vector3(-3.0 + 3.0 * i, 0.1, -2.0))
		e.nest_id = nest.nest_id
		e.nest_pos = nest.global_position
		nest.configure(e, false)
	_readout(o + Vector3(0, 2.4, 2), func() -> String:
		return "väijytys %s" % ("LAUKESI" if nest.triggered else "odottaa"))


func _station_damage(o: Vector3) -> void:
	var names := ["kohde", "lähellä", "kaukana"]
	var offs := [Vector3(0, 0.1, -3), Vector3(3.5, 0.1, -3), Vector3(16, 0.1, -3)]
	var list: Array = []
	for i in 3:
		var e := _enemy(o + offs[i])
		e.sleeping = true
		list.append(e)
	_readout(o + Vector3(0, 2.4, 2), func() -> String:
		var parts: Array = []
		for i in 3:
			var e: Enemy = list[i]
			parts.append("%s: %s" % [names[i], "kuollut" if e.is_dead else ("nukkuu" if e.sleeping else ("pakenee" if e.state == Enemy.S.FLEE else "valveilla"))])
		return " | ".join(parts))


func _station_presence(o: Vector3) -> void:
	var spec := [["guarding", Vector3(-12, 0, -3), "", Vector3(-12, 0, -3)], ["hunting", Vector3(-12, 0, 6), "t_hunt", Vector3(10, 0, 6)], ["migration", Vector3(-12, 0, 12), "t_leave", Vector3(14, 0, 12)]]
	var list: Array = []
	for sp in spec:
		var mark := _box(o + (sp[3] as Vector3) + Vector3(0, 0.1, 0), Vector3(1.2, 0.2, 1.2), Color(0.8, 0.6, 0.2))
		var e := _enemy(o + (sp[1] as Vector3) + Vector3(0, 0.1, 0))
		e.roamer_id = sp[2]
		e.set_presence(sp[0], o + sp[3])
		e.presence_done.connect(func(x: Enemy) -> void: x.queue_free())
		if sp[2] == "":
			e.is_guard = true
		list.append(e)
	_readout(o + Vector3(0, 2.4, 2), func() -> String:
		var parts: Array = []
		for e in list:
			parts.append("poistunut" if not is_instance_valid(e) else "%s: %.0f m ankkuriin" % [e.presence_reason, e.global_position.distance_to(e.presence_anchor)])
		return " | ".join(parts))


func _station_chase(o: Vector3) -> void:
	var same := _enemy(o + Vector3(-12, 0.1, -9))
	same._speed_mult = float(DataDB.balance["player"]["run_speed"]) / float(DataDB.monsters["test_enemy"]["chase_speed"])   # sama vauhti kuin pelaajan juoksu
	var slow := _enemy(o + Vector3(12, 0.1, -9))
	_pad(o + Vector3(0, 0, 0), func() -> void:
		same.hunt_player()
		slow.hunt_player())
	# matala käytävä: katto 1,45 m, pelaaja mahtuu, iso takaa-ajaja ei
	_box(o + Vector3(18, 1.9, -3), Vector3(4, 0.4, 6))
	_box(o + Vector3(15.8, 0.7, -3), Vector3(0.4, 1.4, 6))
	_box(o + Vector3(20.2, 0.7, -3), Vector3(0.4, 1.4, 6))
	_readout(o + Vector3(0, 2.4, 2), func() -> String:
		return "sama vauhti: %.0f m | hitaampi: %.0f m" % [same.global_position.distance_to(player.global_position), slow.global_position.distance_to(player.global_position)])


func _station_rest(o: Vector3) -> void:
	var safe := o + Vector3(-12, 0, -2)
	var danger := o + Vector3(12, 0, -2)
	_pad(o + Vector3(0, 0, 3), func() -> void:
		player.vitals.damage(player.vitals.max_hp * 0.5))
	# vaarallinen paikka: soihtu, raato ja aktiivisen petolajin pesä lähellä
	_light(danger + Vector3(2, 1.4, 0), 2.4, 10.0)
	var corpse := _enemy(danger + Vector3(-2, 0.1, 1))
	corpse.take_hit(999.0, danger, 0.0, false)
	var nest := Nest.new()
	nest.nest_id = "testworld_rest"
	nest.species = "wyvern"
	nest.style = "roost"
	nest.ground = func(x: float, z: float) -> Vector3: return Vector3(x, 0.0, z)
	nest.position = danger + Vector3(12, 0, -6)
	add_child(nest)
	_sign(safe + Vector3(0, 2.2, 0), "turvallinen")
	_sign(danger + Vector3(0, 2.2, 0), "vaarallinen")
	_readout(o + Vector3(0, 2.4, 2), func() -> String:
		var parts: Array = []
		for spot in [["turvallinen", safe], ["vaarallinen", danger]]:
			var ev := Survival.rest_risk(Survival.scan(get_tree(), spot[1] as Vector3, 8.0, GameState.noise_age(), GameState.noise_pos))
			parts.append("%s %.2f" % [spot[0], float(ev["risk"])])
		return " | ".join(parts))


func _station_advantages(o: Vector3) -> void:
	var leaper := Enemy.new()
	leaper.monster_id = "skirmisher"
	leaper.region_id = "testworld"
	add_child(leaper)
	leaper.global_position = o + Vector3(-10, 0.1, -10)
	leaper.set_presence("hunting", o)
	var shooter := Enemy.new()
	shooter.monster_id = "slag_spider"
	shooter.region_id = "testworld"
	add_child(shooter)
	shooter.global_position = o + Vector3(10, 0.1, -10)
	shooter.set_presence("hunting", o)
	_box(o + Vector3(0, 1.5, -5), Vector3(4, 3, 0.6))   # suoja
	_pad(o + Vector3(0, 0, 4), func() -> void:
		leaper.hunt_player()
		shooter.hunt_player())
	_readout(o + Vector3(0, 2.4, 2), func() -> String:
		return "ponnahtaja: %s | kaukohyökkääjä: %s" % [Enemy.S.keys()[leaper.state], Enemy.S.keys()[shooter.state]])


func _station_intro(o: Vector3) -> void:
	_pad(o + Vector3(0, 0, 0), func() -> void:
		Intro.return_scene = "res://testworld/test_world.tscn"
		get_tree().change_scene_to_file("res://ui/intro.tscn"))


func _station_satiety(o: Vector3) -> void:
	var fed := Enemy.new()
	fed.monster_id = "skirmisher"
	fed.region_id = "testworld"
	fed.roamer_id = "t_fed"
	add_child(fed)
	fed.global_position = o + Vector3(-9, 0.1, -10)
	fed.set_presence("home", fed.global_position)
	fed.satiety = 1.0
	var hungry := Enemy.new()
	hungry.monster_id = "skirmisher"
	hungry.region_id = "testworld"
	hungry.roamer_id = "t_hungry"
	add_child(hungry)
	hungry.global_position = o + Vector3(9, 0.1, -10)
	hungry.set_presence("home", hungry.global_position)
	hungry.satiety = 0.05
	_sign(o + Vector3(-9, 2.2, -10), "kylläinen")
	_sign(o + Vector3(9, 2.2, -10), "nälkäinen")
	_readout(o + Vector3(0, 2.4, 2), func() -> String:
		return "vasen: %s %.2f | oikea: %s %.2f" % [Enemy.S.keys()[fed.state], fed.satiety, Enemy.S.keys()[hungry.state], hungry.satiety])


func _station_airflow(o: Vector3) -> void:
	var hunter := Enemy.new()
	hunter.monster_id = "skirmisher"
	hunter.region_id = "testworld"
	hunter.roamer_id = "t_wind"
	add_child(hunter)
	hunter.global_position = o + Vector3(20, 0.1, 0)
	hunter.set_presence("home", hunter.global_position)
	hunter.satiety = 0.05
	_pad(o + Vector3(-8, 0, 4), func() -> void: GameState.wind_override = Vector2(1, 0))    # tuuli itään: haju kantaa saalistajalle
	_pad(o + Vector3(0, 0, 4), func() -> void: GameState.wind_override = Vector2(-1, 0))   # tuuli länteen: haju poispäin
	_pad(o + Vector3(8, 0, 4), func() -> void: GameState.wind_override = Vector2.ZERO)
	_sign(o + Vector3(-8, 1.6, 4), "tuuli itään")
	_sign(o + Vector3(0, 1.6, 4), "tuuli länteen")
	_sign(o + Vector3(8, 1.6, 4), "ei tuulta")
	_readout(o + Vector3(0, 2.4, 8), func() -> String:
		var f := Survival.scent_factor(Survival.wind_at(hunter.global_position), Vector2(hunter.global_position.x - player.global_position.x, hunter.global_position.z - player.global_position.z))
		return "tuuli %s | hajun kantama x%.2f | saalistaja %s" % [str(GameState.wind_override), f, Enemy.S.keys()[hunter.state]])


func _station_placement(o: Vector3) -> void:
	# rinne ja askelma, joille pudotetaan perusesineitä
	var ramp := _box(o + Vector3(-4, 0.5, -4), Vector3(8, 0.3, 6))
	ramp.rotation_degrees.z = 10.0
	_box(o + Vector3(6, 0.15, -4), Vector3(5, 0.3, 5))
	for i in 5:
		Pickup.spawn(self, "mineral" if i % 2 == 0 else "glow_mushroom", o + Vector3(-6.0 + float(i) * 3.0, 1.2, -4.0))


func _station_generated(o: Vector3) -> void:
	_pad(o + Vector3(0, 0, 0), func() -> void:
		var k := 0
		for id in ["widow_giant", "hydra_giant", "ork_chief", "ape"]:
			var e := Enemy.new()
			e.monster_id = id
			e.region_id = "testworld"
			var p := o + Vector3(-15.0 + float(k) * 10.0, 0.3, -9.0)
			e.set_presence("home", p)
			add_child(e)
			e.global_position = p
			k += 1)
