class_name CombatImpact
extends Node3D
## What a blow looks and sounds like on the thing it lands on (data/survival.json -> impact): flesh sprays, shell cracks,
## bone chips, stone dust, spirit wisps. Purely presentation; damage and reactions are the enemy's own business.

const LIFE := 1.0


static func material_of(family: String) -> Dictionary:
	var cfg: Dictionary = DataDB.survival["impact"]
	return cfg["materials"][str(cfg["families"].get(family, cfg["default"]))]


## `heavy` covers heavy blows and combo finishers; `lethal` is the blow that kills.
static func hit(target: Enemy, from_pos: Vector3, heavy: bool, lethal: bool) -> void:
	var host := target.get_parent()
	if host == null:
		return
	var mat := material_of(target.family())
	var away := target.global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	var at := target.global_position + Vector3(0, target.body_height * 0.55, 0) - away * target.body_radius * 0.8
	var fx := CombatImpact.new()
	host.add_child(fx)
	fx.global_position = at
	var strength := 2.0 if lethal else (1.5 if heavy else 1.0)
	var rgb: Array = mat["color"]
	var size := clampf(target.body_height * 0.024, 0.03, 0.065)
	fx._burst(Color(rgb[0], rgb[1], rgb[2]), int(float(mat["count"]) * strength), away, float(mat["speed"]) * (1.0 + 0.2 * strength), size, float(mat["gravity"]))
	if heavy or lethal:
		fx._sparks(away, int(2 * strength), size)
	fx.get_tree().create_timer(LIFE, false).timeout.connect(fx.queue_free)
	var quiet := 0.0 if target.body_height > 1.0 else -2.0
	Sfx.play_at("hit", at, quiet, 0.03)
	Sfx.play_at(str(mat["sound"]), at, quiet + (2.0 if heavy or lethal else 0.0), 0.03)
	if heavy or lethal:
		Sfx.play_at("hit_heavy", at, 2.0 if lethal else 0.0, 0.05)


func _burst(color: Color, count: int, away: Vector3, speed: float, size: float, gravity: float) -> void:
	var p := _particles(count, 0.4)
	p.direction = (away + Vector3.UP * 0.5).normalized()
	p.spread = 50.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.particle_flag_align_y = true
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var mesh := PrismMesh.new()   # faceted shards, like the rest of the world
	mesh.size = Vector3(size * 1.3, size * 1.6, size * 0.6)
	mesh.material = _unshaded(color)
	p.mesh = mesh
	p.emitting = true


## Short bright streaks at the point of contact, so the instant of the blow reads even in the dark.
func _sparks(away: Vector3, count: int, size: float) -> void:
	var p := _particles(count, 0.12)
	p.direction = away
	p.spread = 110.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3.ZERO
	p.particle_flag_align_y = true
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size * 0.2, size * 2.6, size * 0.2)
	mesh.material = _unshaded(Color(1.0, 0.93, 0.75))
	p.mesh = mesh
	p.emitting = true


func _particles(count: int, lifetime: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(count, 1)
	p.lifetime = lifetime
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


static func _unshaded(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	return m
