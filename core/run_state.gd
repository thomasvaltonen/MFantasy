class_name RunState
extends RefCounted
## Yhden kierroksen eteneminen: muoto, taso, taidot, laskurit, nälkä. Ei solmuja, joten testattavissa.

signal message(text: String, kind: String)
signal changed  # taso, taidot tai muoto muuttuivat -> johdetut arvot pitää päivittää
signal evolved(form_id: String)

var balance: Dictionary
var defs: Dictionary
var forms: Dictionary
var items: Dictionary
var counters: Dictionary = {}
var flags: Dictionary = {}   # on/off switches (condition source "flag"), e.g. "hooded"; not saved
var progression: Progression
var skills: SkillSet
var equipment: Equipment
var discovered: Dictionary = {}
## Pelin aloitusmuoto: vauvagoblin. Testit asettavat tilalle heikon goblinin (`tests/pre_run.gd`), jotta tasapaino- ja evoluutiotestit lähtevät aikuisesta aloitusmuodosta.
static var start_form := "goblin_baby"
var form_id: String = start_form
var form_history: Array = [start_form]
var seen_forms: Dictionary = {}  # muodot, joiden ehdot ovat joskus täyttyneet tällä kierroksella
var stat_table: Dictionary = {}  # {stat: {base, growth}}, muuttuu evoluutiossa
var hunger: float = 0.0
var pouch: Dictionary = {}  # esine -> määrä (lahjoiksi)
var _hunger_warned := 0


func _init(p_balance: Dictionary, p_skill_defs: Dictionary, p_forms: Dictionary = {}, p_items: Dictionary = {}) -> void:
	balance = p_balance
	defs = p_skill_defs
	forms = p_forms
	items = p_items
	stat_table = (balance["stats"] as Dictionary).duplicate(true)
	progression = Progression.new(balance["progression"])
	if forms.has(form_id):
		progression.cap_override = int(forms[form_id]["level_cap"])
		progression.tier = int(forms[form_id]["tier"])
		# vauvamuoto on merkittävästi heikompi (`stat_mult`); kasvaessa taulukko palautuu normaaliksi (ks. evolve)
		var sm: Dictionary = forms[form_id].get("stat_mult", {})
		for k in sm:
			stat_table[k]["base"] = float(stat_table[k]["base"]) * float(sm[k])
			stat_table[k]["growth"] = float(stat_table[k]["growth"]) * float(sm[k])
	skills = SkillSet.new(defs, balance["mastery"])
	equipment = Equipment.new(DataDB.equipment, defs)
	equipment.changed.connect(func() -> void: changed.emit())
	for id in defs:
		if defs[id].get("start", false):
			skills.grant(id, true)
	skills.unlocked.connect(_on_unlocked)
	skills.leveled.connect(_on_skill_leveled)
	skills.merged.connect(_on_merged)
	skills.merge_ready.connect(_on_merge_ready)
	progression.leveled.connect(_on_leveled)
	hunger = float(balance.get("hunger", {}).get("start", 80.0))


func ctx() -> Dictionary:
	var sk := {}
	for id in skills.owned:
		sk[id] = skills.level(id)
	var st := Stats.all(stat_table, progression.level)
	st["tier"] = float(forms[form_id]["tier"]) if forms.has(form_id) else 0.0
	return {"counters": counters, "skills": sk, "stats": st, "form": form_id, "flags": flags}


func stat(name: String) -> float:
	return Stats.value(stat_table, name, progression.level)


func mod(key: String) -> float:
	return skills.modifier(key) + equipment.modifier(key)


func defense_value() -> float:
	return CombatMath.defense(stat("defense"), mod("defense_add"), mod("defense_mult"))


func form_name() -> String:
	return str(forms[form_id]["name"]) if forms.has(form_id) else form_id


func add_counter(counter: String, delta: float = 1.0) -> void:
	counters[counter] = float(counters.get(counter, 0.0)) + delta
	skills.on_counter(counter, delta, ctx())
	_check_evolution_ready()


## Saman lajin toistuva kaataminen opettaa yhä vähemmän (`progression.repeat_kill_decay`, alaraja `repeat_kill_floor`).
func kill_xp(species: String, base: float) -> float:
	var key := "killed_species_" + species
	var before := float(counters.get(key, 0.0))
	counters[key] = before + 1.0
	var cfg: Dictionary = balance["progression"]
	return base * maxf(float(cfg["repeat_kill_floor"]), 1.0 / (1.0 + float(cfg["repeat_kill_decay"]) * before))


func add_xp(amount: float) -> void:
	progression.add_xp(amount)
	_check_evolution_ready()


func name_of(id: String) -> String:
	return str(defs[id]["name"])


func try_buy(id: String) -> bool:
	if not defs.has(id) or skills.owns(id) or not defs[id].has("buy"):
		return false
	if not id in skills.buyable(ctx()):
		return false
	var cost := int(defs[id]["buy"]["cost"])
	if progression.skill_points < cost:
		return false
	progression.skill_points -= cost
	skills.grant(id)
	changed.emit()
	return true


## Ensimmäinen kerta kun jotain tutkitaan: bonuskokemus kolmessa tasossa (balance.json progression): uusi laji eniten, merkittävä havainto
## (jäljet, merkit, pesät, maamerkit; `observation_kinds`) keskitaso, tavarat (kivet, sienet, kolikot) vähiten.
func discover(type_id: String) -> bool:
	if discovered.has(type_id):
		return false
	discovered[type_id] = true
	var tier := discovery_tier(type_id)
	var xp := float(balance["progression"][{"creature": "discovery_xp", "observation": "discovery_xp_observation", "object": "discovery_xp_object"}[tier]])
	add_xp(xp)
	message.emit("[New discovery: %s inspected. +%d XP]" % [tier, int(xp)], "info")
	return true


func discovery_tier(type_id: String) -> String:
	if not type_id.begins_with("obj_"):
		return "creature"
	return "observation" if type_id.substr(4) in balance["progression"].get("observation_kinds", []) else "object"


# --- Evoluutio --------------------------------------------------------------

## Muodot, joihin voi kehittyä nyt: lähtömuoto täsmää ja ehdot täyttyvät.
func available_forms() -> Array[String]:
	var out: Array[String] = []
	var c := ctx()
	for id in forms:
		var f: Dictionary = forms[id]
		if form_id in f.get("from", []) and Conditions.evaluate(f.get("conditions", {}), c):
			out.append(id)
	return out


func can_evolve() -> bool:
	return progression.at_cap() and not available_forms().is_empty()


## Statit heti evoluution jälkeen (sama laskenta kuin `evolve`): nykyinen arvo + muodon bonus.
func preview_evolution(id: String) -> Dictionary:
	var table := stat_table
	if forms.has(form_id) and (forms[form_id].get("stat_mult", {}) as Dictionary).size() > 0:
		table = balance["stats"]
	var bonus: Dictionary = forms.get(id, {}).get("bonus", {})
	var out := {}
	for k in table:
		out[k] = Stats.value(table, k, progression.level) + float(bonus.get(k, 0.0))
	return out


func evolve(id: String) -> bool:
	if not can_evolve() or not id in available_forms():
		return false
	var f: Dictionary = forms[id]
	if forms.has(form_id) and (forms[form_id].get("stat_mult", {}) as Dictionary).size() > 0:
		stat_table = (balance["stats"] as Dictionary).duplicate(true)   # vauva kasvaa: heikennys poistuu
	# Statit säilyvät: uusi perusarvo = nykyinen arvo + muodon bonus; kasvu vaihtuu muodon mukaan.
	var old := {}
	for k in stat_table:
		old[k] = Stats.value(stat_table, k, progression.level)
	var bonus: Dictionary = f.get("bonus", {})
	var growth: Dictionary = f.get("growth", {})
	for k in stat_table:
		stat_table[k]["base"] = float(old[k]) + float(bonus.get(k, 0.0))
		if growth.has(k):
			stat_table[k]["growth"] = float(growth[k])
	form_id = id
	form_history.append(id)
	progression.level = 1
	progression.cap_override = int(f["level_cap"])
	progression.tier = int(f["tier"])   # XP-käyrä vaikeutuu joka evoluutiolla (taso 1 -> 2 maksaa xp_tier_mult-kertaisesti)
	for sid in f.get("skills", []):
		skills.grant(sid, true)
	_hunger_warned = 0
	message.emit("[Evolution: %s.]" % str(f["name"]), "milestone")
	evolved.emit(id)
	changed.emit()
	progression.add_xp(0.0)  # lykätty kokemus voi nostaa tasoa heti
	return true


func _check_evolution_ready() -> void:
	for id in available_forms():
		seen_forms[id] = true
	if can_evolve() and not counters.get("_evo_notified_" + form_id, false):
		counters["_evo_notified_" + form_id] = true
		message.emit("[Evolution is possible. Press V.]", "evolve_ready")


# --- Nälkä ja syöminen -------------------------------------------------------

func hunger_max() -> float:
	return float(balance["hunger"]["max"])


func hunger_fraction() -> float:
	return clampf(hunger / hunger_max(), 0.0, 1.0)


func is_hungry() -> bool:
	return hunger <= float(balance["hunger"]["low"])


func is_starving() -> bool:
	return hunger <= 0.0


## Päivittää nälän. Palauttaa nälkiintymisen vahingon per sekunti (0 jos ei nälkiinny).
func tick_hunger(delta: float) -> float:
	var h: Dictionary = balance["hunger"]
	hunger = maxf(0.0, hunger - float(h["rate"]) * maxf(0.2, 1.0 + mod("hunger_rate_mult")) * delta)
	var level := 0
	if hunger <= 0.0:
		level = 2
	elif hunger <= float(h["low"]):
		level = 1
	if level > _hunger_warned:
		_hunger_warned = level
		message.emit("[Hunger gnaws at you. Find something to eat.]" if level == 1 else "[You are starving. You take damage over time.]", "warn")
	elif level < _hunger_warned:
		_hunger_warned = level
	return float(h["starve_dps"]) if hunger <= 0.0 else 0.0


## Syö esineen. Palauttaa {hunger, heal} tai tyhjän, jos esinettä ei ole.
func eat(item_id: String, family: String = "", hunger_mult: float = 1.0) -> Dictionary:
	if not items.has(item_id):
		return {}
	var it: Dictionary = items[item_id]
	hunger = minf(hunger_max(), hunger + float(it["hunger"]) * hunger_mult)
	add_counter("ate", 1.0)
	add_counter("ate_" + item_id, 1.0)
	discovered["baby_ate"] = true
	grow_baby()
	if family != "":
		add_counter("ate_from_" + family, 1.0)   # syöty tietyn lajiryhmän ruumista (taitojen avautuminen)
	message.emit("[You ate: %s.]" % str(it["name"]), "quiet")
	return {"hunger": float(it["hunger"]), "heal": float(it.get("heal", 0.0))}


## Vauvan ensimmäinen taso: ensimmäinen tutkiminen antaa puolet ja ensimmäinen syöminen toisen puolen. Hahmon oma sääntö (ei alkuohjauksen),
## joten se toimii myös kuoleman jälkeen, kun ohjausta ei näytetä.
func grow_baby() -> void:
	if form_id != "goblin_baby" or progression.at_cap():
		return
	var steps := int(discovered.has("first_inspect")) + int(discovered.has("baby_ate"))
	var frac := 0.5 * float(steps)
	var missing := progression.xp_needed() * frac - progression.xp
	if steps > 0 and missing > 0.0:
		add_xp(missing + (0.001 if steps >= 2 else 0.0))


func _on_unlocked(id: String) -> void:
	message.emit("[New skill gained: %s.]" % name_of(id), "milestone")
	changed.emit()


func _on_skill_leveled(id: String, lvl: int) -> void:
	message.emit("[%s rose to level %d]" % [name_of(id), lvl], "skill")
	add_xp(float(balance["progression"].get("skill_level_xp", 0.0)) * float(lvl))   # taidon paraneminen antaa pelaajalle kokemusta (taso x vakio)
	changed.emit()


func _on_leveled(lvl: int) -> void:
	message.emit("[Level up: %d. Skill points available: %d.]" % [lvl, progression.skill_points], "levelup")
	changed.emit()
	_check_evolution_ready()


func _on_merge_ready(id: String) -> void:
	message.emit("[Skills can be merged: %s. Open the Skills tab.]" % name_of(id), "milestone")
	changed.emit()


func _on_merged(id: String, sources: Array) -> void:
	var names := []
	for s in sources:
		names.append(name_of(s))
	message.emit("[Skills merged: %s → %s.]" % [" + ".join(names), name_of(id)], "milestone")


# --- Löydöt (pesistä ja arkuista): pysyviä passiivisia vahvistuksia -------------------------------

func boon_ids() -> Array:
	var out := []
	for id in defs:
		if defs[id].get("boon", false):
			out.append(id)
	return out


## Antaa löydön: uusi taito tai, jos se on jo, sen taso nousee. Palauttaa viestin.
func grant_boon(rng: RandomNumberGenerator) -> String:
	var ids := boon_ids()
	var open := []
	for id in ids:
		if skills.level(id) < skills.max_level(id):
			open.append(id)
	if open.is_empty():
		progression.skill_points += 2
		return "Discovery: no new power, but you gain 2 skill points."
	# ensisijaisesti uusi löytö, muuten jo omistetun vahvistus
	var fresh := []
	for id in open:
		if not skills.owns(id):
			fresh.append(id)
	var pool: Array = fresh if not fresh.is_empty() else open
	var pick: String = pool[rng.randi() % pool.size()]
	if skills.owns(pick):
		skills.owned[pick]["level"] = skills.level(pick) + 1
		changed.emit()
	else:
		skills.grant(pick, true)
		changed.emit()
	message.emit("[Discovery: %s, level %d.]" % [name_of(pick), skills.level(pick)], "highlight")
	return "%s (level %d)" % [name_of(pick), skills.level(pick)]


func add_skill_points(n: int) -> void:
	progression.skill_points += n
	changed.emit()


# --- Taitojen kehittäminen taitopisteillä -----------------------------------------------------

## Hinta: nykyinen taso (1 → 2 maksaa 1 p, 2 → 3 maksaa 2 p, ...).
func upgrade_cost(id: String) -> int:
	return maxi(skills.level(id), 1)


func can_upgrade(id: String) -> bool:
	if not skills.owns(id) or defs[id].get("boon", false):
		return false
	return skills.level(id) < skills.max_level(id) and progression.skill_points >= upgrade_cost(id)


func try_upgrade(id: String) -> bool:
	if not can_upgrade(id):
		return false
	progression.skill_points -= upgrade_cost(id)
	skills.owned[id]["level"] = skills.level(id) + 1
	skills.owned[id]["mastery"] = 0.0
	message.emit("[You improved skill %s: level %d.]" % [name_of(id), skills.level(id)], "quiet")
	changed.emit()
	return true
