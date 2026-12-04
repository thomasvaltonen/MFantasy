class_name Quests
extends RefCounted
## Tasks that grow out of the world (data/quests.json). State lives in WorldState.flags (saved with the world): accepted and claimed tasks,
## species the player has killed and places visited. Deeds count whether or not the task was accepted first.
## State codes (condition source "quest"): 0 not offered, 1 offered, 2 under way, 3 done and waiting to be claimed, 4 claimed.

const NONE := 0
const OFFERED := 1
const ACTIVE := 2
const READY := 3
const CLAIMED := 4


static func defs() -> Dictionary:
	return DataDB.quests.get("quests", {})


static func _store(world: WorldState, key: String) -> Dictionary:
	if not world.flags.has(key):
		world.flags[key] = {}
	return world.flags[key]


static func claimed(world: WorldState, id: String) -> bool:
	return world != null and str((world.flags.get("quests", {}) as Dictionary).get(id, "")) == "done"


static func accepted(world: WorldState, id: String) -> bool:
	return world != null and str((world.flags.get("quests", {}) as Dictionary).get(id, "")) == "active"


static func standing(world: WorldState) -> int:
	var sum := 0
	for id in defs():
		if claimed(world, id):
			sum += int((defs()[id]["reward"] as Dictionary).get("standing", 0))
	return sum


static func rank(world: WorldState) -> int:
	var s := standing(world)
	var out := 0
	var ranks: Array = DataDB.quests.get("ranks", [])
	for i in ranks.size():
		if s >= int(ranks[i]["at"]):
			out = i
	return out


static func rank_name(world: WorldState) -> String:
	var ranks: Array = DataDB.quests.get("ranks", [])
	return str(ranks[rank(world)]["name"]) if not ranks.is_empty() else ""


static func available(world: WorldState, id: String) -> bool:
	var q: Dictionary = defs().get(id, {})
	if q.is_empty() or world == null:
		return false
	if q.has("after") and not claimed(world, str(q["after"])):
		return false
	if q.has("requires"):   # story marks and the run's counters only (the full context would ask the tasks again)
		var ctx := {"story": world.flags.get("story", {}), "counters": GameState.run.counters if GameState.run != null else {},
			"community": Community.ctx(world), "rank": rank(world)}   # ei run.ctx(): se kysyy tehtävien tilat (kehä)
		if not Conditions.evaluate(q["requires"], ctx):
			return false
	return rank(world) >= int(q.get("rank", 0))


## [have, need] for the task's goal.
static func progress(world: WorldState, run: RunState, id: String) -> Array:
	var g: Dictionary = defs()[id]["goal"]
	var need := int(g.get("count", 1))
	var have := 0
	match str(g["type"]):
		"kill":
			have = int((world.flags.get("kills", {}) as Dictionary).get(str(g["species"]), 0))
		"deliver":
			have = int(run.pouch.get(str(g["item"]), 0)) if run != null else 0
		"visit":
			if bool(g.get("fresh", false)):   # vain hyväksymisen jälkeen tehty käynti (etsintä: ei löydy etukäteen)
				have = 1 if (world.flags.get("fresh_visits", {}) as Dictionary).has(id) else 0
			else:
				have = 1 if (world.flags.get("visited_places", {}) as Dictionary).has(str(g["place"])) else 0
		"counter":
			have = int(float(run.counters.get(str(g["counter"]), 0.0))) if run != null else 0
		"story":
			have = 1 if float((world.flags.get("story", {}) as Dictionary).get(str(g["story"]), 0.0)) >= float(g.get("value", 1.0)) else 0
		"giants":
			for rid in world.regions:
				have += (world.regions[rid].get("giants_dead", []) as Array).size()
	return [mini(have, need), need]


static func state(world: WorldState, run: RunState, id: String) -> int:
	if world == null or not defs().has(id):
		return NONE
	if claimed(world, id):
		return CLAIMED
	if not accepted(world, id) and not available(world, id):
		return NONE
	var p := progress(world, run, id)
	if int(p[0]) >= int(p[1]):
		return READY
	return ACTIVE if accepted(world, id) else OFFERED


static func states(world: WorldState, run: RunState) -> Dictionary:
	var out := {}
	if world != null:
		for id in defs():
			out[id] = state(world, run, id)
	return out


static func accept(world: WorldState, id: String) -> void:
	if world == null or claimed(world, id) or not available(world, id):
		return
	_store(world, "quests")[id] = "active"
	Events.message.emit("[New task: %s]" % str(defs()[id]["title"]), "milestone")


## Hands in a finished task and gives its reward. Returns false if it is not finished.
static func claim(world: WorldState, run: RunState, id: String) -> bool:
	if state(world, run, id) != READY:
		return false
	var q: Dictionary = defs()[id]
	var before := rank(world)
	var before_c := Community.rank(world)
	var g: Dictionary = q["goal"]
	if str(g["type"]) == "deliver" and run != null:
		run.pouch[str(g["item"])] = int(run.pouch.get(str(g["item"]), 0)) - int(g["count"])
	_store(world, "quests")[id] = "done"
	Events.message.emit("[Task done: %s]" % str(q["title"]), "milestone")
	var r: Dictionary = q["reward"]
	for fid in r.get("rep", {}):
		Factions.change(world, str(fid), float(r["rep"][fid]))
	if run != null:
		for item in r.get("give", {}):
			run.pouch[str(item)] = int(run.pouch.get(str(item), 0)) + int(r["give"][item])
		if r.has("gear"):
			var piece := RegionGen.pick_equipment(GameState.rng, int(r["gear"]))
			run.equipment.add_item(piece)
			Events.message.emit("[You received: %s]" % str(DataDB.equipment["items"][piece]["name"]), "info")
		if r.has("skill_points"):
			run.add_skill_points(int(r["skill_points"]))
	if r.has("message"):
		Events.message.emit(str(r["message"]), "highlight")
	Community._announce_rank(world, before_c)
	if rank(world) > before:
		Events.message.emit("[The village now sees you as: %s]" % rank_name(world), "milestone")
	return true


static func record_kill(world: WorldState, species: String) -> void:
	if world != null:
		var k := _store(world, "kills")
		k[species] = int(k.get(species, 0)) + 1


static func record_visit(world: WorldState, place: String) -> void:
	if world == null:
		return
	for id in defs():   # etsintätehtävä (goal.fresh): käynti lasketaan vain hyväksytylle tehtävälle; löytöviesti kerran
		var g: Dictionary = defs()[id]["goal"]
		if str(g.get("type", "")) == "visit" and str(g.get("place", "")) == place and bool(g.get("fresh", false)) and accepted(world, id) 				and not (world.flags.get("fresh_visits", {}) as Dictionary).has(id):
			_store(world, "fresh_visits")[id] = true
			if defs()[id].has("found_message"):
				Events.message.emit(str(defs()[id]["found_message"]), "highlight")
	if (world.flags.get("visited_places", {}) as Dictionary).has(place):
		return
	_store(world, "visited_places")[place] = true
	for id in defs():   # tasks that start from what the player finds, not from a giver
		var q: Dictionary = defs()[id]
		if str(q.get("starts_on", "")) == place and not accepted(world, id) and available(world, id):
			if q.has("start_message"):
				Events.message.emit(str(q["start_message"]), "highlight")
			accept(world, id)


## Saved story marks (dialogue effect "story", condition source "story", goal type "story").
static func set_story(world: WorldState, key: String, value: float) -> void:
	if world != null:
		_store(world, "story")[key] = value


## Daily supplies from an ally: true once per game day per source.
static func supplies_ready(world: WorldState, id: String) -> bool:
	return world != null and int((world.flags.get("supplies", {}) as Dictionary).get(id, -1)) < int(world.game_hours / 24.0)


static func take_supplies(world: WorldState, id: String) -> void:
	if world != null:
		_store(world, "supplies")[id] = int(world.game_hours / 24.0)


static func validate() -> Array[String]:
	var errs: Array[String] = []
	var places: Dictionary = DataDB.quests.get("places", {})
	for id in defs():
		var q: Dictionary = defs()[id]
		for key in ["title", "giver", "goal", "reward"]:
			if not q.has(key):
				errs.append("quests.%s: '%s' missing" % [id, key])
		if q.has("starts_on") and not places.has(str(q["starts_on"])):
			errs.append("quests.%s: unknown place in 'starts_on'" % id)
		if q.has("after") and not defs().has(str(q["after"])):
			errs.append("quests.%s: unknown task in 'after'" % id)
		var g: Dictionary = q.get("goal", {})
		match str(g.get("type", "")):
			"kill":
				if not DataDB.monsters.has(str(g.get("species", ""))):
					errs.append("quests.%s: unknown species" % id)
			"deliver":
				if not DataDB.items.has(str(g.get("item", ""))) and not (DataDB.items.get("items", {}) as Dictionary).has(str(g.get("item", ""))):
					errs.append("quests.%s: unknown item" % id)
			"visit":
				if not places.has(str(g.get("place", ""))):
					errs.append("quests.%s: unknown place" % id)
			"giants", "story", "counter":
				pass
			_:
				errs.append("quests.%s: unknown goal type" % id)
	return errs
