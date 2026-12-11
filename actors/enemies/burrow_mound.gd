class_name BurrowMound
extends Node3D
## The ground heaving where something digs underneath: a churning heap of soil that leaves broken earth behind it,
## and the burst of clods when it breaks the surface.

const SOIL := Color(0.52, 0.37, 0.21)
const STONE := Color(0.5, 0.45, 0.37)

var _clods: Array = []   ## {mesh, home, phase}
var _t := 0.0
var _last := Vector3.INF
var _rng := RandomNumberGenerator.new()
var _mat: StandardMaterial3D


func _ready() -> void:
	_rng.randomize()
	_mat = Faceted.material(SOIL, 0.28)
	var stone := Faceted.material(STONE, 0.28)
	var heap := Faceted.instance(Faceted.rock(0.55, _rng, 0.5), _mat)
	add_child(heap)
	_clods.append({"mesh": heap, "home": Vector3(0, 0.08, 0), "phase": 0.0})
	for i in 16:
		var a := _rng.randf() * TAU
		var d := _rng.randf_range(0.18, 0.72)
		var clod := Faceted.instance(Faceted.rock(_rng.randf_range(0.09, 0.22) * (1.25 - d), _rng), stone if i % 4 == 0 else _mat)
		clod.rotation = Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * TAU
		add_child(clod)
		_clods.append({"mesh": clod, "home": Vector3(cos(a) * d, lerpf(0.34, 0.03, d / 0.72), sin(a) * d), "phase": _rng.randf() * TAU})


func _process(delta: float) -> void:
	_t += delta
	for c in _clods:
		var m: MeshInstance3D = c["mesh"]
		var phase: float = c["phase"]
		m.position = (c["home"] as Vector3) + Vector3(0, maxf(sin(_t * 13.0 + phase), 0.0) * 0.12, 0)
		if phase != 0.0:
			m.rotate_x(delta * sin(_t * 3.0 + phase) * 2.5)
	if _last == Vector3.INF or global_position.distance_to(_last) > 0.32:
		_last = global_position
		_leave_behind()


## A broken bit of floor that settles back down where the mound passed.
func _leave_behind() -> void:
	var host := get_parent().get_parent()
	for i in 3:
		var clod := Faceted.instance(Faceted.rock(_rng.randf_range(0.07, 0.16), _rng, 0.6), _mat)
		host.add_child(clod)
		clod.global_position = global_position + Vector3(_rng.randf_range(-0.4, 0.4), 0.05, _rng.randf_range(-0.4, 0.4))
		var tw := clod.create_tween()
		tw.tween_interval(0.7)
		tw.tween_property(clod, "position:y", clod.position.y - 0.22, 0.8)
		tw.tween_callback(clod.queue_free)


## Clods thrown up and falling back.
static func burst(host: Node, at: Vector3, count: int, force: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var mat := Faceted.material(SOIL, 0.28)
	var stone := Faceted.material(STONE, 0.28)
	for i in count:
		var clod := Faceted.instance(Faceted.rock(rng.randf_range(0.06, 0.17), rng), stone if i % 3 == 0 else mat)
		host.add_child(clod)
		var a := rng.randf() * TAU
		var from := at + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.0, 0.5)
		clod.global_position = from
		var out := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.4, 0.45 * force)
		var up := rng.randf_range(0.5 * force, force)
		var flight := 2.0 * up / 12.0
		var spin := Vector3(rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0), rng.randf_range(-9.0, 9.0))
		var tw := clod.create_tween()
		tw.tween_method(func(s: float) -> void:
			clod.global_position = from + out * s + Vector3(0, up * s - 6.0 * s * s, 0)
			clod.rotation = spin * s, 0.0, flight, flight)
		tw.tween_interval(0.5)
		tw.tween_property(clod, "scale", Vector3.ONE * 0.05, 0.6)
		tw.tween_callback(clod.queue_free)
	AbilityFx.burst(host, at + Vector3(0, 0.1, 0), SOIL, count, force * 0.7, 0.07)
