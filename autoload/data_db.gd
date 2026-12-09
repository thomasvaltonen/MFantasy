extends Node
## Lataa ja validoi data/-kansion JSON-tiedostot.

var balance: Dictionary = {}
var monsters: Dictionary = {}
var skills: Dictionary = {}
var models: Dictionary = {}
var forms: Dictionary = {}
var organization: Dictionary = {}   ## kohtaamisten organisaatio: pesäluokat, hälytysportaat, ryhmät (data/organization.json)
var items: Dictionary = {}
var regions: Dictionary = {}
var ecology: Dictionary = {}
var equipment: Dictionary = {}
var factions: Dictionary = {}
var posture: Dictionary = {}
var presence: Dictionary = {}
var rooms: Dictionary = {}
var stashes: Dictionary = {}
var hints: Dictionary = {}
var tribes: Dictionary = {}   # heimopesät: jättiläisen kansa (data/tribes.json)
var props: Dictionary = {}
var survival: Dictionary = {}
var quests: Dictionary = {}
var community: Dictionary = {}
var audio: Dictionary = {}
var dialogue: Dictionary = {}
var outdoor_chunks: Dictionary = {}
var openworld: Dictionary = {}
var errors: Array[String] = []

const MONSTER_KEYS := ["model", "radius", "height", "name", "max_hp", "poise", "xp", "aggressive", "flee_hp_frac", "walk_speed", "chase_speed", "sight_range", "close_range", "fov_deg", "lose_range", "lose_time", "chase_time", "search_time", "attack_range", "telegraph_time", "strike_time", "strike_speed", "recover_time", "damage", "knockback", "color", "scale", "appraise_weakness", "appraise_secret"]
const ATTACK_KEYS := ["cost", "damage", "windup", "recovery", "range", "half_arc_deg", "lunge_speed", "knockback", "assist_range", "hitstop", "shake"]
const LIGHT_KEYS := ["combo_len", "combo_window", "finisher_damage_mult", "finisher_knockback_mult", "finisher_windup", "finisher_recovery", "finisher_range_bonus", "finisher_shake"]
const HEAVY_KEYS := ["armor_windup", "armor_knockback_mult", "ring_radius"]
const PLAYER_KEYS := ["form_name", "mp_regen", "stamina_regen", "stamina_regen_delay", "walk_speed", "run_speed", "sneak_speed", "accel", "turn_speed", "sprint_cost_per_s", "dodge_cost", "dodge_speed", "dodge_time", "dodge_iframes", "stagger_time", "light", "heavy"]
const ACTIVE_EFFECTS := ["burst", "lunge", "buff", "poison_burst", "heal", "scare", "poison_cloud", "decoy_noise", "interrupt_arc"]


func _ready() -> void:
	balance = _load_json("res://data/balance.json")
	monsters = _load_json("res://data/monsters.json")
	skills = _load_json("res://data/skills.json")
	models = _load_json("res://data/models.json")
	forms = _load_json("res://data/evolutions.json")
	items = _load_json("res://data/items.json")
	regions = _load_json("res://data/regions.json")
	ecology = _load_json("res://data/ecology.json")
	equipment = _load_json("res://data/equipment.json")
	factions = _load_json("res://data/factions.json")
	posture = _load_json("res://data/posture.json")
	presence = _load_json("res://data/presence.json")
	rooms = _load_json("res://data/rooms.json")
	tribes = _load_json("res://data/tribes.json")
	organization = _load_json("res://data/organization.json")
	stashes = _load_json("res://data/stashes.json")
	hints = _load_json("res://data/hints.json")
	props = _load_json("res://data/props.json")
	survival = _load_json("res://data/survival.json")
	quests = _load_json("res://data/quests.json")
	community = _load_json("res://data/community.json")
	audio = _load_json("res://data/audio.json")
	dialogue = _load_json("res://data/dialogue.json")
	outdoor_chunks = _load_json("res://data/outdoor_chunks.json")
	openworld = _load_json("res://data/openworld.json")
	var life := _load_json("res://data/outdoor_life.json")
	regions["extra"] = life.get("extra", {})
	for rid in life.get("patch", {}):
		(regions["regions"][rid] as Dictionary).merge(life["patch"][rid], true)
	var villages: Dictionary = life.get("village", {})
	for rid in villages:
		if not regions["regions"].has(rid):
			continue
		var grow: Dictionary = villages[rid]
		var reg: Dictionary = regions["regions"][rid]
		var v: Dictionary = reg["outdoor"]["village"]
		v["houses"] = grow["houses"]
		v["radius"] = grow["radius"]
		if grow.has("route_end"):   # tie päättyy suuremman kylän portille
			var pts: Array = reg["outdoor"]["route"]["points"]
			pts[pts.size() - 1] = grow["route_end"]
		for flat in reg["cave"].get("ground_flat", []):   # kylän alla tasainen maa myös uusille taloille
			if absf(float(flat["center"][0]) - float(v["center"][0])) < 0.1 and absf(float(flat["center"][1]) - float(v["center"][1])) < 0.1:
				flat["radius"] = grow["ground_flat_radius"]
	_validate()
	_validate_forms()
	_validate_items()
	_validate_regions()
	_validate_ecology()
	_validate_equipment()
	_validate_factions()
	_validate_posture()
	_validate_presence()
	_validate_rooms()
	_validate_props()
	_validate_outdoor_chunks()
	_validate_outdoor_encounters()
	_validate_openworld()
	_validate_survival()
	errors.append_array(Quests.validate())
	errors.append_array(Dialogue.validate_all(dialogue))
	for e in errors:
		push_error(e)


func _load_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		errors.append("DataDB: tiedostoa ei voi avata: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		errors.append("DataDB: virheellinen JSON: " + path)
		return {}
	return parsed


func _validate() -> void:
	_require(balance, ["player", "noise", "stats", "combat", "progression", "mastery", "spawner", "world", "camera"], "balance")
	if balance.has("player"):
		_require(balance["player"], PLAYER_KEYS, "balance.player")
		for k in ["light", "heavy"]:
			if balance["player"].has(k):
				_require(balance["player"][k], ATTACK_KEYS, "balance.player." + k)
				_require(balance["player"][k], LIGHT_KEYS if k == "light" else HEAVY_KEYS, "balance.player." + k)
	if balance.has("stats"):
		_require(balance["stats"], ["attack", "defense", "speed", "magic", "max_hp", "max_stamina", "max_mp"], "balance.stats")
		for s in balance["stats"]:
			_require(balance["stats"][s], ["base", "growth"], "balance.stats." + s)
	if balance.has("progression"):
		_require(balance["progression"], ["xp_base", "xp_growth", "level_cap", "skill_points_num", "skill_points_den", "stat_level_scale", "xp_tiers", "heal_fraction", "discovery_xp"], "balance.progression")
	if balance.has("mastery"):
		_require(balance["mastery"], ["base", "growth", "max_level"], "balance.mastery")
	if balance.has("combat"):
		_require(balance["combat"], ["base_attack", "base_defense", "base_speed", "attack_stat_scale", "defense_stat_scale", "speed_stat_scale", "sneak_attack_mult", "sneak_behind_dot", "low_hp_frac", "min_damage_taken_mult"], "balance.combat")
	if balance.has("world"):
		_require(balance["world"], ["grid", "cell", "rooms", "room_radius_min", "room_radius_max", "corridor_width", "room_gap", "wall_height", "torch_spacing", "max_torches", "lights", "base_ambient", "ambient_color", "saturation", "vision_light", "lava", "props", "vision_floor"], "balance.world")
	if balance.has("spawner"):
		_require(balance["spawner"], ["rooms", "respawn_s", "max_alive", "min_player_dist", "respawn_types"], "balance.spawner")
		for room_list in balance["spawner"].get("rooms", []):
			for pair in room_list:
				if not monsters.has(pair[0]):
					errors.append("balance.spawner: tuntematon vihollinen '%s'" % pair[0])
		for t in balance["spawner"].get("respawn_types", []):
			if not monsters.has(t):
				errors.append("balance.spawner: tuntematon vihollinen '%s'" % t)
	for id in monsters:
		_require(monsters[id], MONSTER_KEYS, "monsters." + id)
		if monsters[id].has("model") and not models.has(monsters[id]["model"]):
			errors.append("monsters.%s: tuntematon malli '%s'" % [id, monsters[id]["model"]])
	for id in skills:
		_validate_skill(id, skills[id])


func _validate_skill(id: String, s: Dictionary) -> void:
	var ctx := "skills." + id
	_require(s, ["name", "type", "desc"], ctx)
	if s.get("type", "") not in ["active", "passive"]:
		errors.append("%s: tuntematon type" % ctx)
	if not (s.has("start") or s.has("unlock") or s.has("buy") or s.has("merge") or s.get("boon", false) or s.get("form_skill", false)):
		errors.append("%s: taidolla ei ole avaustapaa (start/unlock/buy)" % ctx)
	if s.has("merge"):
		_require(s["merge"], ["from", "level"], ctx + ".merge")
		for src in s["merge"].get("from", []):
			if not skills.has(src):
				errors.append("%s: yhdistyvä lähdetaito '%s' puuttuu" % [ctx, src])
	if s.has("unlock"):
		errors.append_array(Conditions.validate(s["unlock"], ctx + ".unlock"))
	if s.has("buy"):
		_require(s["buy"], ["cost", "when"], ctx + ".buy")
		if s["buy"].has("when"):
			errors.append_array(Conditions.validate(s["buy"]["when"], ctx + ".buy.when"))
	if s["type"] == "active":
		if not s.has("active"):
			errors.append("%s: aktiiviselta puuttuu 'active'" % ctx)
		else:
			_require(s["active"], ["cooldown", "mp", "stamina", "effect", "scale_per_level"], ctx + ".active")
			var eff: Dictionary = s["active"].get("effect", {})
			if eff.get("type", "") not in ACTIVE_EFFECTS:
				errors.append("%s: tuntematon aktiivinen efekti" % ctx)


func _require(d: Dictionary, keys: Array, ctx: String) -> void:
	for k in keys:
		if not d.has(k):
			errors.append("DataDB: puuttuva kenttä '%s' kohdassa %s" % [k, ctx])


func _validate_openworld() -> void:
	if not openworld.has_all(["region", "bounds", "roads", "rivers", "structures", "sites", "encounters", "areas", "flats"]):
		errors.append("openworld.json is missing a required section")
		return
	var b: Array = openworld["bounds"]
	var bounds := Rect2(float(b[0]), float(b[1]), float(b[2]) - float(b[0]), float(b[3]) - float(b[1]))
	var ids := {}
	for r in openworld["roads"]:
		if ids.has(r["id"]) or (r["points"] as Array).size() < 2:
			errors.append("openworld road %s: duplicate id or too few points" % r["id"])
		ids[r["id"]] = true
		for p in r["points"]:
			if p is Array and not bounds.has_point(Vector2(float(p[0]), float(p[1]))):
				errors.append("openworld road %s leaves the bounds" % r["id"])
	for br in openworld.get("bridges", []):
		if not ids.has(br["road"]) or int(br["river"]) >= (openworld["rivers"] as Array).size():
			errors.append("openworld bridge refers to a missing road or river")
	for s in openworld["structures"]:
		if str(s["kind"]) not in OpenSites.KINDS:
			errors.append("openworld structure kind unknown: %s" % s["kind"])
	for id in openworld["encounters"]:
		var e: Dictionary = openworld["encounters"][id]
		if not monsters.has(e["species"]):
			errors.append("openworld encounter %s: unknown species" % id)
	for id in openworld["sites"]:
		if not (openworld["sites"][id] as Dictionary).has_all(["position", "role", "height", "clearance", "label", "description"]):
			errors.append("openworld site %s is missing a field" % id)
	for c in openworld.get("caches", []):
		if not (c as Dictionary).has_all(["id", "at", "kind", "tier", "equipment", "items"]) or ids.has("cache_" + str(c["id"])):
			errors.append("openworld cache %s: missing field or duplicate id" % c.get("id", "?"))
			continue
		ids["cache_" + str(c["id"])] = true
		for item_id in c["items"]:
			if not items.has(item_id):
				errors.append("openworld cache %s: unknown item %s" % [c["id"], item_id])


func _validate_outdoor_chunks() -> void:
	var sites: Variant = outdoor_chunks.get("sites")
	if not sites is Dictionary:
		errors.append("outdoor_chunks.sites must be a dictionary")
		return
	for id in sites:
		var site: Variant = sites[id]
		var context := "outdoor_chunks.sites.%s" % id
		if str(id).is_empty() or not (site is Dictionary and site.has_all(["position", "role", "height", "clearance", "label", "description"])):
			errors.append(context + " is missing required site data")
			continue
		_validate_outdoor_position(site["position"], context)
		if not (site["role"] is String and not props.get("roles", {}).get(site["role"], []).is_empty()):
			errors.append(context + ".role must reference a model role")
		for field in ["height", "clearance"]:
			_validate_outdoor_size(site[field], context + "." + field)
		for field in ["label", "description"]:
			if not (site[field] is String and not site[field].strip_edges().is_empty()):
				errors.append(context + "." + field + " must contain text")


func _validate_outdoor_encounters() -> void:
	var encounters: Variant = outdoor_chunks.get("encounters", {})
	if not encounters is Dictionary:
		errors.append("outdoor_chunks.encounters must be a dictionary")
		return
	for id in encounters:
		var encounter: Variant = encounters[id]
		var context := "outdoor_chunks.encounters.%s" % id
		if str(id).is_empty() or not (encounter is Dictionary and encounter.has_all(["position", "species", "defend_radius", "clearance"])):
			errors.append(context + " is missing required encounter data")
			continue
		_validate_outdoor_position(encounter["position"], context)
		if not (encounter["species"] is String and monsters.has(encounter["species"])):
			errors.append(context + ".species must reference an existing creature definition")
		for field in ["defend_radius", "clearance"]:
			_validate_outdoor_size(encounter[field], context + "." + field)


func _validate_outdoor_position(point: Variant, context: String) -> void:
	var edge := OutdoorChunkGrid.TILE_SIZE * OutdoorChunkGrid.WIDTH
	if not (point is Array and point.size() == 2 and point.all(func(n: Variant) -> bool: return (n is float or n is int) and float(n) >= 0.0 and float(n) < edge)):
		errors.append(context + ".position must contain two coordinates inside the preview")


func _validate_outdoor_size(value: Variant, context: String) -> void:
	if not ((value is float or value is int) and is_finite(float(value)) and float(value) > 0.0):
		errors.append(context + " must be positive")


func _validate_forms() -> void:
	if not forms.has("goblin_baby"):
		errors.append("evolutions: lähtömuoto 'goblin_baby' puuttuu")
	for id in forms:
		var f: Dictionary = forms[id]
		_require(f, ["name", "tier", "level_cap", "from", "desc", "appearance"], "evolutions." + id)
		for p in f.get("from", []):
			if not forms.has(p):
				errors.append("evolutions.%s: tuntematon lähtömuoto '%s'" % [id, p])
		if int(f.get("tier", 0)) > 0:
			if not f.has("conditions"):
				errors.append("evolutions.%s: ehdot puuttuvat" % id)
			else:
				errors.append_array(Conditions.validate(f["conditions"], "evolutions.%s.conditions" % id))
			_require(f, ["bonus", "growth", "skills"], "evolutions." + id)
		for sid in f.get("skills", []):
			if not skills.has(sid):
				errors.append("evolutions.%s: tuntematon taito '%s'" % [id, sid])
		for k in f.get("bonus", {}):
			if not balance.get("stats", {}).has(k):
				errors.append("evolutions.%s: tuntematon stat '%s'" % [id, k])
		var ap: Dictionary = f.get("appearance", {})
		if f.has("model"):
			_require(f, ["size"], "evolutions." + id)   # oma malli: ulkoasu tulee mallista (appearance on tyhjä), size on pelin koko
			if not ap.is_empty():
				errors.append("evolutions.%s: mallillisella muodolla ei saa olla appearance-arvoja (sävy, hehku, osat, skaala)" % id)
		else:
			_require(ap, ["scale", "tint", "parts"], "evolutions.%s.appearance" % id)


func _validate_items() -> void:
	for id in items:
		_require(items[id], ["name", "hunger", "heal", "shape", "eat_time"], "items." + id)
	for id in monsters:
		for d in monsters[id].get("drops", []):
			if not items.has(d["item"]):
				errors.append("monsters.%s: tuntematon pudotus '%s'" % [id, d["item"]])


func _validate_regions() -> void:
	if not regions.has("start_region") or not regions.has("regions"):
		errors.append("regions: 'start_region' tai 'regions' puuttuu")
		return
	var rs: Dictionary = regions["regions"]
	if not rs.has(regions["start_region"]):
		errors.append("regions: aloitusalue '%s' puuttuu" % regions["start_region"])
	for rid in rs:
		var r: Dictionary = rs[rid]
		var ctx: String = "regions." + str(rid)
		_require(r, ["name", "cave", "spawn", "theme", "monsters", "nests", "items", "transitions", "lights"], ctx)
		_require(r.get("cave", {}), ["seed", "cell", "chunk", "bounds", "halls"], ctx + ".cave")
		for m in r.get("monsters", []):
			if not monsters.has(m["type"]):
				errors.append("%s: tuntematon vihollinen '%s'" % [ctx, m["type"]])
		for n in r.get("nests", []):
			_require(n, ["id", "species", "cap", "start", "guards"], ctx + ".nest")
			if not monsters.has(n.get("species", "")):
				errors.append("%s: pesän laji '%s' puuttuu" % [ctx, n.get("species", "")])
			if n.has("leader") and not monsters.has(n["leader"]):
				errors.append("%s: pesän johtaja '%s' puuttuu" % [ctx, n["leader"]])
		for g in r.get("giants", []):
			if not monsters.has(g.get("species", "")):
				errors.append("%s: tuntematon jättiläinen '%s'" % [ctx, g.get("species", "")])
			elif monsters[g["species"]].get("size", "") != "giant":
				errors.append("%s: '%s' ei ole kokoluokaltaan jättiläinen" % [ctx, g["species"]])
		for iid in r.get("items", {}):
			if not items.has(iid):
				errors.append("%s: tuntematon esine '%s'" % [ctx, iid])
		for t in r.get("transitions", []):
			_require(t, ["id", "pos", "inward", "to", "to_id"], ctx + ".transition")
			if t.has("requires"):
				errors.append_array(Conditions.validate(t["requires"], ctx + ".transition.requires"))
			if not rs.has(t.get("to", "")):
				errors.append("%s: siirtymän kohde '%s' puuttuu" % [ctx, t.get("to", "")])
				continue
			var found := false
			for u in rs[t["to"]].get("transitions", []):
				if u["id"] == t["to_id"] and u["to"] == rid and u["to_id"] == t["id"]:
					found = true
			if not found:
				errors.append("%s: siirtymällä '%s' ei ole vastaparia alueella '%s'" % [ctx, t["id"], t["to"]])


## Alueen määritelmä: luola-alueet (regions.json) tai muu alue (outdoor_life.json `extra`, esim. metsätie).
func region_def(id: String) -> Dictionary:
	return regions["regions"][id] if regions["regions"].has(id) else regions["extra"][id]


func has_region(id: String) -> bool:
	return regions["regions"].has(id) or regions.get("extra", {}).has(id)


## Kaikki alueet ovat saavutettavissa aloitusalueelta siirtymiä pitkin.
func regions_connected() -> bool:
	var seen := {regions["start_region"]: true}
	var queue: Array = [regions["start_region"]]
	while not queue.is_empty():
		var cur: String = queue.pop_front()
		for t in regions["regions"][cur].get("transitions", []):
			if not seen.has(t["to"]):
				seen[t["to"]] = true
				queue.append(t["to"])
	return seen.size() == (regions["regions"] as Dictionary).size()


func _validate_ecology() -> void:
	_require(ecology, ["clock", "reaction", "species", "nest"], "ecology")
	var sp: Dictionary = ecology.get("species", {})
	for id in sp:
		if not monsters.has(id):
			errors.append("ecology.species: tuntematon laji '%s'" % id)
		_require(sp[id], ["rank", "diet", "prey", "active", "birth_per_hour"], "ecology.species." + str(id))
		for p in sp[id].get("prey", []):
			if not sp.has(p):
				errors.append("ecology.species.%s: saaliilla '%s' ei ole lajitietoa" % [id, p])
	for rid in regions.get("regions", {}):
		for n in regions["regions"][rid].get("nests", []):
			if not sp.has(n.get("species", "")):
				errors.append("regions.%s: pesän lajilla '%s' ei ole ekologiatietoa" % [rid, n.get("species", "")])


func _validate_presence() -> void:
	_require(presence, ["max_roamers", "arrive_radius", "loiter_radius", "reasons", "events"], "presence")
	var anchors := ["nest", "route", "prey_nest", "ruined_nest", "transition", "enemy_nest"]
	var behaviors := ["loiter", "post", "route", "travel", "leave"]
	for id in presence.get("reasons", {}):
		var r: Dictionary = presence["reasons"][id]
		_require(r, ["anchor", "behavior", "text"], "presence.reasons." + str(id))
		if not (r.get("anchor", "") in anchors):
			errors.append("presence.reasons.%s: tuntematon ankkuri" % id)
		if not (r.get("behavior", "") in behaviors):
			errors.append("presence.reasons.%s: tuntematon käytös" % id)
	for ev in presence.get("events", []):
		_require(ev, ["id", "reason", "when", "cooldown_hours", "ttl_hours"], "presence.events")
		if not presence.get("reasons", {}).has(ev.get("reason", "")):
			errors.append("presence.events.%s: tuntematon syy" % ev.get("id", "?"))
		errors.append_array(Conditions.validate(ev.get("when", {}), "presence.events." + str(ev.get("id", "?"))))


func _validate_rooms() -> void:
	_require(rooms, ["margin", "height", "mix_chance", "styles", "materials"], "rooms")
	for sid in rooms.get("styles", {}):
		var st: Dictionary = rooms["styles"][sid]
		_require(st, ["floors", "walls", "wall_mix", "ceilings", "pillars", "frames"], "rooms.styles." + str(sid))
		for k in ["pillars", "frames"]:
			for m in st.get(k, []):
				if not rooms.get("materials", {}).has(m):
					errors.append("rooms.styles.%s: tuntematon materiaali '%s'" % [sid, m])
		for k in ["floors", "walls", "wall_mix"]:
			for piece in st.get(k, []):
				if not ResourceLoader.exists("res://assets/village/%s.gltf" % piece):   # viennissä vain tuotu resurssi
					errors.append("rooms.styles.%s: palaa '%s' ei löydy" % [sid, piece])
	for rid in regions.get("regions", {}):
		for tr in regions["regions"][rid].get("treasure_rooms", []):
			if not rooms.get("styles", {}).has(tr.get("style", "")):
				errors.append("regions.%s: huoneen tyyliä '%s' ei ole rooms.json:ssa" % [rid, tr.get("style", "")])


func _validate_props() -> void:
	_require(props, ["roles", "missing"], "props")
	for role in props.get("roles", {}):
		for path in props["roles"][role]:
			if not ResourceLoader.exists(path):
				errors.append("props.roles.%s: mallia '%s' ei löydy" % [role, path])


func _validate_survival() -> void:
	_require(survival, ["dodge", "avoidance", "chase", "threat", "advantages", "species_advantages", "rest", "hunt", "fear"], "survival")
	for sid in survival.get("species_advantages", {}):
		if not monsters.has(sid):
			errors.append("survival.species_advantages: tuntematon laji '%s'" % sid)
		if not survival.get("advantages", {}).has(survival["species_advantages"][sid]):
			errors.append("survival.species_advantages.%s: tuntematon etu" % sid)
	for aid in survival.get("advantages", {}):
		if (survival["advantages"][aid].get("counters", []) as Array).is_empty():
			errors.append("survival.advantages.%s: etu ilman vastakeinoa" % aid)
	for r in presence.get("reasons", {}):
		if not survival.get("chase", {}).get("reasons", {}).has(r):
			errors.append("survival.chase.reasons: syy '%s' puuttuu" % r)


func _validate_equipment() -> void:
	_require(equipment, ["slots", "slot_types", "slot_names", "labels", "pct", "items"], "equipment")
	for id in equipment.get("items", {}):
		var it: Dictionary = equipment["items"][id]
		_require(it, ["name", "slot", "tier", "desc", "effects"], "equipment." + str(id))
		if not (it.get("slot", "") in equipment.get("slot_types", [])):
			errors.append("equipment.%s: tuntematon paikka '%s'" % [id, it.get("slot", "")])
		if items.has(id):
			errors.append("equipment.%s: sama id kuin esineellä" % id)
		for k in it.get("effects", {}):
			if not equipment.get("labels", {}).has(k):
				errors.append("equipment.%s: vaikutuksella '%s' ei ole nimeä" % [id, k])
		for sid in it.get("skill_levels", {}):
			if not skills.has(sid):
				errors.append("equipment.%s: tuntematon taito '%s'" % [id, sid])


func _validate_factions() -> void:
	_require(factions, ["thresholds", "factions", "relations", "raid", "gift"], "factions")
	var seen := {}
	for fid in factions.get("factions", {}):
		for sp in factions["factions"][fid].get("species", []):
			if not monsters.has(sp):
				errors.append("factions.%s: tuntematon laji '%s'" % [fid, sp])
			if seen.has(sp):
				errors.append("factions: laji '%s' kuuluu kahteen ryhmittymään" % sp)
			seen[sp] = fid
	for r in factions.get("relations", []):
		for k in ["a", "b"]:
			if not factions["factions"].has(r.get(k, "")):
				errors.append("factions.relations: tuntematon ryhmittymä '%s'" % r.get(k, ""))
	for sp in ecology.get("species", {}):
		if not seen.has(sp):
			errors.append("factions: ekologialajilla '%s' ei ole ryhmittymää" % sp)


func _validate_posture() -> void:
	_require(posture, ["bones", "default", "forms", "monsters"], "posture")
	for k in posture.get("default", {}):
		if not (k in Posture.KEYS):
			errors.append("posture.default: tuntematon avain '%s'" % k)
	for fid in posture.get("forms", {}):
		if not forms.has(fid):
			errors.append("posture.forms: tuntematon muoto '%s'" % fid)
		for k in posture["forms"][fid]:
			if not (k in Posture.KEYS):
				errors.append("posture.forms.%s: tuntematon avain '%s'" % [fid, k])
	for mid in posture.get("monsters", {}):
		if not monsters.has(mid):
			errors.append("posture.monsters: tuntematon laji '%s'" % mid)
