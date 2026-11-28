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


static func launch(parent: Node, from: Vector3, to: Vector3) -> ThrownStone:
	var s := ThrownStone.new()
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
	Sfx.play_at("step_stone", global_position, 8.0, 0.0)
	get_tree().create_timer(0.14, false).timeout.connect(func() -> void: Sfx.play_at("step_stone", global_position, 3.0, 0.0, 1.35))
	var dust := CPUParticles3D.new()
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.amount = 14
	dust.lifetime = 0.7
	dust.direction = Vector3.UP
	dust.spread = 75.0
	dust.initial_velocity_min = 0.7
	dust.initial_velocity_max = 2.0
	dust.gravity = Vector3(0, -4.0, 0)
	var p := SphereMesh.new()
	p.radius = 0.035
	p.height = 0.07
	p.radial_segments = 4
	p.rings = 2
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.7, 0.65, 0.55)
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	p.material = pm
	dust.mesh = p
	add_child(dust)
	dust.emitting = true
	landed.emit(global_position)
	get_tree().create_timer(LIE_S, false).timeout.connect(queue_free)
