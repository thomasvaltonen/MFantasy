class_name DrainMotes
extends Node3D
## Life being drawn out: faint red wisps leaving the victim and winding across to the one drinking. No beam.

const COUNT := 9
const SPEED := 2.0   ## metres per second

var _motes: Array[Flipbook] = []
var _travel := 0.0
var _t := 0.0


func _ready() -> void:
	for i in COUNT:
		var m := Flipbook.spawn(self, "drain_mote", 0.3 + 0.07 * (i % 3), true, 10.0 + i)
		m.visible = false
		_motes.append(m)


## `strength` is how much of the stream shows: a trickle while it is being warned of, all of it once it bites.
func flow(from: Vector3, to: Vector3, delta: float, strength := 1.0) -> void:
	_t += delta
	var span := to - from
	_travel = fposmod(_travel + delta * SPEED / maxf(span.length(), 0.5), 1.0)
	var side := span.cross(Vector3.UP).normalized()
	for i in COUNT:
		var m := _motes[i]
		var k := fposmod(_travel + float(i) / COUNT, 1.0)
		var swell := sin(PI * k)
		var wind := k * 7.0 + i * 2.4 + _t * 1.5
		m.visible = i < ceili(COUNT * strength)
		m.global_position = from + span * k + (side * sin(wind) + Vector3.UP * cos(wind)) * 0.22 * swell
		m.material.albedo_color = Color(1, 1, 1, 0.25 + 0.5 * swell * strength)
