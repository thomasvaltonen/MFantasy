class_name Matchup
extends RefCounted
## One player form against one species, from data only (docs/plans/world/suunnitelma_luola.md V5): hits the player survives, win chance in a fair fight and when
## the creature is caught unaware. Fights are repeated with random misses and dodges (fixed seed), so the numbers are repeatable but rough: no movement,
## no skills beyond the form's own stats, no terrain. Assumptions: balance.json `matchup`.


## `form`, `level` describe the player. Returns {"survives": hits, "fair": 0..1, "surprise": 0..1}.
static func evaluate(form: String, level: int, species: String, seed_v := 1) -> Dictionary:
	var bal: Dictionary = DataDB.balance
	var cfg: Dictionary = bal["matchup"]
	var combat: Dictionary = bal["combat"]
	var me := fighter(form, level)
	var m: Dictionary = DataDB.monsters[species]
	var hit := float(me["hit"])
	var taken := damage_taken(me, species)
	var hp := float(me["hp"])
	var enemy_cycle := enemy_cycle_s(species)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var out := {"survives": int(ceil(hp / maxf(taken, 0.001))) - 1}
	for surprise in [false, true]:
		var wins := 0
		var rounds := int(cfg["rounds"])
		for _i in rounds:
			var mine := hp
			var theirs := float(m["max_hp"])
			var t_enemy := float(cfg["enemy_first_s"])
			var t := 0.0
			if surprise:
				theirs -= hit * (float(combat["sneak_attack_mult"]))
				t_enemy += float(cfg["surprise_head_start_s"])
			while theirs > 0.0 and mine > 0.0:
				if t >= t_enemy:
					if rng.randf() < float(cfg["enemy_hit_chance"]):
						mine -= taken
					t_enemy += enemy_cycle
					continue
				if rng.randf() < float(cfg["player_hit_chance"]):
					theirs -= hit
				t += float(cfg["player_swing_s"])
			if theirs <= 0.0 and mine > 0.0:
				wins += 1
		out["surprise" if surprise else "fair"] = float(wins) / float(rounds)
	return out


## The player side of a fight: hp, damage of one light swing, defense multiplier. Shared with Encounter (group fights).
static func fighter(form: String, level: int) -> Dictionary:
	var combat: Dictionary = DataDB.balance["combat"]
	var st := stats_of(form, level)
	var attack := 1.0 + float(combat["attack_stat_scale"]) * (float(st["attack"]) - float(combat["base_attack"]))
	var defense := 1.0 + float(combat["defense_stat_scale"]) * (float(st["defense"]) - float(combat["base_defense"]))
	var pl: Dictionary = DataDB.balance["player"]
	return {"hp": float(st["max_hp"]), "hit": float(pl["light"]["damage"]) * maxf(attack, 0.1), "defense": defense,
		"opener": float(pl["heavy"]["damage"]) * maxf(attack, 0.1) * float(combat["sneak_attack_mult"])}   # sneak strike with the heavy attack


## Damage one hit of the species does to this fighter (defense and the minimum share applied).
static func damage_taken(me: Dictionary, species: String) -> float:
	var raw := CombatMath.enemy_damage(DataDB.monsters[species])
	return maxf(raw / maxf(float(me["defense"]), 0.1), raw * float(DataDB.balance["combat"]["min_damage_taken_mult"]))


## Seconds between the species' attacks (wind-up, strike, recovery and the assumed pause between attacks).
static func enemy_cycle_s(species: String) -> float:
	var m: Dictionary = DataDB.monsters[species]
	return float(m["telegraph_time"]) + float(m["strike_time"]) + float(m["recover_time"]) + float(DataDB.balance["matchup"]["enemy_gap_s"])


## The form's stat table, grown the same way as RunState.evolve: each earlier form is taken to its level cap before evolving.
static func stats_of(form: String, level: int) -> Dictionary:
	var table: Dictionary = (DataDB.balance["stats"] as Dictionary).duplicate(true)
	for k in DataDB.forms[form].get("stat_mult", {}):
		table[k]["base"] = float(table[k]["base"]) * float(DataDB.forms[form]["stat_mult"][k])
		table[k]["growth"] = float(table[k]["growth"]) * float(DataDB.forms[form]["stat_mult"][k])
	var chain: Array = [form]
	while int(DataDB.forms[chain[0]].get("tier", 0)) > 0:
		chain.push_front((DataDB.forms[chain[0]]["from"] as Array)[0])
	if chain.size() > 1:
		chain[0] = "goblin_weak" if int(DataDB.forms[chain[0]].get("tier", 0)) > 0 else chain[0]
		if str(chain[0]) != "goblin_weak":
			chain.push_front("goblin_weak")
	for n in range(1, chain.size()):
		var f: Dictionary = DataDB.forms[chain[n]]
		var cap := int(DataDB.forms[chain[n - 1]]["level_cap"])
		var old := {}
		for k in table:
			old[k] = Stats.value(table, k, cap)
		for k in table:
			table[k]["base"] = float(old[k]) + float((f.get("bonus", {}) as Dictionary).get(k, 0.0))
			if (f.get("growth", {}) as Dictionary).has(k):
				table[k]["growth"] = float(f["growth"][k])
	return Stats.all(table, level)


## Species of a size class (monsters.json `size_class`).
static func of_class(cls: String) -> Array:
	var out: Array = []
	for id in DataDB.monsters:
		var m = DataDB.monsters[id]
		if m is Dictionary and str(m.get("size_class", "")) == cls:
			out.append(id)
	return out

