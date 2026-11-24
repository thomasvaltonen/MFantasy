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
	var tiers: Array = cfg["xp_tiers"]
	if tier < tiers.size():
		var t: Dictionary = tiers[tier]
		return roundf(float(t["first"]) * pow(growth_for(float(t["total"]), float(t["first"]), maxi(level_cap() - 1, 1)), l - 1))
	return roundf(float(cfg["xp_base"]) * pow(float(cfg["xp_growth"]), l - 1))


static var _growth_cache := {}


## Tason kasvukerroin g, jolla n tason XP-summa on total, kun ensimmäinen taso maksaa first: first * (g^n - 1) / (g - 1) = total (jakoväli).
static func growth_for(total: float, first: float, n: int) -> float:
	var key := "%s_%s_%d" % [total, first, n]
	if _growth_cache.has(key):
		return _growth_cache[key]
	var lo := 0.5
	var hi := 3.0
	for _i in 80:
		var g := (lo + hi) * 0.5
		var s := first * float(n) if absf(g - 1.0) < 0.000001 else first * (pow(g, n) - 1.0) / (g - 1.0)
		if s < total:
			lo = g
		else:
			hi = g
	_growth_cache[key] = (lo + hi) * 0.5
	return _growth_cache[key]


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
