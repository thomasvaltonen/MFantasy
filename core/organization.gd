class_name Organization
extends RefCounted
## How creatures are organized for encounters (data/organization.json, docs/suunnitelma_ekosysteemi.md): the population of a place is not the
## encounter. A nest answers in stages (Nest.resident_alert / combat_heard): the one that noticed and a few that come to look, a limited number
## of reinforcements while the fight goes on, and the whole nest only from its core, from a guard or leader of a stronghold, or when it is roused.


## The tier settings of a nest ({id, investigate, reinforce, ...}): the region's own choice, else by capacity.
static func tier_of(region_id: String, nest_id: String, cap: float) -> Dictionary:
	var cfg: Dictionary = DataDB.organization
	var tid := str((cfg.get("regions", {}).get(region_id, {}).get("nests", {}) as Dictionary).get(nest_id, ""))
	if tid == "":
		tid = "established"
		for row in cfg.get("tier_by_cap", []):
			if cap <= float(row[0]):
				tid = str(row[1])
				break
	var out: Dictionary = (cfg["tiers"][tid] as Dictionary).duplicate()
	out["id"] = tid
	return out


static func calm_s() -> float:
	return float(DataDB.organization.get("calm_s", 15.0))
