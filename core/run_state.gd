class_name RunState
extends RefCounted
## Yhden kierroksen eteneminen: taso, taidot, laskurit. Ei solmuja, joten testattavissa.

signal message(text: String, kind: String)
signal changed  # taso tai taidot muuttuivat -> johdetut arvot pitää päivittää

var balance: Dictionary
var defs: Dictionary
var counters: Dictionary = {}
var progression: Progression
var skills: SkillSet
var discovered: Dictionary = {}


func _init(p_balance: Dictionary, p_skill_defs: Dictionary) -> void:
	balance = p_balance
	defs = p_skill_defs
	progression = Progression.new(balance["progression"])
	skills = SkillSet.new(defs, balance["mastery"])
	for id in defs:
		if defs[id].get("start", false):
			skills.grant(id, true)
	skills.unlocked.connect(_on_unlocked)
	skills.leveled.connect(_on_skill_leveled)
	progression.leveled.connect(_on_leveled)


func ctx() -> Dictionary:
	var sk := {}
	for id in skills.owned:
		sk[id] = skills.level(id)
	return {"counters": counters, "skills": sk, "stats": Stats.all(balance["stats"], progression.level)}


func stat(name: String) -> float:
	return Stats.value(balance["stats"], name, progression.level)


func mod(key: String) -> float:
	return skills.modifier(key)


func add_counter(counter: String, delta: float = 1.0) -> void:
	counters[counter] = float(counters.get(counter, 0.0)) + delta
	skills.on_counter(counter, delta, ctx())


func add_xp(amount: float) -> void:
	progression.add_xp(amount)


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


## Ensimmäinen kerta kun vihollistyyppi arvioidaan: bonuskokemus.
func discover(type_id: String) -> bool:
	if discovered.has(type_id):
		return false
	discovered[type_id] = true
	var xp := float(balance["progression"]["discovery_xp"])
	add_xp(xp)
	message.emit("[Uusi löytö: vihollistyyppi arvioitu. +%d XP]" % int(xp), "info")
	return true


func _on_unlocked(id: String) -> void:
	message.emit("[Uusi taito saavutettu: %s.]" % name_of(id), "highlight")
	changed.emit()


func _on_skill_leveled(id: String, lvl: int) -> void:
	message.emit("[Osaaminen saavutti rajan. Taito %s nousi tasolle %d.]" % [name_of(id), lvl], "skill")
	changed.emit()


func _on_leveled(lvl: int) -> void:
	message.emit("[Taso nousi: %d. Taitopisteitä käytettävissä: %d.]" % [lvl, progression.skill_points], "levelup")
	changed.emit()
