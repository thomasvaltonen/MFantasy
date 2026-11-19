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
		var base := _floor_local(float(m[0]), float(m[1]))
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
		var soot := PropKit.make("ash", _rng, 2.6)
		add_child(soot)
		soot.position = base
		for k in 2:
			var em := PropKit.make("ember", _rng, 0.3, "height", Vector3.ONE, _glow)
			add_child(em)
			em.position = base + Vector3(_rng.randf_range(-0.7, 0.7), 0.0, _rng.randf_range(-0.7, 0.7))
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
	if abandoned:
		_go_cold()


func hit_points() -> Array:
	var out: Array = []
	for m in den.get("mouths", []):
		out.append(_floor_world(float(m[0]), float(m[1])))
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
	if d < float(_enc.get("trigger_radius", 5.0)):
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
