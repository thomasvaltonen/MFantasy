class_name Stats
extends RefCounted
## Statit tason funktiona: arvo = base + growth * stat_level_scale * (taso - 1). Evoluutio vaihtaa myöhemmin taulukon.


static func value(table: Dictionary, stat: String, level: int) -> float:
	var s: Dictionary = table[stat]
	# Tasokohtainen kasvu on pienennetty (balance.json progression.stat_level_scale = 9/19): taso 20 vastaa entistä tasoa 10 (edistyminen hidastettu, 24.11.2026).
	return float(s["base"]) + float(s["growth"]) * float(DataDB.balance["progression"]["stat_level_scale"]) * float(level - 1)


static func all(table: Dictionary, level: int) -> Dictionary:
	var out := {"level": float(level)}
	for k in table:
		out[k] = value(table, k, level)
	return out
