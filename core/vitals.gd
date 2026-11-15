class_name Vitals
extends RefCounted
## HP ja Stamina. Ei riipu solmuista, joten testattavissa ilman peliä.

var max_hp: float
var hp: float
var max_stamina: float
var stamina: float
var stamina_regen: float
var regen_delay: float
var _since_spend: float = 999.0


func _init(p_max_hp: float, p_max_stamina: float, p_regen: float, p_regen_delay: float) -> void:
	max_hp = p_max_hp
	hp = p_max_hp
	max_stamina = p_max_stamina
	stamina = p_max_stamina
	stamina_regen = p_regen
	regen_delay = p_regen_delay


func is_dead() -> bool:
	return hp <= 0.0


func damage(amount: float) -> float:
	var dealt := minf(amount, hp)
	hp -= dealt
	return dealt


func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)


func can_spend(amount: float) -> bool:
	return stamina >= amount


## Kuluttaa kerralla. Palauttaa false, jos Staminaa ei ole tarpeeksi.
func spend_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina -= amount
	_since_spend = 0.0
	return true


## Jatkuva kulutus (juoksu). Palauttaa false, kun Stamina loppuu.
func drain_stamina(amount: float) -> bool:
	_since_spend = 0.0
	stamina = maxf(0.0, stamina - amount)
	return stamina > 0.0


func tick(delta: float) -> void:
	_since_spend += delta
	if _since_spend >= regen_delay:
		stamina = minf(max_stamina, stamina + stamina_regen * delta)
