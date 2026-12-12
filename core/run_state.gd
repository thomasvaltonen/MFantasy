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
var learning: Dictionary = {}   ## skill id -> share learned by doing (0..1)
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
	equipment.changed.connect(_on_equipment_changed)
	for id in defs:
		if defs[id].get("start", false):
			skills.grant(id, true)
	skills.unlocked.connect(_on_unlocked)
	skills.leveled.connect(_on_skill_leveled)
	skills.merged.connect(_on_merged)
	skills.merge_ready.connect(_on_merge_ready)
	progression.leveled.connect(_on_leveled)
	hunger = float(balance.get("hunger", {}).get("start", 80.0))


## cached = true: maailman osa (tehtävät, yhteisö, tarina, aika) lasketaan enintään kerran ruudussa. Laskurit kasvavat monta kertaa
## ruudussa (add_counter), ja jokainen kysyi ennen tehtävien tilat alusta (noin 0,7 ms kerta; bottiajo 44 s -> 20 min, 6.12.2026).
## Tarkat kyselyt (dialogi, osto, evoluution valinta) käyttävät tuoretta kontekstia.
var _wctx: Dictionary = {}
var _wctx_frame := -1
var _wctx_world: WorldState = null


func ctx(cached := false) -> Dictionary:
	var sk := {}
	for id in skills.owned:
		sk[id] = skills.level(id)
	var st := Stats.all(stat_table, progression.level)
	st["tier"] = float(forms[form_id]["tier"]) if forms.has(form_id) else 0.0
	st["size"] = form_size()   # dialogi ja ehdot: muodon koko (huppu kätkee vain pienet, ks. world.village.hood_max_size)
	var out := {"counters": counters, "skills": sk, "stats": st, "form": form_id, "flags": flags, "pouch": pouch}
	var world: WorldState = GameState.world
	if world != null and cached and world == _wctx_world and Engine.get_process_frames() == _wctx_frame:
		out.merge(_wctx)
		return out
	if world != null:
		out["quests"] = Quests.states(world, self)
		out["rank"] = Quests.rank(world)
		out["community"] = Community.ctx(world)
		out["story"] = world.flags.get("story", {})
		var hr := Ecology.hour_of(world.play_seconds)
		out["time"] = {"hour": hr, "night": 1.0 if Ecology.is_night(hr) else 0.0}
		out["supplies"] = {"ember": Quests.supplies_ready(world, "ember"), "rite": Quests.supplies_ready(world, "rite")}
		_wctx = {}
		for k in ["quests", "rank", "community", "story", "time", "supplies"]:
			_wctx[k] = out[k]
		_wctx_world = world
		_wctx_frame = Engine.get_process_frames()
	return out


func stat(name: String) -> float:
	return Stats.value(stat_table, name, progression.level)


func mod(key: String) -> float:
	return skills.modifier(key) + equipment.modifier(key)


func defense_value() -> float:
	return CombatMath.defense(stat("defense"), mod("defense_add"))


## Muodon pelikoko (sama kuin Player._form_scale): `size`, muuten ulkoasun skaala, muuten 1.
func form_size() -> float:
	if not forms.has(form_id):
		return 1.0
	var f: Dictionary = forms[form_id]
	if f.has("size"):
		return float(f["size"])
	return float(f.get("appearance", {}).get("scale", 1.0))


func form_name() -> String:
	return str(forms[form_id]["name"]) if forms.has(form_id) else form_id


func add_counter(counter: String, delta: float = 1.0) -> void:
	counters[counter] = float(counters.get(counter, 0.0)) + delta
	var c := ctx(true)
	skills.on_counter(counter, delta, c)
	_learn(counter, delta)
	_check_evolution_ready(c)


## How fast the player picks up a skill with a `learn` block: full speed on a route it belongs to (or if it belongs to everyone),
## half before the first evolution, a quarter on another route.
func learn_speed(id: String) -> float:
	var routes: Array = defs[id]["learn"].get("routes", [])
	var mine := route()
	if routes.is_empty() or mine in routes:
		return 1.0
	if bool(defs[id]["learn"].get("exclusive", false)):
		return 0.0   # only its own route can learn it
	return 0.5 if mine == "" else 0.25


## Progress is kept as a share of the whole, so it carries over an evolution that changes the speed.
func _learn(counter: String, delta: float) -> void:
	for id in defs:
		var l: Variant = defs[id].get("learn")
		if not (l is Dictionary) or str(l["counter"]) != counter or skills.owns(id) or skills.consumed(id):
			continue
		var speed := learn_speed(id)
		if speed <= 0.0:
			continue
		var share := float(learning.get(id, 0.0)) + delta * speed / float(l["need"])
		if share >= 0.999:
			learning.erase(id)
			skills.grant(id)
		else:
			learning[id] = share   # no notice: the player finds out when the skill arrives


## Lajin kaadoilla ei ole XP-alennusta. Jokainen tappo käyttää täyden palkinnon.
func kill_xp(species: String, base: float) -> float:
	return base


## XP is shown in whole numbers only: the fraction of a reward is held back and added to the next one, so the numbers shown still sum to what was gained.
var _xp_unshown := 0.0


## `reason` is one or two words shown with the gain ("Kill +4 XP"): every XP line says why it came.
func add_xp(amount: float, reason := "Experience") -> void:
	progression.add_xp(amount)
	if amount > 0.0:
		_xp_unshown += amount
		var whole := floorf(_xp_unshown + 0.001)
		_xp_unshown = maxf(0.0, _xp_unshown - whole)
		if whole >= 1.0:
			message.emit("%s +%d XP" % [reason, int(whole)], "xp")
	_check_evolution_ready()


func name_of(id: String) -> String:
	return str(defs[id]["name"])


## Ensimmäinen kerta kun jotain tutkitaan: bonuskokemus kolmessa tasossa (balance.json progression): uusi laji eniten, merkittävä havainto
## (jäljet, merkit, pesät, maamerkit; `observation_kinds`) keskitaso, tavarat (kivet, sienet, kolikot) vähiten.
func discover(type_id: String, entry_id := "") -> bool:
	var key := type_id if entry_id == "" else "%s:%s" % [type_id, entry_id]
	if discovered.has(key):
		return false
	discovered[key] = true
	var tier := discovery_tier(type_id)
	var xp := float(balance["progression"][{"creature": "discovery_xp", "observation": "discovery_xp_observation", "object": "discovery_xp_object"}[tier]])
	if form_id == "goblin_baby" and not discovered.has("baby_first_discovery"):
		discovered["baby_first_discovery"] = true
		xp = maxf(xp, float(balance["progression"]["baby_first_discovery_xp"]))   # vauvan ensimmäinen tutkiminen opettaa eniten (käyttäjän linja 3.12.)
	add_xp(xp, {"creature": "New creature", "observation": "Observation", "object": "New item"}[tier])
	return true


func discovery_tier(type_id: String) -> String:
	if not type_id.begins_with("obj_"):
		return "creature"
	return "observation" if type_id.substr(4) in balance["progression"].get("observation_kinds", []) else "object"


# --- Evoluutio --------------------------------------------------------------

## The player's route (strength / shadow / magic), "" before the first evolution. Forms shared by two routes keep the route
## the player came by, so the newest form with exactly one route decides.
func route() -> String:
	var chain: Array = form_history + [form_id]
	for i in range(chain.size() - 1, -1, -1):
		var routes: Array = forms.get(chain[i], {}).get("routes", [])
		if routes.size() == 1:
			return str(routes[0])
	return ""


## Lines do not cross: a form with routes is only open to a player on one of them.
func route_allows(id: String) -> bool:
	var routes: Array = forms.get(id, {}).get("routes", [])
	var mine := route()
	return routes.is_empty() or mine == "" or mine in routes


## Muodot, joihin voi kehittyä nyt: lähtömuoto täsmää ja ehdot täyttyvät.
func available_forms(c: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	if c.is_empty():
		c = ctx()
	for id in forms:
		var f: Dictionary = forms[id]
		if form_id in f.get("from", []) and route_allows(id) and Conditions.evaluate(f.get("conditions", {}), c):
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
	return _apply_evolution(id)


## Evoluutio ilman ehtotarkistusta (kehittäjäkäynnistin `debug/play/play_form.gd`: sama statien laskenta kuin pelissä).
func force_evolve(id: String) -> bool:
	return forms.has(id) and _apply_evolution(id)


func _apply_evolution(id: String) -> bool:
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
	var learned := 0
	for sid in f.get("skills", []):
		if skills.grant(sid, true):
			learned += 1
	_hunger_warned = 0
	message.emit("[Evolution: %s.]" % str(f["name"]), "milestone")
	evolved.emit(id)
	changed.emit()
	progression.add_xp(0.0)  # lykätty kokemus voi nostaa tasoa heti
	for _i in learned:
		_award_skill_learning_xp()
	return true


func _check_evolution_ready(c: Dictionary = {}) -> void:
	var avail := available_forms(c)
	for id in avail:
		seen_forms[id] = true
	if progression.at_cap() and not avail.is_empty() and not counters.get("_evo_notified_" + form_id, false):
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
	if family != "":
		add_counter("ate_from_" + family, 1.0)   # syöty tietyn lajiryhmän ruumista (taitojen avautuminen)
	message.emit("[You ate: %s.]" % str(it["name"]), "quiet")
	return {"hunger": float(it["hunger"]), "heal": float(it.get("heal", 0.0))}


func _on_equipment_changed() -> void:
	changed.emit()


func _on_unlocked(id: String) -> void:
	message.emit("[New skill gained: %s.]" % name_of(id), "milestone")
	_award_skill_learning_xp()
	changed.emit()


func _award_skill_learning_xp() -> void:
	add_xp(float(balance["progression"].get("skill_learn_xp", 0.0)), "New skill")


func _on_skill_leveled(id: String, lvl: int) -> void:
	message.emit("[%s rose to level %d]" % [name_of(id), lvl], "skill")
	add_xp(float(balance["progression"].get("skill_level_xp", 0.0)) * float(lvl), "Skill up")   # taidon paraneminen antaa pelaajalle kokemusta (taso x vakio)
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
