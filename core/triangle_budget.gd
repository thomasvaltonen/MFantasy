class_name TriangleBudget
extends Node
## Kolmiobudjetti: kuvan kolmioiden määrä pidetään enintään `balance.json` -> `world.triangle_budget.max` (500 000) kaikilla alueilla.
## Mittari on moottorin raportoima kuvan kolmiomäärä (varjopassit mukaan lukien). Ylittyessä tasoa (1 = täysi laatu) lasketaan, ja se skaalaa
## (1) etäisyysrajoja (LodUtil.set_range_scale: esineet, kasvillisuus), (2) automaattisen LOD:n kynnystä (Viewport.mesh_lod_threshold) ja
## Budjetin alle päästyä taso palautuu hitaasti (hystereesi, ei värinää).

var level := 1.0
var _t := 0.0
var _avg := 0.0


func _process(delta: float) -> void:
	var c: Dictionary = DataDB.balance["world"]["triangle_budget"]
	_t -= delta
	if _t > 0.0:
		return
	_t = float(c["check_s"])
	var tris := float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if tris <= 0.0:
		return   # ei piirtoa (headless)
	_avg = tris if _avg == 0.0 else lerpf(_avg, tris, 0.6)
	var maxt := float(c["max"])
	var new_level := level
	if _avg > maxt:
		new_level = maxf(float(c["min_level"]), level * clampf(maxt / _avg, 0.6, float(c["down"])))
	elif _avg < maxt * float(c["headroom"]) and level < 1.0:
		new_level = minf(1.0, level * float(c["up"]))
	if absf(new_level - level) > 0.004:
		level = new_level
		_apply()


func _apply() -> void:
	var c: Dictionary = DataDB.balance["world"]["triangle_budget"]
	LodUtil.near_keep = float(c["near_keep_m"])
	LodUtil.set_range_scale(lerpf(0.2, 1.0, level))
	var vp := get_viewport()
	if vp != null:
		vp.mesh_lod_threshold = lerpf(float(c["lod_threshold_max"]), 1.0, level)
