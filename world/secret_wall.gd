class_name SecretWall
extends Node3D
## Haurastunut seinä: raskas isku murtaa sen ja paljastaa salahuoneen. Arviointi vihjaa siitä.

signal broken(index: int)

var index := 0
var cell := Vector2i.ZERO
var _opened := false


func _ready() -> void:
	add_to_group("secret_walls")


func hit(strong: bool) -> void:
	if _opened or not strong:
		return
	_opened = true
	broken.emit(index)
	queue_free()


func appraise_lines(level: int) -> Array:
	var lines: Array = ["Haurastunut seinä"]
	if level >= 2:
		lines.append("Kuulostaa ontolta.")
	if level >= 3:
		lines.append("Raskas isku murtaisi sen.")
	return lines
