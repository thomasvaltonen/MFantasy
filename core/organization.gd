class_name Organization
extends RefCounted
## How creatures are organized for encounters (data/organization.json, docs/plans/ecology/suunnitelma_ekosysteemi.md): the population of a place is not the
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


## The region's encounter groups (data/organization.json regions.<id>.groups): [{id, behavior, leader, members}].
static func groups_of(region_id: String) -> Array:
	return DataDB.organization.get("regions", {}).get(region_id, {}).get("groups", [])


static func behavior(kind: String) -> Dictionary:
	return DataDB.organization.get("behaviors", {}).get(kind, {})


## A follower's place by its leader, in the leader's frame (x to the right, z behind): file = one behind another, loose = staggered sides.
static func slot(kind: String, index: int) -> Vector3:
	var b := behavior(kind)
	var sp := float(b.get("spacing", 2.0))
	if str(b.get("formation", "loose")) == "file":
		return Vector3(0.0, 0.0, sp * float(index + 1))
	var side := -1.0 if index % 2 == 0 else 1.0
	return Vector3(side * sp * 0.8, 0.0, sp * (0.4 + 0.5 * floorf(float(index) / 2.0)))

