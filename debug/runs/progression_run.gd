extends Node
## Can the player keep growing through the whole cave? Plays the census results of every area (tools/reports/encounter_census.js) as one campaign:
## the player takes beatable spots (favorable or challenging, core/encounter.gd) one by one, earliest area first, gains the game's kill experience
## (threat bonus included) plus the first-sight bonus per species, levels up and evolves along a route when at the level cap. Each creature counts once.
## Reports what each stage was fed by, where the player stalls, what respawning creatures can still give there, and what blocks the walk.
## Not counted: observations, quests, items, skills. Evolution conditions are not checked (kills and large kills are printed so they can be read off).
## Use: godot --headless --path . debug/runs/progression_run.tscn -- <folder with r1_s1.json ...>

const AREAS := ["r1", "r2", "r3", "r4", "r5"]
const ROUTES := {
	"strength": ["goblin_brute", "goblin_crusher", "goblin_warlord", "goblin_titan"],
	"shadow": ["goblin_shadow", "goblin_assassin", "goblin_wraith", "goblin_umbra"],
}
const BEATABLE := ["favorable", "challenging"]

var _spots: Array = []
var _catch := false   # does the player run down a creature that flees (the census probe stands still, so it cannot tell)

## Player stages shown in the supply table: forms along the route at the start and middle of each.
const STAGES := [[0, 1], [0, 5], [0, 10], [0, 15], [1, 1], [1, 10], [2, 1], [2, 14], [3, 1]]


func _ready() -> void:
	var dir: String = OS.get_cmdline_user_args()[0]
	for rid in AREAS:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s_s1.json" % [dir, rid]))
		if not parsed is Array:
			print("MISSING ", rid)
			continue
		var bad := 0
		for a: Dictionary in parsed:
			if a.has("error") or (a.get("roster", []) as Array).is_empty():
				bad += 1
				continue
			var roster: Array = []
			var giant := false
			# the census file lists everyone who reacted; only those who reached the player fought (as in encounter_probe _finish)
			for r: Dictionary in a["roster"]:
				if float(r["at"]) < 0.0:
					continue
				var strikes := int(r["strikes"])
				var until := float(r["until"])
				roster.append({"species": r["species"], "who": r["who"], "at": float(r["at"]), "until": until if until >= 0.0 else INF,
					"cycle": float(r["near_s"]) / strikes if strikes >= 2 else 0.0, "opened": bool(r.get("opened", false))})
				giant = giant or str(DataDB.monsters[r["species"]].get("size_class", "")) == "giant"
			if roster.is_empty() or giant:
				continue   # giants are meant to stay unbeatable until the end of the game
			_spots.append({"area": rid, "id": str(a["anchor"]), "roster": roster, "forced": float(a.get("route_m", 999.0)) < float(a.get("sight", 0.0))})
		print("AREA %s: %d spots measured, %d without a fight or failed" % [rid, _spots.filter(func(s: Dictionary) -> bool: return s["area"] == rid).size(), bad])
	for caught in [false, true]:
		_catch = caught
		print("\n##### runaways %s" % ("are caught and killed" if caught else "get away"))
		for route in ROUTES:
			_supply(str(route))
			_play(str(route))
	get_tree().quit()


func _play(route: String) -> void:
	print("\n=== route: ", route)
	var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
	run.force_evolve("goblin_weak")
	var chain: Array = ROUTES[route]
	var step := 0
	var dead := {}
	var seen := {}
	var kills := 0
	var large := 0
	var gained := {}          # area -> xp in this stage
	var entered := {}
	var ceiling := 0          # areas opened so far (index into AREAS)
	while true:
		if run.progression.at_cap() and step < chain.size():
			_stage_report(run, gained, kills, large)
			run.force_evolve(str(chain[step]))
			step += 1
			gained = {}
			continue
		var best := {}
		var best_score := INF
		for s: Dictionary in _spots:
			var idx := AREAS.find(s["area"])
			if idx > ceiling:
				continue
			var live: Array = s["roster"].filter(func(r: Dictionary) -> bool: return not dead.has("%s/%s" % [s["area"], r["who"]]))
			if live.is_empty() or not (_catch or live.any(func(r: Dictionary) -> bool: return is_inf(float(r["until"])))):
				continue
			var ev := Encounter.evaluate(run.form_id, run.progression.level, live)
			if not str(ev["class"]) in BEATABLE:
				continue
			var score := float(idx) * 10.0 + (0.0 if ev["class"] == "favorable" else 1.0) - float(ev["win"])
			if score < best_score:
				best_score = score
				best = {"spot": s, "live": live}
		if best.is_empty():
			if ceiling < AREAS.size() - 1:
				ceiling += 1
				_enter(run, AREAS[ceiling], dead, entered)
				continue
			break
		var area: String = best["spot"]["area"]
		if not entered.has(area):
			_enter(run, area, dead, entered)
		for r: Dictionary in best["live"]:
			if not _catch and not is_inf(float(r["until"])):
				continue   # it ran away: no experience, still there
			dead["%s/%s" % [area, r["who"]]] = true
			var sp := str(r["species"])
			var xp := _kill_xp(run, sp)
			if not seen.has(sp):
				seen[sp] = true
				xp += float(DataDB.balance["progression"]["discovery_xp"])
			kills += 1
			if str(DataDB.monsters[sp].get("size", "")) in ["large", "giant"]:
				large += 1
			gained[area] = float(gained.get(area, 0.0)) + xp
			run.progression.add_xp(xp)
	_stage_report(run, gained, kills, large)
	print("STALLED: nothing beatable is left in any area at %s level %d (needs %d more xp for the next level)" % [run.form_id, run.progression.level,
		int(run.progression.xp_needed() - run.progression.xp)])
	_farm(run)


func _stage_report(run: RunState, gained: Dictionary, kills: int, large: int) -> void:
	var parts: Array = []
	var total := 0.0
	for a in AREAS:
		if gained.has(a):
			parts.append("%s %d" % [a, int(gained[a])])
			total += float(gained[a])
	print("STAGE %s reached level %d/%d: %d xp from %s (kills so far %d, large %d)" % [run.form_id, run.progression.level, run.progression.level_cap(),
		int(total), ", ".join(parts), kills, large])


## What each area offers a fresh visitor of a given strength: kill experience from the spots that are beatable then (each creature once).
func _supply(route: String) -> void:
	print("\nSUPPLY (%s route): beatable kill xp per area at each strength, first visit; 'need' is what the whole form still needs" % route)
	var chain: Array = ["goblin_weak"] + (ROUTES[route] as Array)
	for st: Array in STAGES:
		var run := RunState.new(DataDB.balance, DataDB.skills, DataDB.forms, DataDB.items)
		for i in int(st[0]) + 1:
			run.force_evolve(str(chain[i]))
		var need := 0.0
		for l in range(int(st[1]), run.progression.level_cap()):
			need += run.progression.xp_needed(l)
		run.progression.level = int(st[1])
		var parts: Array = []
		for area: String in AREAS:
			var got := {}
			for s: Dictionary in _spots:
				if s["area"] != area or not str(Encounter.evaluate(run.form_id, run.progression.level, s["roster"])["class"]) in BEATABLE:
					continue
				for r: Dictionary in s["roster"]:
					if _catch or is_inf(float(r["until"])):
						got[r["who"]] = _kill_xp(run, str(r["species"]))
			var sum := 0.0
			for k in got:
				sum += float(got[k])
			parts.append("%s %d (%d)" % [area, int(sum), got.size()])
		print("  %s level %d, need %d: %s" % [run.form_id, int(st[1]), int(need), ", ".join(parts)])


## The walk through an area when the player first gets there: the spots on it that are not beatable at that moment.
func _enter(run: RunState, area: String, dead: Dictionary, entered: Dictionary) -> void:
	entered[area] = true
	var blocked: Array = []
	var forced := 0
	for s: Dictionary in _spots:
		if s["area"] != area or not s["forced"]:
			continue
		forced += 1
		var live: Array = s["roster"].filter(func(r: Dictionary) -> bool: return not dead.has("%s/%s" % [area, r["who"]]))
		if live.is_empty():
			continue
		var c: String = Encounter.evaluate(run.form_id, run.progression.level, live)["class"]
		if not c in BEATABLE:
			blocked.append("%s %s" % [s["id"], c])
	print("ENTER %s as %s level %d: %d spots on the walk, %d not beatable %s" % [area, run.form_id, run.progression.level, forced, blocked.size(), blocked])


## Experience one full round of respawning creatures gives at the stall point (creatures that never breed stay dead).
func _farm(run: RunState) -> void:
	var total := 0.0
	var counted := {}
	var spots := 0
	for s: Dictionary in _spots:
		var live: Array = s["roster"].filter(func(r: Dictionary) -> bool: return float(Ecology.species(str(r["species"])).get("birth_per_hour", 0.0)) > 0.0)
		if live.is_empty() or live.size() < (s["roster"] as Array).size():
			continue
		if not str(Encounter.evaluate(run.form_id, run.progression.level, live)["class"]) in BEATABLE:
			continue
		spots += 1
		for r: Dictionary in live:
			var key := "%s/%s" % [s["area"], r["who"]]
			if not counted.has(key):
				counted[key] = true
				total += _kill_xp(run, str(r["species"]))
	print("RESPAWN at this strength: %d beatable spots, %d creatures, %d xp per round" % [spots, counted.size(), int(total)])


## Same reward as a kill in the game (actors/enemies/enemy.gd xp_value), without the rare-individual bonus.
func _kill_xp(run: RunState, sp: String) -> float:
	var m: Dictionary = DataDB.monsters[sp]
	var ratio := CombatMath.threat_ratio(run.stat("max_hp"), run.stat("attack"), CombatMath.defense(run.stat("defense"), run.mod("defense_add")),
		run.mod("damage_mult"), float(m["max_hp"]), CombatMath.enemy_damage(m))
	var label := Survival.threat_label(ratio * Survival.attack_speed_factor(Survival.attack_cycle(m, 1.0)))
	return Survival.additive_kill_xp(float(m["xp"]), 1.0, label) * 1.2
