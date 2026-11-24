class_name Progression
extends RefCounted
## Taso, kokemus ja taitopisteet.

signal leveled(new_level: int)

var level: int = 1
var xp: float = 0.0
var skill_points: int = 0
var cap_override: int = 0  # muodon oma tasokatto (0 = balance.json)
var tier: int = 0          # muodon taso evoluutiopuussa: XP-käyrä vaikeutuu joka evoluutiolla (xp_tier_mult)
var cfg: Dictionary


func _init(p_cfg: Dictionary) -> void:
	cfg = p_cfg


func level_cap() -> int:
	return cap_override if cap_override > 0 else int(cfg["level_cap"])


func xp_needed(for_level: int = -1) -> float:
	var l := level if for_level < 0 else for_level
	return roundf(float(cfg["xp_base"]) * pow(float(cfg["xp_growth"]), l - 1) * pow(float(cfg["xp_tier_mult"]), tier))


## Taitopisteitä num/den per taso (balance.json skill_points_num / skill_points_den; nyt 1/1 eli yksi piste joka tasolla).
func _points_for_level(l: int) -> int:
	var num := int(cfg["skill_points_num"])
	var den := int(cfg["skill_points_den"])
	return (l * num) / den - ((l - 1) * num) / den


func at_cap() -> bool:
	return level >= level_cap()


## Palauttaa kuinka monta tasoa nousi. Katossa kokemus kertyy talteen (evoluutiota varten).
func add_xp(amount: float) -> int:
	xp += amount
	var gained := 0
	while not at_cap() and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		skill_points += _points_for_level(level)
		gained += 1
		leveled.emit(level)
	return gained
