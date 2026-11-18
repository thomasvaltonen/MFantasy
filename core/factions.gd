class_name Factions
extends RefCounted
## Ryhmittymät: lajien jäsenyys, ryhmittymien väliset suhteet, pelaajan maine ja asenne. Ei solmuriippuvuuksia.
## Maine (-100..100) on WorldStatessa, ja uusi goblin perii osan siitä.


static func cfg() -> Dictionary:
	return DataDB.factions


static func ids() -> Array:
	return (cfg()["factions"] as Dictionary).keys()


## Lajin ryhmittymä ("" jos ei kuulu mihinkään).
static func of(species_id: String) -> String:
	for fid in cfg()["factions"]:
		if species_id in cfg()["factions"][fid]["species"]:
			return str(fid)
	return ""


## Ryhmittymien välinen suhde (-100..100). Sama ryhmittymä = 100.
static func relation(a: String, b: String) -> float:
	if a == "" or b == "" or a == b:
		return 100.0 if a == b and a != "" else 0.0
	for r in cfg()["relations"]:
		if (r["a"] == a and r["b"] == b) or (r["a"] == b and r["b"] == a):
			return float(r["score"])
	return 0.0


static func relation_kind(a: String, b: String) -> String:
	for r in cfg()["relations"]:
		if (r["a"] == a and r["b"] == b) or (r["a"] == b and r["b"] == a):
			return str(r["kind"])
	return "välinpitämätön"


static func at_war(a: String, b: String) -> bool:
	return relation(a, b) <= float(cfg()["thresholds"]["hostile"])


## Pelaajan maine ryhmittymän silmissä: tallennettu maine + muodon vaikutus.
static func reputation(world: WorldState, fid: String, form_id: String = "") -> float:
	if world == null or fid == "":
		return 0.0
	var base := float(world.reputation.get(fid, 0.0))
	return clampf(base + form_affinity(fid, form_id), -100.0, 100.0)


## Muoto vaikuttaa lähtökohtaan: heimo pitää goblineista, verkkojen väki ei.
static func form_affinity(fid: String, form_id: String) -> float:
	if form_id == "" or not DataDB.forms.has(form_id):
		return 0.0
	var a := float(cfg()["factions"][fid].get("form_affinity", 0.0))
	var tier := int(DataDB.forms[form_id]["tier"])
	return a * (1.0 if tier <= 1 else (0.5 if tier == 2 else 0.2))  # myöhäiset muodot ovat vähemmän "kaltaisia"


static func change(world: WorldState, fid: String, delta: float) -> void:
	if world == null or fid == "":
		return
	world.reputation[fid] = clampf(float(world.reputation.get(fid, 0.0)) + delta, -100.0, 100.0)


## "allied" | "friendly" | "neutral" | "hostile"
static func attitude(rep: float) -> String:
	var t: Dictionary = cfg()["thresholds"]
	if rep >= float(t["allied"]):
		return "allied"
	if rep >= float(t["friendly"]):
		return "friendly"
	if rep <= float(t["hostile"]):
		return "hostile"
	return "neutral"


## Pelaajan teko vaikuttaa maineeseen: jäsenen tappo laskee oman ryhmittymän ja nostaa vihollisten mainetta.
static func on_member_killed(world: WorldState, species_id: String) -> void:
	var fid := of(species_id)
	if fid == "":
		return
	change(world, fid, -6.0)
	for other in ids():
		if other != fid and at_war(fid, str(other)):
			change(world, str(other), 2.0)


static func on_nest_destroyed(world: WorldState, species_id: String) -> void:
	var fid := of(species_id)
	if fid == "":
		return
	change(world, fid, -20.0)
	for other in ids():
		if other != fid and at_war(fid, str(other)):
			change(world, str(other), 6.0)


## Uusi goblin perii osan maineesta.
static func carry_over(world: WorldState) -> void:
	var k := float(cfg()["carry_on_death"])
	for fid in world.reputation.keys():
		world.reputation[fid] = float(world.reputation[fid]) * k


## Ryhmittymien omat toimet ilman pelaajaa: sotivat ryhmittymät ryöstävät toistensa pesiä alueella (yksi pelitunti).
## Vahvempi vie heikommalta; pesän populaatio ei laske alle lattian ryöstöllä.
static func raid_hour(nests: Array) -> void:
	var rcfg: Dictionary = cfg()["raid"]
	var strength := {}
	for n in nests:
		if bool(n["destroyed"]) or str(n.get("status", "")) == "abandoned":
			continue
		var fid := of(str(n["species"]))
		if fid != "":
			strength[fid] = float(strength.get(fid, 0.0)) + float(n["pop"])
	for a in strength:
		for b in strength:
			if a >= b or not at_war(str(a), str(b)):
				continue
			var sa: float = strength[a]
			var sb: float = strength[b]
			var diff := sa - sb
			if absf(diff) < 1.0:
				continue
			var winner := str(a) if diff > 0.0 else str(b)
			var loser := str(b) if diff > 0.0 else str(a)
			var loss := float(rcfg["rate"]) * absf(diff)
			for n in nests:
				if of(str(n["species"])) == loser and not bool(n["destroyed"]):
					n["pop"] = maxf(float(rcfg["floor"]), float(n["pop"]) - loss)
			for n in nests:
				if of(str(n["species"])) == winner and not bool(n["destroyed"]):
					n["pop"] = minf(float(n["cap"]), float(n["pop"]) + loss * 0.3)
