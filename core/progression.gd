class_name Progression
extends RefCounted
## Taso, kokemus ja taitopisteet.

signal leveled(new_level: int)

var level: int = 1
var xp: float = 0.0
var skill_points: int = 0
var cap_override: int = 0  # muodon oma tasokatto (0 = balance.json)
var cfg: Dictionary


func _init(p_cfg: Dictionary) -> void:
	cfg = p_cfg


func level_cap() -> int:
	return cap_override if cap_override > 0 else int(cfg["level_cap"])


func xp_needed(for_level: int = -1) -> float:
	var l := level if for_level < 0 else for_level
	return roundf(float(cfg["xp_base"]) * pow(float(cfg["xp_growth"]), l - 1))


func at_cap() -> bool:
	return level >= level_cap()


## Palauttaa kuinka monta tasoa nousi. Katossa kokemus kertyy talteen (evoluutiota varten).
func add_xp(amount: float) -> int:
	xp += amount
	var gained := 0
	while not at_cap() and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		if level % int(cfg.get("skill_points_every", 1)) == 0:
			skill_points += int(cfg["skill_points_per_level"])   # taitopisteitä vähemmän: pisteet vain joka n. tasolla
		gained += 1
		leveled.emit(level)
	return gained
