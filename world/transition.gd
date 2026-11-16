class_name Transition
extends Area3D
## Alueiden välinen siirtymä käytävän päässä. Kun pelaaja astuu sisään, maailma lataa kohdealueen (häivytyksen aikana).

signal triggered(transition: Transition)

var def: Dictionary
var region_id := ""
var requires: Dictionary = {}
var blocked_msg := ""
var _warn_t := 0.0
var enabled_at := 0.0  # ei laukea ennen tätä aikaa (estää edestakaisen hyppimisen saapumisen jälkeen)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # pelaaja on tasolla 2 (tarkistetaan player.gd:ssä)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.2, 4.0, 3.2)
	cs.shape = bs
	cs.position.y = 1.4
	add_child(cs)
	body_entered.connect(_on_body)
	add_to_group("transitions")


func _on_body(b: Node3D) -> void:
	if not (b is Player) or Time.get_ticks_msec() / 1000.0 < enabled_at:
		return
	if not requires.is_empty() and not Conditions.evaluate(requires, GameState.run.ctx()):
		var now := Time.get_ticks_msec() / 1000.0
		if now >= _warn_t:
			_warn_t = now + 4.0
			Events.message.emit(blocked_msg if blocked_msg != "" else "[Tie ei avaudu.]", "warn")
		return
	triggered.emit(self)
