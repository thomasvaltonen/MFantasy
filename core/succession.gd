class_name Succession
extends RefCounted
## Who moves into a destroyed den (data/ecology.json -> succession). Ruin, then scouts of a claimant, then a small new den.
## Killing the scouts sends the claim to the next candidate; with nobody left the place stays empty. A body left in the ruin
## calls its own kind. Pure state on the nest dictionary (WorldState), timed by game hours, so a long absence catches up.


static func cfg() -> Dictionary:
	return DataDB.ecology["succession"]


static func candidates(region_id: String, nest_id: String) -> Array:
	return (cfg()["sites"] as Dictionary).get(region_id, {}).get(nest_id, [])


static func start(n: Dictionary, hour: float, queue: Array) -> void:
	n["succ"] = {"phase": "ruin", "since": hour, "queue": queue.duplicate(), "claim": "", "scouts": 0, "lure": "", "wait": float(cfg()["ruin_h"])}


static func phase(n: Dictionary) -> String:
	return str((n.get("succ", {}) as Dictionary).get("phase", ""))


## One step if its time has come. Returns "", "claim", "settle" or "empty".
static func advance(n: Dictionary, hour: float) -> String:
	var s: Dictionary = n.get("succ", {})
	match str(s.get("phase", "")):
		"ruin":
			if hour < float(s["since"]) + float(s["wait"]):
				return ""
			var pick := str(s["lure"])
			if pick == "" and not (s["queue"] as Array).is_empty():
				pick = str(s["queue"][0])
			s["since"] = float(s["since"]) + float(s["wait"])
			if pick == "":
				s["phase"] = "empty"
				return "empty"
			s["phase"] = "claim"
			s["claim"] = pick
			s["scouts"] = int(cfg()["scouts"])
			return "claim"
		"claim":
			if hour < float(s["since"]) + float(cfg()["claim_h"]):
				return ""
			_settle(n, s)
			return "settle"
	return ""


static func _settle(n: Dictionary, s: Dictionary) -> void:
	var species := str(s["claim"])
	n["species"] = species
	n["destroyed"] = false
	n["cleared"] = false
	n["status"] = "occupied"
	n["pop"] = float(cfg()["settle_pop"])
	n["cap"] = float(cfg()["settle_cap"])
	n["guards"] = 1
	n["leader"] = ""
	n["leader_alive"] = false
	n["hp"] = float(DataDB.ecology["nest"]["hp"])
	n["rewarded"] = false
	n["resettled"] = true
	n["birth_rate"] = float(cfg()["birth_per_hour"])
	n["birth_accum"] = 0.0
	n["age_h"] = 0.0
	n["empty_h"] = 0.0
	n["destroyed_h"] = 0.0
	s["phase"] = "settled"
	(s["queue"] as Array).erase(species)
	s["lure"] = ""
	s["scouts"] = 0


## A body of `species` was left in the ruin. Returns true if its kind will come for it.
static func lure(n: Dictionary, species: String, hour: float) -> bool:
	var s: Dictionary = n.get("succ", {})
	if not (phase(n) in ["ruin", "claim", "empty"]) or not (species in (cfg()["lure_species"] as Array)):
		return false
	if str(s["claim"]) == species or str(s["lure"]) == species:
		return false
	s["lure"] = species
	s["phase"] = "ruin"
	s["claim"] = ""
	s["scouts"] = 0
	s["since"] = hour
	s["wait"] = float(cfg()["lure_h"])
	return true


## A scout of the claimant died. Returns true when that was the last one and the claim is off.
static func scout_died(n: Dictionary, hour: float) -> bool:
	var s: Dictionary = n.get("succ", {})
	if phase(n) != "claim":
		return false
	s["scouts"] = int(s["scouts"]) - 1
	if int(s["scouts"]) > 0:
		return false
	(s["queue"] as Array).erase(str(s["claim"]))
	if str(s["lure"]) == str(s["claim"]):
		s["lure"] = ""
	s["claim"] = ""
	s["phase"] = "ruin"
	s["since"] = hour
	s["wait"] = float(cfg()["retry_h"])
	return true
