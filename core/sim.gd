class_name Sim
extends RefCounted
## Bottiajo: simuloi tasapainotusta varten pelaajan etenemistä ilman grafiikkaa oikealla RunState-logiikalla.
## Taistelu ratkaistaan odotusarvoilla (tuhoajan DPS vs. vihollisen HP ja vahinko), ei ruudulla.

const ARCHETYPES := {
	# heavy: raskaiden iskujen osuus, sneak: huomaamattoman aloituksen todennäköisyys,
	# mushrooms/minerals: syötäviä löydetty per kohtaaminen, dodge: kuinka suuri osa iskuista väistetään
	"brute": {"heavy": 0.6, "sneak": 0.0, "mushrooms": 0.1, "minerals": 0.05, "dodge": 0.35},
	"shadow": {"heavy": 0.05, "sneak": 0.7, "mushrooms": 0.1, "minerals": 0.05, "dodge": 0.5},
	"spore": {"heavy": 0.2, "sneak": 0.1, "mushrooms": 0.9, "minerals": 0.05, "dodge": 0.4},
	"stone": {"heavy": 0.3, "sneak": 0.0, "mushrooms": 0.1, "minerals": 0.6, "dodge": 0.1},
	"mixed": {"heavy": 0.3, "sneak": 0.2, "mushrooms": 0.3, "minerals": 0.2, "dodge": 0.35},
}

const TRAVEL_S := 28.0  # keskimääräinen aika kohtaamisten välillä
const LIGHT_CYCLE := 0.45  # kevyen iskun kokonaisaika (s)
const HEAVY_CYCLE := 1.15


## Yksi simuloitu kierros. Palauttaa {first_evo_s, second_evo_s, first_form, second_form, kills, died, minutes}.
static func simulate_run(rng: RandomNumberGenerator, archetype: String, max_minutes: float = 60.0, zone_id: String = "r1") -> Dictionary:
	var bal: Dictionary = DataDB.balance
	var run := RunState.new(bal, DataDB.skills, DataDB.forms, DataDB.items)
	var arch: Dictionary = ARCHETYPES[archetype]
	var zone: Dictionary = DataDB.regions["regions"][zone_id]
	var t := 0.0
	var res := {"first_evo_s": -1.0, "second_evo_s": -1.0, "first_form": "", "second_form": "", "kills": 0, "died": false, "minutes": 0.0, "level": 1}
	while t < max_minutes * 60.0:
		# valitse vihollinen vyöhykkeen taulukosta (eliitti satunnaisesti)
		var type_id := _pick(rng, zone["monsters"])
		var leaders: Array = []
		for n in zone.get("nests", []):
			if n.has("leader"):
				leaders.append(str(n["leader"]))
		if rng.randf() < 0.12 and not leaders.is_empty():
			type_id = leaders[rng.randi() % leaders.size()]
		var m: Dictionary = DataDB.monsters[type_id]
		var hp: float = float(m["max_hp"])   # lajin kiinteä arvo (ei alue- tai tasoskaalausta)
		var dmg: float = CombatMath.enemy_damage(m)
		# Pelaajan teho
		var atk_mult := 1.0 + float(bal["combat"]["attack_stat_scale"]) * (run.stat("attack") - float(bal["combat"]["base_attack"]))
		atk_mult *= 1.0 + run.mod("damage_mult")
		var light: Dictionary = bal["player"]["light"]
		var heavy: Dictionary = bal["player"]["heavy"]
		var heavy_share: float = arch["heavy"]
		var avg_dmg := (1.0 - heavy_share) * float(light["damage"]) + heavy_share * float(heavy["damage"]) * (1.0 + run.mod("heavy_damage_mult"))
		var avg_cycle := (1.0 - heavy_share) * LIGHT_CYCLE + heavy_share * HEAVY_CYCLE
		var dps := avg_dmg * atk_mult / avg_cycle * 0.85  # 15 % menee ohi / väistöön
		var sneak_opening := rng.randf() < float(arch["sneak"])
		var opener := 0.0
		if sneak_opening:
			opener = float(light["damage"]) * atk_mult * (float(bal["combat"]["sneak_attack_mult"]) + run.mod("sneak_attack_mult"))
		var fight_time := maxf(0.5, (hp - opener) / maxf(dps, 0.1))
		var enemy_cycle := float(m["telegraph_time"]) + float(m["strike_time"]) + float(m["recover_time"]) + 0.8
		var hits := fight_time / enemy_cycle * (1.0 - float(arch["dodge"]) - 0.5 * run.mod("dodge_iframes_add") * 10.0)
		hits = maxf(0.0, hits)
		var defense := 1.0 + float(bal["combat"]["defense_stat_scale"]) * (run.defense_value() - float(bal["combat"]["base_defense"]))
		var dmg_taken := hits * dmg / defense
		if dmg_taken > run.stat("max_hp") * 0.75:
			t += TRAVEL_S * 0.6  # liian vaarallinen: bottipelaaja väistää
			run.add_counter("dark_seconds", TRAVEL_S * 0.6)
			continue
		# kohtaamisen laskurit
		var n_attacks := fight_time / avg_cycle
		run.add_counter("attacks_light", n_attacks * (1.0 - heavy_share))
		run.add_counter("attacks_heavy", n_attacks * heavy_share)
		run.add_counter("hits_landed", n_attacks * 0.85)
		run.add_counter("damage_dealt", hp)
		run.add_counter("damage_taken", dmg_taken)
		run.add_counter("damage_taken_physical", dmg_taken)
		run.add_counter("dodges", fight_time * 0.4 * float(arch["dodge"]))
		run.add_counter("sprint_seconds", 5.0)
		run.add_counter("kills", 1.0)
		if sneak_opening:
			run.add_counter("sneak_attacks", 1.0)
			run.add_counter("sneak_seconds", 9.0)
			if opener >= hp * 0.6:
				run.add_counter("kills_while_hidden", 1.0)
		run.add_counter("dark_seconds", TRAVEL_S + fight_time)
		for _i in int(floor(float(arch["mushrooms"]))) + (1 if rng.randf() < float(arch["mushrooms"]) - floorf(float(arch["mushrooms"])) else 0):
			run.eat("glow_mushroom")
		if rng.randf() < float(arch["minerals"]):
			run.eat("mineral")
		var player_hp := run.stat("max_hp") + run.mod("max_hp_add")
		var enemy_damage := CombatMath.enemy_damage(m)
		var dmg_p := float(bal["player"]["light"]["damage"]) * maxf(0.2, 1.0 + run.mod("damage_mult"))
		var hits_to_die := player_hp / maxf(enemy_damage, 0.1)
		var hits_to_kill := float(m["max_hp"]) / maxf(dmg_p, 0.1)
		var speed := Survival.attack_speed_factor(Survival.attack_cycle(m))
		var threat := Survival.threat_label(hits_to_kill / maxf(hits_to_die, 0.1) * speed)
		run.add_xp(run.kill_xp(type_id, Survival.additive_kill_xp(float(m["xp"]), 1.0, threat)))
		res["kills"] = int(res["kills"]) + 1
		t += TRAVEL_S + fight_time + dmg_taken * 0.5  # lepo haavojen jälkeen
		# evoluutio heti kun mahdollista; valinta arkkityypin mukaan
		if run.can_evolve():
			var choice := _choose_form(run, archetype, rng)
			var tier := int(DataDB.forms[choice]["tier"])
			if tier == 1 and float(res["first_evo_s"]) < 0.0:
				res["first_evo_s"] = t
				res["first_form"] = choice
			elif tier == 2 and float(res["second_evo_s"]) < 0.0:
				res["second_evo_s"] = t
				res["second_form"] = choice
			run.evolve(choice)
			if tier >= 2:
				break
	res["minutes"] = t / 60.0
	res["level"] = run.progression.level
	return res


static func _pick(rng: RandomNumberGenerator, list: Array) -> String:
	var total := 0.0
	for e in list:
		total += float(e["weight"])
	var roll := rng.randf() * total
	for e in list:
		roll -= float(e["weight"])
		if roll <= 0.0:
			return str(e["type"])
	return str(list[-1]["type"])


## Valitsee muodon, joka vastaa arkkityyppiä; muuten satunnaisen saatavilla olevan.
static func _choose_form(run: RunState, archetype: String, rng: RandomNumberGenerator) -> String:
	var avail := run.available_forms()
	var prefer := {"brute": ["goblin_crusher", "goblin_brute"], "shadow": ["goblin_assassin", "goblin_shadow"], "spore": ["goblin_myco", "goblin_spore"], "stone": ["goblin_stone"]}
	for id in prefer.get(archetype, []):
		if id in avail:
			return id
	return avail[rng.randi() % avail.size()]


## Raportti: aika ensimmäiseen/toiseen evoluutioon ja haarojen jakauma arkkityypeittäin.
static func report(runs_per_archetype: int, seed_value: int = 1) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out := {}
	for a in ARCHETYPES:
		print("  sim: %s (%d rounds)" % [str(a), runs_per_archetype])   # progress line: the test runner's idle watchdog must not mistake a long simulation for a hang
		var firsts: Array[float] = []
		var seconds: Array[float] = []
		var forms1 := {}
		var forms2 := {}
		var stuck := 0
		for _i in runs_per_archetype:
			var r := simulate_run(rng, a)
			if float(r["first_evo_s"]) < 0.0:
				stuck += 1
				continue
			firsts.append(float(r["first_evo_s"]) / 60.0)
			forms1[r["first_form"]] = int(forms1.get(r["first_form"], 0)) + 1
			if float(r["second_evo_s"]) >= 0.0:
				seconds.append(float(r["second_evo_s"]) / 60.0)
				forms2[r["second_form"]] = int(forms2.get(r["second_form"], 0)) + 1
		out[a] = {
			"runs": runs_per_archetype, "stuck_before_first": stuck,
			"first_evo_min": _stats(firsts), "second_evo_min": _stats(seconds),
			"tier1_forms": forms1, "tier2_forms": forms2,
		}
	return out


static func _stats(values: Array[float]) -> Dictionary:
	if values.is_empty():
		return {"n": 0}
	values.sort()
	var sum := 0.0
	for v in values:
		sum += v
	return {"n": values.size(), "mean": snappedf(sum / values.size(), 0.1), "p10": snappedf(values[int(values.size() * 0.1)], 0.1), "p90": snappedf(values[int(values.size() * 0.9)], 0.1)}
