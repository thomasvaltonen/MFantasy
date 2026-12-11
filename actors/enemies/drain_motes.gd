class_name DrainMotes
extends Node3D
## Clots of stolen life travelling along a drain thread, from the one losing it to the one drinking.

const COUNT := 4
const SPEED := 3.2   ## metres per second

var _motes: Array[Flipbook] = []
var _travel := 0.0


## Adds the motes to `thread`. The thread is a stretched box, so they ignore its transform.
static func on(thread: Node3D) -> DrainMotes:
	var m := DrainMotes.new()
	m.top_level = true
	thread.add_child(m)
	return m


func _ready() -> void:
	for i in COUNT:
		_motes.append(Flipbook.spawn(self, "drain_mote", 0.9, true, 12.0 + i))


func flow(from: Vector3, to: Vector3, delta: float) -> void:
	_travel = fposmod(_travel + delta * SPEED / maxf(from.distance_to(to), 0.5), 1.0)
	for i in COUNT:
		_motes[i].global_position = from.lerp(to, fposmod(_travel + float(i) / COUNT, 1.0))
