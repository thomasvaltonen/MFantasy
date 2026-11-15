class_name Vitals
extends RefCounted
## HP, MP ja Stamina. Ei riipu solmuista, joten testattavissa ilman peliä.

var max_hp: float
var hp: float
var max_stamina: float
var stamina: float
var stamina_regen: float
var regen_delay: float
var max_mp: float = 0.0
var mp: float = 0.0
var mp_regen: float = 0.0
var _since_spend: float = 999.0


func _init(p_max_hp: float, p_max_stamina: float, p_regen: float, p_regen_delay: float, p_max_mp: float = 0.0, p_mp_regen: float = 0.0) -> void:
	max_hp = p_max_hp
	hp = p_max_hp
	max_stamina = p_max_stamina
	stamina = p_max_stamina
	stamina_regen = p_regen
	regen_delay = p_regen_delay
	max_mp = p_max_mp
	mp = p_max_mp
	mp_regen = p_mp_regen


func is_dead() -> bool:
	return hp <= 0.0


func damage(amount: float) -> float:
	var dealt := minf(amount, hp)
	hp -= dealt
	return dealt


func heal(amount: float) -> void:
	hp = minf(max_hp, hp + amount)


func heal_fraction(frac: float) -> void:
	heal(max_hp * frac)
	stamina = minf(max_stamina, stamina + max_stamina * frac)
	mp = minf(max_mp, mp + max_mp * frac)


## Päivittää maksimit. Kasvu lisätään myös nykyiseen arvoon, lasku leikkaa.
func set_maximums(p_hp: float, p_stamina: float, p_mp: float) -> void:
	hp = clampf(hp + maxf(0.0, p_hp - max_hp), 0.0, p_hp) if hp > 0.0 else 0.0
	stamina = clampf(stamina + maxf(0.0, p_stamina - max_stamina), 0.0, p_stamina)
	mp = clampf(mp + maxf(0.0, p_mp - max_mp), 0.0, p_mp)
	max_hp = p_hp
	max_stamina = p_stamina
	max_mp = p_mp


func can_spend(amount: float) -> bool:
	return stamina >= amount


## Kuluttaa kerralla. Palauttaa false, jos Staminaa ei ole tarpeeksi.
func spend_stamina(amount: float) -> bool:
	if stamina < amount:
		return false
	stamina -= amount
	_since_spend = 0.0
	return true


func spend_mp(amount: float) -> bool:
	if mp < amount:
		return false
	mp -= amount
	return true


## Jatkuva kulutus (juoksu). Palauttaa false, kun Stamina loppuu.
func drain_stamina(amount: float) -> bool:
	_since_spend = 0.0
	stamina = maxf(0.0, stamina - amount)
	return stamina > 0.0


func tick(delta: float, mp_regen_mult: float = 1.0) -> void:
	_since_spend += delta
	if _since_spend >= regen_delay:
		stamina = minf(max_stamina, stamina + stamina_regen * delta)
	mp = minf(max_mp, mp + mp_regen * mp_regen_mult * delta)
