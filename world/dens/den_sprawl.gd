class_name DenSprawl
extends Nest
## Laaja, keskustaton asutus: laji nukkuu yhdessä mutta hajallaan, ja yksi vartiointi koskee koko salia. Pesällä ei ole yhtä paikkaa: vuodepaikkoja on salin
## reunoilla useita (`den.spots`), vartiopaikat ovat sisäänkäyntien suilla (`den.posts`), ja koti-ankkuri on vain salin keskipiste asukkaiden läsnäolon syytä varten.
## Havaitseminen: savu ja hehku salin reunoilla sekä hajalla olevat petipaikat (ei käytäviä, ei ovea). Kohtaaminen: ketjuhälytys, jossa yhden asukkaan
## huomio leviää salin yli etäisyyden mukaisella viiveellä (kuuluva huuto), eikä yksittäinen asukas taistele yksin.

var den: Dictionary = {}
var _spots: Array = []
var _taken_spots: Array[Vector2] = []   # jo sijoitetut petipaikat (xz)
var _alarm_sent := false
var _calm_t := 0.0


func _build_den() -> void:
	den = den_data
	_glow = _mat(Color(1.0, 0.5, 0.2), 0.8, 1.4)
	_glow_base = _glow.emission_energy_multiplier
	var spots: Array = den.get("spots", [])
	for i in spots.size():
		var sp: Array = spots[i]
		var sp_xz := _clear_spot(float(sp[0]), float(sp[1]))
		if sp_xz.x == INF:
			continue
		_taken_spots.append(sp_xz)
		var base := _floor_local(sp_xz.x, sp_xz.y)
		var nook := Node3D.new()
		nook.position = base
		nook.rotation.y = atan2(-base.x, -base.z)   # aukko salin keskustaa kohti
		add_child(nook)
		_spots.append(nook)
		var hut := PropKit.make("hide_shelter", _rng, _rng.randf_range(1.6, 2.2), "width")
		nook.add_child(hut)
		hut.position = Vector3(0, 0, 0.8)
		var hw := float(hut.get_meta("radius")) * 2.0
		var body := StaticBody3D.new()   # suoja on kiinteä: sen läpi ei kävellä eikä lyödä (F8)
		body.collision_layer = 1
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(hw * 0.85, float(hut.get_meta("height")), hw * 0.55)
		cs.shape = bs
		cs.position.y = bs.size.y * 0.5
		body.add_child(cs)
		hut.add_child(body)
		settle_part(hut)
		var bed := PropKit.make("straw_pile", _rng, 1.3, "width")
		nook.add_child(bed)
		bed.position = Vector3(0.0, 0.0, -0.1)
		settle_part(bed)
		var ember := PropKit.make("ember", _rng, 0.35, "height", Vector3.ONE, _glow)
		nook.add_child(ember)
		ember.position = Vector3(1.1, 0.0, -0.9)
		settle_part(ember)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.55, 0.25)
		l.light_energy = 0.5
		l.omni_range = 4.5
		l.shadow_enabled = false
		l.position = Vector3(1.1, 0.6, -0.9)
		l.add_to_group("light_sources")
		nook.add_child(l)
		for k in 2:
			var bn := PropKit.make("bone", _rng, _rng.randf_range(0.4, 0.7), "width")
			nook.add_child(bn)
			bn.position = Vector3(_rng.randf_range(-1.4, 1.4), 0.03, _rng.randf_range(-1.6, 0.2))
			bn.rotation.y = _rng.randf() * TAU
			if ground.is_valid() and not Placement.settle_node(bn, ground, 1.0, 0.6, true):
				bn.queue_free()   # luut leviävät 1,5 m petipaikan ympärille: jokainen omalle lattiakohdalleen; porras tai jyrkkä kohta (yli 0,6 m): luu poistetaan
		# leirin tavaraa petipaikan vieressä (Survival kit): oma satunnaislukugeneraattori, jotta muu pesä ei muutu
		var grng := RandomNumberGenerator.new()
		grng.seed = hash([i, int(global_position.x * 10.0), int(global_position.z * 10.0)])
		var pile := PropKit.make("bone_pile", grng, 1.0, "width")   # saaliin jäänteitä petipaikan toisella sivulla
		nook.add_child(pile)
		pile.position = Vector3(-grng.randf_range(2.3, 2.7), 0.03, grng.randf_range(-0.8, 0.6))
		pile.rotation.y = grng.randf() * TAU
		if ground.is_valid() and not Placement.settle_node(pile, ground, 1.0, 0.2, true):
			pile.queue_free()
		for role in ["camp_goods"]:
			if role == "camp_tool" and grng.randf() > 0.5:
				continue
			var gp := PropKit.make(role, grng, grng.randf_range(0.4, 0.6) if role == "camp_goods" else 0.7, "height")
			nook.add_child(gp)
			gp.position = Vector3((1.0 if role == "camp_goods" else -1.0) * grng.randf_range(2.3, 2.7), 0.03, grng.randf_range(-0.8, 0.6))   # petipaikan sivuille, luiden (enintään 1,75 m) ja hutun (enintään 1,1 m) ulkopuolelle
			gp.rotation.y = grng.randf() * TAU
			if ground.is_valid() and not Placement.settle_node(gp, ground, 1.0, 0.2, true):
				gp.queue_free()
		# savu nousee petipaikan ja hiilloksen yli: näkyy salin toiselle laidalle
		var smoke := CPUParticles3D.new()
		smoke.amount = 10
		smoke.lifetime = 4.0
		smoke.direction = Vector3.UP
		smoke.spread = 10.0
		smoke.initial_velocity_min = 0.25
		smoke.initial_velocity_max = 0.5
		smoke.gravity = Vector3(0, 0.05, 0)
		smoke.scale_amount_min = 0.12
		smoke.scale_amount_max = 0.3
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 6
		sm.rings = 3
		smoke.mesh = sm
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color(0.32, 0.30, 0.30, 0.35)
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smoke.material_override = smat
		smoke.position = Vector3(1.1, 0.5, -0.9)
		nook.add_child(smoke)
	_mound = Node3D.new()   # tuhottaessa petipaikat romahtavat (hit/show_destroyed skaalaavat tätä)
	add_child(_mound)
	for nk in _spots:
		(nk as Node3D).reparent(_mound, true)
	if abandoned:
		_go_cold()


## Petipaikka ei saa osua kallioon eikä muiden petipaikkojen tai esineiden päälle: salin pilarit (cave.solids) olivat telttojen kohdalla, ja teltat jäivät kiven sisään
## (F8 13:53:26). Paikan lähin vapaa kohta haetaan renkailta (0,8 m välein 4,8 m asti, 12 suuntaa); suunnittelupaikka kelpaa sellaisenaan, jos se on vapaa.
func _clear_spot(sx: float, sz: float) -> Vector2:
	var reg: Object = ground.get_object() if ground.is_valid() else null
	if reg == null or not ("cave" in reg) or reg.get("cave") == null:
		return Vector2(sx, sz)
	var sdf: CaveSdf = (reg.get("cave") as CaveWorld).sdf
	var items: Array = []
	if GameState.world != null and reg.get("id") != null:
		items = GameState.world.region(str(reg.get("id"))).get("items", [])
	var origin := Vector2(sx, sz)
	var best := Vector2(INF, INF)   # ei vapaata paikkaa: petipaikkaa ei rakenneta (ei kiven sisään)
	var best_score := INF
	for ring in 7:
		var rad := 0.8 * float(ring)
		for k in (1 if ring == 0 else 12):
			var p := origin + Vector2(cos(TAU * float(k) / 12.0), sin(TAU * float(k) / 12.0)) * rad
			if _spot_blocked(sdf, p, items):
				continue
			var score := rad
			if score < best_score:
				best_score = score
				best = p
		if best_score < INF:
			break
	return best


func _spot_blocked(sdf: CaveSdf, p: Vector2, items: Array) -> bool:
	if Vector2(global_position.x, global_position.z).distance_to(p) < 4.0:
		return true   # salin keskusta pidetään vapaana: petipaikat ovat laidoilla, ja keskelle putoavat esineet ja kohtaamiset tarvitsevat lattiaa
	for so in sdf.solids:
		var sc: Vector3 = so["c"]
		var sr: Vector3 = so["r"]
		var rad: float = float(so["rr"]) if bool(so["pillar"]) else maxf(sr.x, sr.z)
		# pilari/lohkare ja petipaikka päällekkäin (vaakaetäisyys alle säde + hutun ala 1,8 m) samalla korkeudella (lattia noin pesän taso, ylös 3 m)
		if Vector2(sc.x - p.x, sc.z - p.y).length() < rad + 1.8 and sc.y + sr.y > global_position.y - 1.0 and sc.y - sr.y < global_position.y + 3.0:
			return true
	# lattia ja tilaa hutun korkeudelle: seinän vieressä (sali kapenee) tai pilarin päällä ei ole kunnolla tilaa
	var fy: float = ground.call(p.x, p.y).y
	if fy == -INF or absf(fy - global_position.y) > 2.2:
		return true
	for dy in [1.0, 1.8]:
		if sdf.air(Vector3(p.x, fy + float(dy), p.y)) > -0.4:
			return true
	for it in items:
		var ip: Array = it["pos"]
		if Vector2(float(ip[0]) - p.x, float(ip[2]) - p.y).length() < 2.4:
			return true
	for taken in _taken_spots:
		if taken.distance_to(p) < 3.2:
			return true
	return false


func _pulse_nodes() -> Array:
	return _spots


func hit_points() -> Array:
	var out: Array = []
	for nk in _spots:
		out.append((nk as Node3D).global_position)
	return out


func _physics_process(delta: float) -> void:
	if is_destroyed:
		return
	var any_chasing := false
	for e in residents:
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en != null and not en.is_dead and en.state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE]:
			any_chasing = true
			break
	if any_chasing and not _alarm_sent:
		_alarm_sent = true
		_calm_t = 0.0
		_raise_alarm()
	elif not any_chasing and _alarm_sent:
		_calm_t += delta
		if _calm_t > 10.0:
			_alarm_sent = false
	# savun ja hiilloksen vihje: lähestyessä salia hiillos humisee
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl != null:
		var d := Vector2(pl.global_position.x - global_position.x, pl.global_position.z - global_position.z).length()
		_cue_t -= delta
		if d < float(_enc.get("warn_radius", 14.0)) and d > 6.0 and _cue_t <= 0.0 and not _alarm_sent:
			_cue_t = 4.0
			_emit_cue()


## Ketjuhälytys: huuto etenee salin yli, joten kauimmaiset heräävät viiveellä; jokainen asukas, joka ehtii, jahtaa.
func _raise_alarm() -> void:
	var src: Enemy = null
	for e in residents:
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en != null and not en.is_dead and en.state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE]:
			src = en
			break
	if src == null:
		return
	Sfx.play("swing_light", 0.2)
	for e in residents:
		if not is_instance_valid(e):
			continue
		var en2 := e as Enemy
		if en2 == null or en2 == src or en2.is_dead:
			continue
		var delay := en2.global_position.distance_to(src.global_position) / 14.0
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if is_instance_valid(en2) and not en2.is_dead:
				en2.alarmed())
