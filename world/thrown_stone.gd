class_name ThrownStone
extends Node3D
## Heitetty kivi: lentää kaaressa, kolahtaa, pöllyttää ja houkuttelee uteliaat paikalle. `landed` annetaan perillä.

signal landed(at: Vector3)

const SPEED := 15.0
const LIE_S := 8.0

var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _t := 0.0
var _len := 0.5
var _arc := 1.0
var _down := false
var _mesh: MeshInstance3D
var scented := false


static func launch(parent: Node, from: Vector3, to: Vector3, p_scented := false) -> ThrownStone:
	var s := ThrownStone.new()
	s.scented = p_scented
	s._from = from
	s._to = to + Vector3(0, 0.06, 0)
	var d := from.distance_to(to)
	s._len = clampf(d / SPEED, 0.25, 1.1)
	s._arc = 0.4 + d * 0.08
	parent.add_child(s)
	s.global_position = from
	return s


func _ready() -> void:
	add_to_group("thrown_stones")
	_mesh = MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.09
	m.height = 0.14
	m.radial_segments = 6
	m.rings = 3
	_mesh.mesh = m
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.52, 0.48)
	mat.roughness = 1.0
	mat.emission_enabled = true
	mat.emission = Color(0.55, 0.52, 0.48)
	mat.emission_energy_multiplier = 0.25   # näkyy hämärässäkin
	_mesh.material_override = mat
	add_child(_mesh)
	Sfx.play_at("swing_light", _from, -4.0)


func _process(delta: float) -> void:
	if _down:
		return
	_t += delta
	var k := minf(_t / _len, 1.0)
	global_position = _from.lerp(_to, k) + Vector3.UP * sin(PI * k) * _arc
	_mesh.rotation += Vector3(11.0, 7.0, 0.0) * delta
	if k >= 1.0:
		_land()


func _land() -> void:
	_down = true
	Sfx.play_at("step_stone", global_position, -9.0 if scented else 8.0, 0.0)
	if not scented:
		get_tree().create_timer(0.14, false).timeout.connect(func() -> void: Sfx.play_at("step_stone", global_position, 3.0, 0.0, 1.35))
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.amount = 8
	dust.lifetime = 0.48
	dust.anim_offset_max = 1.0
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 0.34
	dust.initial_velocity_max = 0.85
	dust.gravity = Vector3(0, -1.6, 0)
	dust.scale_amount_min = 0.55
	dust.scale_amount_max = 1.1
	dust.angle_min = -18.0
	dust.angle_max = 18.0
	var fade := Gradient.new()
	var tint := Color(0.72, 0.34, 0.24) if scented else Color(0.91, 0.84, 0.74)
	fade.set_color(0, Color(tint, 0.0))
	fade.add_point(0.13, Color(tint, 0.66))
	fade.set_color(fade.get_point_count() - 1, Color(0.8, 0.73, 0.64, 0.0))
	dust.color_ramp = fade
	var p := QuadMesh.new()
	p.size = Vector2(0.36, 0.45)
	p.material = preload("res://assets/vfx/stone_dust.tres")
	dust.mesh = p
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	dust.emitting = true
	landed.emit(global_position)
	get_tree().create_timer(LIE_S, false).timeout.connect(queue_free)
