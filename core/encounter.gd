class_name Encounter
extends RefCounted
## A whole fight, not one creature at a time (docs/suunnitelma_ekosysteemi.md): the player against a roster of creatures that join the fight at
## different moments. The roster comes from a real measurement in the game (debug/encounter_probe.tscn: who actually joins when the player fights
## at a spot, through groups, nests, combat noise and alarms), so the individual, its group and its nest are judged together.
## The fight itself is rough, like Matchup: the player stands and swings at the weakest creature in reach, every creature that has reached the
## player attacks on its own rhythm, misses and dodges are random (fixed seed). Assumptions and the class limits: balance.json `encounter`.


## `roster`: [{species, at (s when it reaches the player), until (s when it leaves the fight, optional), cycle (s between its attacks as measured
## in the game, optional; without it the data timings are used, which are far slower than the game: measured 6.12.2026)}].
## Returns {win (0..1), hp_left (mean share of hp left in won fights), secs (mean length of won fights), peak (most creatures attacking at once),
## xp, class (favorable / challenging / dangerous / overwhelming)}.
static func evaluate(form: String, level: int, roster: Array, surprise := false, seed_v := 1) -> Dictionary:
	var cfg: Dictionary = DataDB.balance["encounter"]
	var mcfg: Dictionary = DataDB.balance["matchup"]
	var me := Matchup.fighter(form, level)
	var foes: Array = []
	var xp := 0.0
	for r in roster:
		var sp := str(r["species"])
		var m: Dictionary = DataDB.monsters[sp]
		foes.append({"hp": float(m["max_hp"]), "at": float(r.get("at", 0.0)), "until": float(r.get("until", INF)),
			"taken": Matchup.damage_taken(me, sp), "cycle": float(r["cycle"]) if float(r.get("cycle", 0.0)) > 0.0 else Matchup.enemy_cycle_s(sp)})
		xp += float(m.get("xp", 0.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var rounds := int(cfg["rounds"])
	var horizon := float(cfg["horizon_s"])
	var dt := 0.05
	var wins := 0
	var hp_left := 0.0
	var secs := 0.0
	var peak := 0
	for _i in rounds:
		var hp := float(me["hp"])
		var left: Array = []
		var next_hit: Array = []
		for f in foes:
			left.append(float(f["hp"]))
			next_hit.append(float(f["at"]) + float(mcfg["enemy_first_s"]) + (float(mcfg["surprise_head_start_s"]) if surprise else 0.0))
		if surprise and not foes.is_empty():
			var first := _first_arrival(foes)
			left[first] = float(left[first]) - float(me["hit"]) * float(DataDB.balance["combat"]["sneak_attack_mult"])
		var t := 0.0
		var swing_t := 0.0
		while t < horizon and hp > 0.0:
			var alive := 0
			var waiting := 0
			var engaged := 0
			var target := -1
			for k in foes.size():
				if float(left[k]) <= 0.0 or t >= float(foes[k]["until"]):
					continue
				alive += 1
				if t < float(foes[k]["at"]):
					waiting += 1
					continue
				engaged += 1
				if target < 0 or float(left[k]) < float(left[target]):
					target = k
				if t >= float(next_hit[k]):
					if rng.randf() < float(mcfg["enemy_hit_chance"]):
						hp -= float(foes[k]["taken"])
					next_hit[k] = float(next_hit[k]) + float(foes[k]["cycle"])
			peak = maxi(peak, engaged)
			if alive == 0:
				break
			if target >= 0 and t >= swing_t:
				if rng.randf() < float(mcfg["player_hit_chance"]):
					left[target] = float(left[target]) - float(me["hit"])
				swing_t = t + float(mcfg["player_swing_s"])
			t += dt
		var all_down := true
		for k in foes.size():
			if float(left[k]) > 0.0 and t < float(foes[k]["until"]):
				all_down = false
		if hp > 0.0 and all_down:
			wins += 1
			hp_left += hp / float(me["hp"])
			secs += t
	var win := float(wins) / float(rounds)
	var share := hp_left / float(wins) if wins > 0 else 0.0
	return {"win": win, "hp_left": share, "secs": secs / float(wins) if wins > 0 else INF, "peak": peak, "xp": xp, "class": classify(win, share)}


## Threat class from the win chance and how much health a won fight leaves (balance.json encounter.classes, strongest first).
static func classify(win: float, hp_left: float) -> String:
	for c in DataDB.balance["encounter"]["classes"]:
		if win >= float(c["win"]) and hp_left >= float(c.get("hp_left", 0.0)):
			return str(c["id"])
	return "overwhelming"


static func _first_arrival(foes: Array) -> int:
	var best := 0
	for k in foes.size():
		if float(foes[k]["at"]) < float(foes[best]["at"]):
			best = k
	return best
