extends Node
## Osumatuntuma: hitstop ja kameran tärähdys.

signal shake(amount: float, duration: float)

var _stopping := false


func hitstop(duration: float, time_scale: float = 0.04) -> void:
	if _stopping or duration <= 0.0:
		return
	_stopping = true
	Engine.time_scale = time_scale
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_stopping = false


func reset() -> void:
	_stopping = false
	Engine.time_scale = 1.0
