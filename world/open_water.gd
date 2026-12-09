class_name OpenWater
extends Node3D
## Water queries for the open world: Region.water_level_at asks any node in the "water" group.

var surface: OpenSurface


func _ready() -> void:
	add_to_group("water")


func level_at(p: Vector3) -> float:
	return surface.level_at(p)
