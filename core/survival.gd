class_name Survival
extends RefCounted
## Taistelun hinta ja varovaisuuden palkinto: lepopaikan turvallisuus (maailman tilasta), takaa-ajon sitkeys, uhka-arvio.
## Laskenta on solmuista riippumatonta (konteksti-sanakirja), jotta se on testattavissa; `scan` kerää kontekstin kohtauksen ryhmistä.
## Kaikki luvut ovat datassa (data/survival.json).


static func cfg() -> Dictionary:
	return DataDB.survival


# --- Lepo ---------------------------------------------------------------------------------------------------

## Kerää lepopaikan kontekstin kohtauksen ryhmistä (pesät, vihollisten reitit, raadot, valot, melu, kulkijat).
static func scan(tree: SceneTree, pos: Vector3, hour: float, noise_age_s: float, noise_pos: Vector3) -> Dictionary:
	var ctx := {"pos": pos, "hour": hour, "abandoned": [], "routes": [], "nests": [], "corpses": [], "lights": [], "roamers": [], "noise_age": noise_age_s, "noise_pos": noise_pos}
	for o in tree.get_nodes_in_group("nests"):
		var n := o as Nest
		if n == null or n.is_destroyed:
			continue
		if n.abandoned:
			ctx["abandoned"].append(n.global_position)
			continue
		ctx["nests"].append({"pos": n.global_position, "species": n.species, "nest_id": n.nest_id, "active": Ecology.is_active(n.species, hour)})
	for o in tree.get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null:
			continue
		if e.is_dead:
			ctx["corpses"].append(e.global_position)
			continue
		if e.roamer_id != "":
			ctx["roamers"].append({"pos": e.global_position, "reason": e.presence_reason, "species": e.monster_id})
		elif not e.route.is_empty() and not e.is_guard and e.nest_id != "":
			ctx["routes"].append({"from": e.nest_pos, "to": e.active_route()[0], "species": e.monster_id, "reason": e.presence_reason, "nest_id": e.nest_id, "active": Ecology.is_active(e.monster_id, hour)})
	for o in tree.get_nodes_in_group("light_sources"):
		if o is Node3D and (o as Node3D).is_visible_in_tree():
			ctx["lights"].append((o as Node3D).global_position)
	return ctx


## Takaa-ajon sitoutuminen ja pako (käyttäjän linja 24.11.): lähellä oleva tai äskettäin taistellut jahtaaja ei kadota pelaajaa; pako vaatii useita ehtoja yhtä aikaa
## (kaukana, näköyhteys poikki pitkään, pelaaja hiljaa), tai erittäin suuren etäisyyden. Palauttaa päättymissyyn ("" = jahti jatkuu).
## dist: etäisyys; lost_t: aika ilman havaintoa; quiet: pelaaja ei juokse; since_combat: aika viime iskusta; lose_r: lajin menetysetäisyys (sitkeydellä kerrottu).
static func chase_escape(dist: float, lost_t: float, quiet: bool, since_combat: float, lose_r: float, tenacity: float) -> String:
	var c: Dictionary = cfg()["chase"]
	if dist < float(c["commit_range"]) or since_combat < float(c["commit_after_combat_s"]):
		return ""   # kiinni: lähihavainto ja kuulo pitävät jäljillä
	if dist > lose_r * float(c["escape_far_mult"]):
		return "etäisyys"   # aivan toisessa päässä: jälki on kylmä
	if dist > maxf(float(c["escape_dist"]), lose_r) and lost_t > float(c["escape_lost_s"]) * tenacity and quiet:
		return "pako"   # kaukana, näköyhteys poikki pitkään ja pelaaja hiljaa
	return ""


static func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * t).distance_to(p)


static func _near(d: float, radius: float) -> float:
	return clampf(1.0 - d / maxf(radius, 0.001), 0.0, 1.0)


## Lepopaikan riski ja sen suurin aiheuttaja. Palauttaa {risk 0..1, parts {tekijä: osuus}, source {kind, reason, species, nest_id}}.
static func rest_risk(ctx: Dictionary) -> Dictionary:
	var r: Dictionary = cfg()["rest"]
	var w: Dictionary = r["weights"]
	var pos: Vector3 = ctx["pos"]
	var parts := {"route": 0.0, "nest": 0.0, "lure": 0.0, "light": 0.0, "noise": 0.0, "roamer": 0.0, "abandoned": 0.0}
	var src := {"route": {}, "nest": {}, "lure": {}, "light": {}, "noise": {}, "roamer": {}, "abandoned": {}}
	for rt in ctx["routes"]:
		if not bool(rt["active"]):
			continue
		var c := _near(_seg_dist(pos, rt["from"], rt["to"]), float(r["route_radius"]))
		if c > parts["route"]:
			parts["route"] = c
			src["route"] = {"reason": str(rt["reason"]), "species": rt["species"], "nest_id": rt["nest_id"]}
	var predator_nest := {}
	var predator_d := INF
	for n in ctx["nests"]:
		if not bool(n["active"]):
			continue
		var d := (n["pos"] as Vector3).distance_to(pos)
		var c2 := _near(d, float(r["nest_radius"]))
		if c2 > parts["nest"]:
			parts["nest"] = c2
			src["nest"] = {"reason": "hunting", "species": n["species"], "nest_id": n["nest_id"]}
		if not (Ecology.species(str(n["species"])).get("prey", []) as Array).is_empty() and d < predator_d:
			predator_d = d
			predator_nest = {"reason": "hunting", "species": n["species"], "nest_id": n["nest_id"]}
	# raadot ja veri houkuttelevat raadonsyöjiä (ruhoa syövät lajit)
	var corpses := 0
	for c3 in ctx["corpses"]:
		if (c3 as Vector3).distance_to(pos) <= float(r["lure_radius"]):
			corpses += 1
	if corpses > 0:
		var blood := 1.0 + (0.6 if float(ctx["noise_age"]) < float(r["noise_window_s"]) else 0.0)
		parts["lure"] = clampf(float(corpses) * 0.4 * blood, 0.0, 1.0)
		var best := {}
		var best_d := INF
		for n in ctx["nests"]:
			if not bool(n["active"]):
				continue
			if "corpse" in (Ecology.species(str(n["species"])).get("diet", []) as Array):
				var d2 := (n["pos"] as Vector3).distance_to(pos)
				if d2 < best_d:
					best_d = d2
					best = {"reason": "scavenging", "species": n["species"], "nest_id": n["nest_id"]}
		if best.is_empty():
			parts["lure"] = 0.0
		else:
			src["lure"] = best
	for lp in ctx["lights"]:
		var c4 := _near((lp as Vector3).distance_to(pos), float(r["light_radius"]))
		parts["light"] = maxf(parts["light"], c4)
	if not predator_nest.is_empty():
		src["light"] = predator_nest
		src["noise"] = predator_nest
	# hylätty pesä on riskialtis lepopaikka: sen uudeksi asukkaaksi voi ilmestyä läheinen laji
	for ap in ctx.get("abandoned", []):
		var ca := _near((ap as Vector3).distance_to(pos), float(r["abandoned_radius"]))
		if ca > parts["abandoned"]:
			parts["abandoned"] = ca
			if not predator_nest.is_empty():
				src["abandoned"] = {"reason": "scavenging", "species": predator_nest["species"], "nest_id": predator_nest["nest_id"]}
	var age := float(ctx["noise_age"])
	if age < float(r["noise_window_s"]):
		parts["noise"] = (1.0 - age / float(r["noise_window_s"])) * _near((ctx["noise_pos"] as Vector3).distance_to(pos), float(r["noise_radius"]))
	for rm in ctx["roamers"]:
		if str(rm["reason"]) in ["hunting", "patrol", "scavenging", "raid"]:
			var c5 := _near((rm["pos"] as Vector3).distance_to(pos), float(r["roamer_radius"]))
			if c5 > parts["roamer"]:
				parts["roamer"] = c5
				src["roamer"] = {"reason": str(rm["reason"]), "species": rm["species"], "nest_id": ""}
	if predator_nest.is_empty():
		parts["light"] = 0.0
		parts["noise"] = 0.0   # kukaan petomainen ei ole kuulemassa tai näkemässä
	var keep := 1.0
	var top := ""
	var top_v := 0.0
	for k in parts:
		var v: float = float(parts[k]) * float(w[k])
		keep *= 1.0 - v
		if v > top_v and not (src[k] as Dictionary).is_empty():
			top_v = v
			top = k
	return {"risk": 1.0 - keep, "parts": parts, "source": (src[top] if top != "" else {}), "kind": top}


## Epämääräinen vihje (ei lukua): kynnykset datassa; arvioon lisätään pieni kohina, jotta vihje ei paljasta tarkkaa arvoa.
static func hint_text(risk: float, noise: float = 0.0) -> String:
	var perceived := risk + noise
	for lv in cfg()["rest"]["hint_levels"]:
		if perceived <= float(lv["max_risk"]):
			return str(lv["text"])
	return str(cfg()["rest"]["hint_levels"][-1]["text"])


## Kuinka monta sekuntia ennen yllätystä vihje kuuluu (valppaus kasvaa selvityillä levoilla).
static func cue_seconds(vigilance_level: int) -> float:
	var r: Dictionary = cfg()["rest"]
	return float(r["cue_s"]) + float(r["cue_s_per_vigilance"]) * float(vigilance_level)


static func vigilance_level(rests_survived: float) -> int:
	return clampi(int(floor(rests_survived / float(cfg()["rest"]["vigilance"]["per_level"]))), 0, 10)


## Herääkö lepääjä jo vihjeeseen (ennen hyökkäystä)? Todennäköisyys kasvaa valppauden mukana.
static func wakes_on_cue(vigilance_level_value: int, roll: float) -> bool:
	return roll < clampf(0.2 + 0.08 * float(vigilance_level_value), 0.0, 0.95)


# --- Takaa-ajo ----------------------------------------------------------------------------------------------

## Takaa-ajajan sitkeys ja reviirin raja lajista ja läsnäolon syystä (ei pelaajan staminasta).
static func chase_params(monster_id: String, reason: String) -> Dictionary:
	var c: Dictionary = cfg()["chase"]
	var rs: Dictionary = c["reasons"].get(reason, {"tenacity": 1.0, "leash": 0})
	var sp := float(c["species_tenacity"].get(monster_id, c["tenacity_default"]))
	return {"tenacity": sp * float(rs["tenacity"]), "leash": float(rs["leash"])}


static var _ref_cycle := 0.0


## Hyökkäyksen kierto (ennakko + isku + toipuminen) sekunteina lajin tiedoista.
static func attack_cycle(def: Dictionary, telegraph_mult: float = 1.0) -> float:
	return float(def["telegraph_time"]) * telegraph_mult + float(def["strike_time"]) + float(def["recover_time"])


## Kaikkien lajien keskimääräinen hyökkäyskierto (uhka-arvion vertailukohta).
static func reference_cycle() -> float:
	if _ref_cycle <= 0.0:
		var sum := 0.0
		var n := 0
		for id in DataDB.monsters:
			var d: Dictionary = DataDB.monsters[id]
			if d.has("telegraph_time") and d.has("strike_time") and d.has("recover_time"):
				sum += attack_cycle(d)
				n += 1
		_ref_cycle = sum / float(n) if n > 0 else 1.4
	return _ref_cycle


## Uhka-arvion kerroin lyöntinopeudesta: keskiarvoa nopeampi hyökkäys (lyhyt kierto) kasvattaa arviota, hitaampi pienentää.
static func attack_speed_factor(cycle: float) -> float:
	var t: Dictionary = cfg()["threat"]
	var f := pow(reference_cycle() / maxf(cycle, 0.1), float(t["speed_exponent"]))
	return clampf(f, float(t["speed_factor_min"]), float(t["speed_factor_max"]))


## Uhka-arvio Arviointia varten: vastuksen vahvuus suhteessa pelaajaan.
static func threat_label(ratio: float) -> String:
	var t: Dictionary = cfg()["threat"]
	if ratio >= float(t["overwhelming_ratio"]):
		return "overwhelming"
	if ratio >= float(t["dangerous_ratio"]):
		return "dangerous"
	if ratio >= float(t["even_ratio"]):
		return "evenly matched"
	return "weaker"


## XP-booster tappavan vastustajan vaikeustason mukaan.
static func kill_xp_mult(label: String) -> float:
	var boost: Dictionary = cfg()["threat"].get("kill_xp", {})
	return float(boost.get(label, 1.0))


## Harvinaisuus- ja vaikeusbonukset lasketaan perusarvosta, eivät kertoimina.
## Esimerkki: 100 pohja-XP, 5x harvinaisuus ja 5x vaikeus -> 100 + 400 + 400 = 900.
static func additive_kill_xp(base: float, rare_mult: float, threat_label: String) -> float:
	var rare_extra := base * maxf(rare_mult - 1.0, 0.0)
	var threat_extra := base * maxf(kill_xp_mult(threat_label) - 1.0, 0.0)
	return base + rare_extra + threat_extra


# --- Aistit luolan fysiikan mukaan ------------------------------------------------------------------------------

## Ilmavirran suunta (xz, yksikkövektori tai nolla) pisteessä: kehittäjän ohitus, muuten lähimmän tilan ilmavirta (spaces.json -> senses.airflow).
static func wind_at(pos: Vector3) -> Vector2:
	if GameState.wind_override != Vector2.ZERO:
		return GameState.wind_override.normalized()
	if GameState.world == null:
		return Vector2.ZERO
	var def := DataDB.region_def(GameState.world.current_region)
	if not def.has("spaces"):
		return Vector2.ZERO
	var best := Vector2.ZERO
	var best_d := INF
	for k in def["spaces"]:
		var sp: Dictionary = def["spaces"][k]
		var h: Array = sp["hall"]
		var d := Vector2(pos.x - float(h[0]), pos.z - float(h[2])).length()
		if d < best_d:
			best_d = d
			best = Vector2(float(sp["senses"]["airflow"][0]), float(sp["senses"]["airflow"][1]))
	return best.normalized() if best != Vector2.ZERO else Vector2.ZERO


## Hajun kantaman kerroin: ilmavirta kantaa hajun pelaajalta saalistajalle (myötätuuli) tai pois (vastatuuli, hiipiminen vastatuuleen auttaa).
static func scent_factor(wind: Vector2, from_player_to_enemy: Vector2) -> float:
	if wind == Vector2.ZERO or from_player_to_enemy == Vector2.ZERO:
		return 1.0
	return clampf(1.0 + float(cfg()["hunt"]["wind_scent_gain"]) * wind.normalized().dot(from_player_to_enemy.normalized()), 0.3, 1.6)
