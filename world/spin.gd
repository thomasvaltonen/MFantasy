extends Node3D
## Slow turning part (windmill sails).
var speed := 0.35


func _process(delta: float) -> void:
	rotate_object_local(Vector3.BACK, speed * delta)
