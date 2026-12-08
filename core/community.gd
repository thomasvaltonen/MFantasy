class_name Community
extends RefCounted
## The player's own community (act II, docs/plans/community/suunnitelma_nayttos2.md, docs/plans/community/sprintti_nayttos2.md). One shared base for every path:
## a place, a camp that grows in stages, residents who come for their own reasons (never followers), services, ecosystem pressure
## and decisions. Influence grows from deeds; open decisions unlock with the influence ranks (no "choose to lead" moment, no counters on screen).
## State: WorldState.flags["community"] = {site, stage, path, influence, residents: {id: true}, decisions: {id: option}, pressure}.
## Condition source "community": "founded" | "stage" | "rank" | "pressure" | "resident:<id>" | "decision:<id>" (option number, 0 = undecided).


static func cfg() -> Dictionary:
	return DataDB.community


static func state(world: WorldState) -> Dictionary:
	if world == null:
		return {}
	if not world.flags.has("community"):
		world.flags["community"] = {"site": "", "stage": 0, "path": "", "influence": 0.0, "residents": {}, "decisions": {}, "pressure": 0.0}
	return world.flags["community"]


static func founded(world: WorldState) -> bool:
	return world != null and str(state(world).get("site", "")) != ""


## Paikan todellinen sijainti, kun se riippuu maailman siemenestä (metsätien huone): OwnCamp asettaa rakentaessaan.
static var live_pos := {}


static func site_pos(sid: String) -> Vector2:
	if live_pos.has(sid):
		return live_pos[sid]
	var sd: Dictionary = (cfg().get("sites", {}) as Dictionary).get(sid, {})
	return Vector2(float(sd["pos"][0]), float(sd["pos"][1])) if sd.has("pos") else Vector2.INF


static func site_def(world: WorldState) -> Dictionary:
	var sid := str(state(world).get("site", ""))
	return (cfg().get("sites", {}) as Dictionary).get(sid, {})


## Influence = deeds recorded directly + the "influence" reward of claimed tasks.
static func influence(world: WorldState) -> float:
	if world == null:
		return 0.0
	var sum := float(state(world).get("influence", 0.0))
	for id in Quests.defs():
		if Quests.claimed(world, id):
			sum += float((Quests.defs()[id]["reward"] as Dictionary).get("influence", 0))
	return sum


static func rank(world: WorldState) -> int:
	var v := influence(world)
	var out := 0
	var ranks: Array = cfg().get("ranks", [])
	for i in ranks.size():
		if v >= float(ranks[i]["at"]):
			out = i
	return out


static func rank_name(world: WorldState) -> String:
	var ranks: Array = cfg().get("ranks", [])
	return str(ranks[rank(world)]["name"]) if not ranks.is_empty() else ""


static func add_influence(world: WorldState, amount: float) -> void:
	if world == null or amount == 0.0:
		return
	var before := rank(world)
	state(world)["influence"] = float(state(world).get("influence", 0.0)) + amount
	_announce_rank(world, before)


static func _announce_rank(world: WorldState, before: int) -> void:
	if rank(world) > before and founded(world):
		Events.message.emit(str(cfg().get("rank_message", "[%s]")) % rank_name(world), "milestone")


static func found(world: WorldState, site_id: String) -> bool:
	if world == null or founded(world) or not (cfg().get("sites", {}) as Dictionary).has(site_id):
		return false
	var st := state(world)
	st["site"] = site_id
	st["stage"] = 0
	Events.message.emit(str(cfg().get("found_message", "")), "milestone")
	Events.community_changed.emit()
	return true


static func set_stage(world: WorldState, stage: int) -> void:
	var st := state(world)
	if stage > int(st.get("stage", 0)):
		st["stage"] = stage
		Events.community_changed.emit()


static func has_resident(world: WorldState, rid: String) -> bool:
	return world != null and (state(world).get("residents", {}) as Dictionary).has(rid)


## A resident joins: they walk to the camp on their own. The first resident fixes the path (one path per community for now).
static func invite(world: WorldState, rid: String) -> void:
	var rdef: Dictionary = (cfg().get("residents", {}) as Dictionary).get(rid, {})
	if world == null or rdef.is_empty() or has_resident(world, rid) or not founded(world):
		return
	var st := state(world)
	(st["residents"] as Dictionary)[rid] = true
	if str(st.get("path", "")) == "":
		st["path"] = str(rdef.get("path", ""))
	set_stage(world, int(rdef.get("stage", 1)))
	add_influence(world, float(rdef.get("influence", 1.0)))
	Events.community_changed.emit()


static func decide(world: WorldState, did: String, option: int, force: bool = false) -> void:
	var st := state(world)
	if (st["decisions"] as Dictionary).has(did) and not force:   # force: tarinan seuraus kumoaa päätöksen (V4: kylän puoli purkaa ansat)
		return
	(st["decisions"] as Dictionary)[did] = option
	Events.community_changed.emit()


static func decision(world: WorldState, did: String) -> int:
	return int((state(world).get("decisions", {}) as Dictionary).get(did, 0)) if world != null else 0


## Values for the condition language (RunState.ctx).
static func ctx(world: WorldState) -> Dictionary:
	var out := {"founded": 1.0 if founded(world) else 0.0, "stage": float(state(world).get("stage", 0)),
		"rank": float(rank(world)), "pressure": float(state(world).get("pressure", 0.0))}
	for rid in state(world).get("residents", {}):
		out["resident:" + str(rid)] = 1.0
	for did in state(world).get("decisions", {}):
		out["decision:" + str(did)] = float(state(world)["decisions"][did])
	return out


## Dialogue effect {"community": action, ...}.
static func apply(world: WorldState, e: Dictionary) -> void:
	match str(e["community"]):
		"found": found(world, str(e.get("site", "")))
		"invite": invite(world, str(e.get("resident", "")))
		"influence": add_influence(world, float(e.get("add", 1.0)))
		"decide": decide(world, str(e.get("decision", "")), int(e.get("option", 1)), bool(e.get("force", false)))
		"stage": set_stage(world, int(e.get("to", 1)))


## Hunting pressure (V6): one game hour. Grows while a hunter lives at the fire, eases without; the "game" decision changes how fast and how far.
static func step_hour(world: WorldState) -> void:
	if not founded(world):
		return
	var pc: Dictionary = cfg().get("pressure", {})
	var st := state(world)
	var hunting := false
	for rid in st.get("residents", {}):
		if str((cfg()["residents"] as Dictionary).get(rid, {}).get("role", "")) == "hunter":
			hunting = true
	var p := float(st.get("pressure", 0.0))
	var dk := str(decision(world, str(pc.get("decision", ""))))
	if hunting:
		var feud := str(int(float((world.flags.get("story", {}) as Dictionary).get("feud_end", 0.0))))   # V4: ristiriidan ratkaisu jakaa metsän
		p += float(pc.get("per_hour", 0.0)) * float((pc.get("decision_rate", {}) as Dictionary).get(dk, 1.0)) * float((pc.get("feud_rate", {}) as Dictionary).get(feud, 1.0))
		p = minf(p, float((pc.get("decision_cap", {}) as Dictionary).get(dk, 1.0)))
	else:
		p -= float(pc.get("decay_per_hour", 0.0))
	st["pressure"] = clampf(p, 0.0, 1.0)


## Prey that would roam near the fire stays away with the probability of the pressure (stable per creature and world).
static func keeps_away(world: WorldState, species: String, wid: String, at: Vector2) -> bool:
	var pc: Dictionary = cfg().get("pressure", {})
	if not founded(world) or not (species in (pc.get("prey", []) as Array)):
		return false
	var site: Dictionary = site_def(world)
	if site.is_empty() or at.distance_to(site_pos(str(state(world).get("site", "")))) > float(pc.get("radius", 30.0)):
		return false
	var roll := float(absi(hash(wid + str(world.world_seed))) % 1000) / 1000.0
	return roll < float(state(world).get("pressure", 0.0))


const ACTIONS := ["found", "invite", "influence", "decide", "stage"]

