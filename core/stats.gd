class_name Stats
extends RefCounted
## Statit tason funktiona: arvo = base + growth * (taso - 1). Evoluutio vaihtaa myöhemmin taulukon.


static func value(table: Dictionary, stat: String, level: int) -> float:
	var s: Dictionary = table[stat]
	return float(s["base"]) + float(s["growth"]) * float(level - 1)


static func all(table: Dictionary, level: int) -> Dictionary:
	var out := {"level": float(level)}
	for k in table:
		out[k] = value(table, k, level)
	return out
