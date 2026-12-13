class_name DenFissures
extends Nest
## Halkeamaverkosto: laji nukkuu lämpimissä rakosissa kallion sisällä ja tulee ulos vasta häirittynä. Pesä on joukko kapeita halkeamia (SDF-putkia salin seinässä,
## `den.mouths`) ja niiden päiden taskuja (`den.pockets`); koti-ankkuri on salin keskellä, itse pesällä ei ole keskustaa.
## Havaitseminen: seinän halkeamista hehkuu lämpöä ja valoa, suulla on nokea ja kuuma ilma väreilee. Kohtaaminen: asukkaat seisovat taskuissaan liikkumatta
## (dormant), kunnes pelaaja tulee suun lähelle; silloin ne purkautuvat halkeamista ulos useasta suusta yhtä aikaa ja ympäröivät hänet.

var den: Dictionary = {}
var _lights: Array = []
var _flicker_t := 0.0


func _build_den() -> void:
	den = den_data
	_glow = _mat(Color(1.0, 0.45, 0.15), 0.8, 2.0)
	_glow_base = _glow.emission_energy_multiplier
	_mound = Node3D.new()
	add_child(_mound)
	for m in den.get("mouths", []):
		var at := _open_spot(m)
		var base := to_local(at)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.5, 0.2)
		l.light_energy = 1.4
		l.omni_range = 7.0
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		l.position = base + Vector3(0, 0.9, 0)
		l.add_to_group("light_sources")
		_mound.add_child(l)
		_lights.append(l)
		var soot := PropKit.make("ash", _rng, 1.6)
		add_child(soot)
		var inward := Vector3(global_position.x - at.x, 0.0, global_position.z - at.z).limit_length(1.4)   # wholly on open floor
		soot.position = to_local(Vector3(at.x + inward.x, _drawn_height(Vector2(at.x + inward.x, at.z + inward.z)), at.z + inward.z))
		var turn := _rng.randf() * TAU
		for k in 2:
			var em := PropKit.make("ember", _rng, 0.3, "height", Vector3.ONE, _glow)
			add_child(em)
			var spot := Vector2(at.x, at.z) + Vector2.from_angle(turn + k * PI) * _rng.randf_range(0.35, 0.65)   # one each side
			var y := _drawn_height(spot)
			em.position = to_local(Vector3(spot.x, y, spot.y)) if absf(y - at.y) < 0.3 else base
		var heat := CPUParticles3D.new()
		heat.amount = 8
		heat.lifetime = 2.2
		heat.direction = Vector3.UP
		heat.spread = 6.0
		heat.initial_velocity_min = 0.3
		heat.initial_velocity_max = 0.6
		heat.gravity = Vector3.ZERO
		heat.scale_amount_min = 0.05
		heat.scale_amount_max = 0.1
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.radial_segments = 5
		sm.rings = 2
		heat.mesh = sm
		var hm := StandardMaterial3D.new()
		hm.albedo_color = Color(1.0, 0.55, 0.2, 0.5)
		hm.emission_enabled = true
		hm.emission = Color(1.0, 0.5, 0.15)
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		heat.material_override = hm
		heat.position = base + Vector3(0, 0.6, 0)
		add_child(heat)
	for p in den.get("pockets", []):
		var pl := _floor_local(float(p[0]), float(p[1]))
		var bed := PropKit.make("straw_pile", _rng, 1.2, "width")
		add_child(bed)
		bed.position = pl
		for k in 2:
			var bn := PropKit.make("bone", _rng, 0.5, "width")
			add_child(bn)
			bn.position = pl + Vector3(_rng.randf_range(-0.8, 0.8), 0.03, _rng.randf_range(-0.8, 0.8))
	_build_hearth()
	if abandoned:
		_go_cold()


## The imps' hearth on the hall floor in front of the fissures: a cinder pit in a stolen dwarf fire bowl, scorched ground, ember trails from each mouth
## to the pit, gnawed bones, and the plunder the imps dragged out of the city (charred dwarf chest, barrels, jars, an urn) heaped on the far side.
## Everything is placed only on open hall floor (a spot on a ledge or inside the rock is skipped).
const KIT_LITE := "res://assets/city_lite/dwarf_%s.glb"
const CHAR_TINT := Color(0.5, 0.45, 0.42)


func _build_hearth() -> void:
	var mouths: Array = []
	for m in den.get("mouths", []):
		mouths.append(_open_spot(m))
	if mouths.is_empty():
		return
	var mean := Vector3.ZERO
	for m in mouths:
		mean += m
	mean /= mouths.size()
	var toward := Vector2(mean.x - global_position.x, mean.z - global_position.z).normalized()   # anchor -> fissures
	if toward == Vector2.ZERO:
		toward = Vector2(-1, 0)
	# cinder pit halfway to the fissures, so the imps gather between their holes and the fire
	var pit2 := Vector2(global_position.x, global_position.z) + toward * 1.4
	var pit := _flat(pit2)
	if pit != Vector3.INF:
		var bowl := _kit("stone_fire_pit", 0.55)
		_place(bowl, pit2, 0.9)
		_block(bowl, 0.75, 0.5)
		for k in 3:
			var em := PropKit.make("ember", _rng, 0.35, "height", Vector3.ONE, _glow)
			add_child(em)
			em.position = to_local(pit) + Vector3(_rng.randf_range(-0.25, 0.25), 0.32, _rng.randf_range(-0.25, 0.25))
		var flame := PropKit.make("flame", _rng, 0.9, "height", Vector3.ONE, _glow)
		add_child(flame)
		flame.position = to_local(pit) + Vector3(0, 0.35, 0)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.45, 0.16)
		l.light_energy = 1.1
		l.omni_range = 9.0
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		l.position = to_local(pit) + Vector3(0, 1.2, 0)
		l.add_to_group("light_sources")
		_mound.add_child(l)
		_lights.append(l)
		_fire = l
		var scorch := PropKit.make("ash", _rng, 6.5)   # wide burnt patch under the hearth
		add_child(scorch)
		scorch.position = to_local(pit) + Vector3(0, 0.02, 0)
		# bones gnawed by the fire
		for k in 7:
			var a := _rng.randf() * TAU
			var at := pit2 + Vector2.from_angle(a) * _rng.randf_range(1.1, 2.6)
			var bn := PropKit.make("skull" if k < 2 else "bone", _rng, 0.32 if k < 2 else 0.5, "width")
			if not _place(bn, at, 0.25):
				bn.queue_free()
				continue
			bn.rotation.y = _rng.randf() * TAU
		# ember trails: the path each imp walks from its fissure to the fire
		for m in mouths:
			var from := Vector2(m.x, m.z)
			var steps := int(from.distance_to(pit2) / 0.9)
			for s in range(1, steps):
				if _rng.randf() < 0.45:
					continue
				var at := from.lerp(pit2, float(s) / steps) + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3))
				var em := PropKit.make("ember", _rng, 0.16, "height", Vector3.ONE, _glow)
				if not _place(em, at, 0.1):
					em.queue_free()
	# ash drifts around the hall
	for k in 6:
		var at := Vector2(global_position.x, global_position.z) + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(2.5, 6.5)
		if _flat(at) == Vector3.INF:
			continue
		var drift := PropKit.make("ash", _rng, _rng.randf_range(1.4, 2.6))
		add_child(drift)
		drift.position = to_local(_flat(at)) + Vector3(0, 0.015, 0)
	# the plunder: heaped on the far side of the anchor, away from the fissures, charred by the fire
	var side := Vector2(-toward.y, toward.x)
	var hoard := Vector2(global_position.x, global_position.z) - toward * 3.2 + side * 0.8
	var pieces := [["open_stone_chest", 0.75, Vector2(0, 0), 0.0], ["stone_barrel", 0.9, Vector2(1.2, 0.3), 0.0], ["stone_barrel", 0.9, Vector2(-0.9, 0.9), 90.0],
		["stone_jar", 0.6, Vector2(0.7, -0.9), 0.0], ["stone_jar", 0.5, Vector2(-1.2, -0.4), 0.0], ["stone_urn", 0.7, Vector2(1.9, -0.6), 0.0],
		["stone_bowl", 0.3, Vector2(-0.3, -1.4), 0.0], ["stone_rubble", 0.45, Vector2(-1.8, 0.4), 0.0]]
	for p in pieces:
		var at: Vector2 = hoard + side * (p[2] as Vector2).x + toward * (p[2] as Vector2).y
		var n := _kit(str(p[0]), float(p[1]))
		if not _place(n, at, 0.6):
			n.queue_free()
			continue
		n.rotation.y = atan2(toward.x, toward.y) + _rng.randf_range(-0.6, 0.6)
		if float(p[3]) != 0.0:   # a barrel knocked on its side
			n.rotation.z = deg_to_rad(float(p[3]))
			n.position.y += float(p[1]) * 0.32
			n.set_meta("stacked", true)
		if str(p[0]) in ["open_stone_chest", "stone_barrel"]:
			_block(n, 0.4, float(p[1]))
	# what the imps thought worth keeping lies under the charred barrels: a hiding place of the city (world/city/city_cache.gd)
	var region := get_parent() as Region
	var under := _flat(hoard + side * 0.2 - toward * 0.6)
	if region != null and under != Vector3.INF and not abandoned:
		CityCache.place(region, region.id, "imp_plunder", "imp_plunder_" + nest_id, under, atan2(toward.x, toward.y))


## A kit piece from the light copies, charred.
func _kit(id: String, height: float) -> Node3D:
	# the shape from the light copy, the surface from the original (the light copies carry no textures), in the city's stone shading, charred
	var n := Props.make_scene(DwarfMasonry.KIT % id, height)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var mats := []
		for si in m.mesh.get_surface_count():
			mats.append(CityStone.model_material(m.get_active_material(si), CHAR_TINT))
		var lite := DwarfMasonry.lite_mesh(id, str(m.name)) if ResourceLoader.exists(KIT_LITE % id) else null
		if lite != null:
			m.mesh = lite
		for si in m.mesh.get_surface_count():
			m.set_surface_override_material(si, mats[mini(si, mats.size() - 1)])
	var sz: Vector3 = n.get_meta("size")
	n.set_meta("radius", maxf(sz.x, sz.z) * 0.5)
	n.set_meta("height", sz.y)
	return n


## Open hall floor at this point (not a ledge, not inside the rock), or INF.
func _flat(at: Vector2) -> Vector3:
	var y := _drawn_height(at)
	if y == -INF or absf(y - global_position.y) > 0.45:
		return Vector3.INF
	return Vector3(at.x, y, at.y)


## Sets a piece on open floor; false if there is none here (the caller drops it).
func _place(n: Node3D, at: Vector2, rad: float) -> bool:
	var p := _flat(at)
	if p == Vector3.INF:
		return false
	for k in 4:   # the footprint must be floor too
		var q := _flat(at + Vector2.from_angle(k * PI * 0.5) * rad)
		if q == Vector3.INF:
			return false
		p.y = maxf(p.y, q.y) if absf(q.y - p.y) < 0.15 else p.y
	add_child(n)
	n.position = to_local(p) - Vector3(0, 0.02, 0)
	n.set_meta("grounded", true)
	return true


## A low solid cylinder so the player bumps into the piece instead of walking through it.
func _block(n: Node3D, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	cs.position.y = height * 0.5
	body.add_child(cs)
	n.add_child(body)


## A mouth recorded inside the rock slides toward the middle of the hall until there is open floor to glow on.
func _open_spot(m: Array) -> Vector3:
	var at := Vector2(float(m[0]), float(m[1]))
	var centre := Vector2(global_position.x, global_position.z)
	for _i in 24:
		var y := _drawn_height(at)
		if absf(y - global_position.y) < 0.5:
			return Vector3(at.x, y, at.y)
		at = at.move_toward(centre, 0.4)
	return Vector3(at.x, global_position.y, at.y)


## Height of the first solid surface at this point, seen from above the hall floor.
func _drawn_height(at: Vector2) -> float:
	var top := global_position.y + 2.5
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x, top, at.y), Vector3(at.x, top - 5.0, at.y), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return -INF if hit.is_empty() else (hit["position"] as Vector3).y


func hit_points() -> Array:
	var out: Array = []
	for m in den.get("mouths", []):
		out.append(_open_spot(m))
	return out


func _floor_world(x: float, z: float) -> Vector3:
	return to_global(_floor_local(x, z))


func _nearest_mouth(pos: Vector3) -> float:
	var best := INF
	for m in den.get("mouths", []):
		best = minf(best, Vector2(pos.x - float(m[0]), pos.z - float(m[1])).length())
	return best


func _physics_process(delta: float) -> void:
	if is_destroyed:
		return
	_flicker_t -= delta
	if _flicker_t <= 0.0:
		_flicker_t = 0.12
		for l in _lights:
			(l as OmniLight3D).light_energy = 1.4 + _rng.randf_range(-0.35, 0.35)
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null or triggered:
		return
	if absf(pl.global_position.y - global_position.y) > 6.0:
		return
	var d := _nearest_mouth(pl.global_position)
	_cue_t -= delta
	if d < float(_enc.get("warn_radius", 12.0)) and d > float(_enc.get("trigger_radius", 5.0)) and _cue_t <= 0.0:
		_cue_t = 3.5
		_emit_cue()   # matala jyrinä kalliosta
	if d < float(_enc.get("trigger_radius", 5.0)) and not _player_calm(pl):
		_erupt()


## Asukkaat purkautuvat ulos kaikista suista: jokainen herää omasta taskustaan ja suuntaa pelaajaa kohti.
func _erupt() -> void:
	triggered = true
	cue_emitted.emit("trigger")
	Fx.shake.emit(0.06, 0.5)
	for e in residents:
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en == null or en.is_dead:
			continue
		var delay := _rng.randf_range(0.05, 0.9)
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if is_instance_valid(en):
				en.wake())
