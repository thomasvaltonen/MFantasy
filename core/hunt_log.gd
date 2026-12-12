class_name HuntLog
extends RefCounted
## Mittaus: kuinka moni vihollinen huomaa pelaajan, kuinka moni lähtee perään, kuinka pitkään takaa-ajo kestää ja miksi se päättyy.
## Päällä vain mittausajoissa (debug/runs/hunt_run.tscn); pelissä ei kirjaa mitään.

static var enabled := false
static var noticed: Dictionary = {}     # vihollisen id -> ensimmäinen huomioaika
static var chased: Dictionary = {}      # vihollisen id -> takaa-ajojen määrä
static var episodes: Array = []         # {id, species, reason (läsnäolon syy), start, dur, end}
static var _open: Dictionary = {}
static var move_s: Dictionary = {}     # tila -> liikkeessä (kohde yli 1,5 m päässä) oleva aika
static var spin_s: Dictionary = {}     # tila -> pyörimisaika (suuri kääntyminen, pieni siirtymä)
static var spin_causes: Dictionary = {}  # "tila / syy" -> sekunteja
static var unstuck_n := 0              # jumivalvonnan siirrot
static var diag := 0   # mittauksen jumidiagnostiikan laskuri
static var chase_s := 0.0     # takaa-ajon aika yhteensä (vihollisen aikaa, sekunteja)
static var stuck_s := 0.0     # josta aikaa, jolloin vihollinen seisoo tai on jumissa vaikka navigointiverkon reitti pelaajalle on olemassa


static var spin_by_enemy: Dictionary = {}   # vihollisen id -> {laji, pesä, syy, sekunnit, paikat}


static func spin_enemy(e: Node, cause: String) -> void:
	var k := e.get_instance_id()
	if not spin_by_enemy.has(k):
		spin_by_enemy[k] = {"species": str(e.get("monster_id")), "nest": str(e.get("nest_id")), "reason": str(e.get("presence_reason")), "s": 0.0, "causes": {}, "pos": Vector3.ZERO}
	var d: Dictionary = spin_by_enemy[k]
	d["s"] = float(d["s"]) + 1.0
	d["pos"] = (e as Node3D).global_position
	(d["causes"] as Dictionary)[cause] = int((d["causes"] as Dictionary).get(cause, 0)) + 1


static func reset() -> void:
	spin_by_enemy = {}
	noticed = {}
	chased = {}
	episodes = []
	_open = {}
	chase_s = 0.0
	stuck_s = 0.0
	move_s = {}
	spin_s = {}
	spin_causes = {}
	unstuck_n = 0


static func now() -> float:
	return float(Engine.get_physics_frames()) / float(Engine.physics_ticks_per_second)


static func on_notice(e: Node) -> void:
	if enabled and not noticed.has(e.get_instance_id()):
		noticed[e.get_instance_id()] = now()


static func chase_start(e: Node, species: String, reason: String) -> void:
	if not enabled or _open.has(e.get_instance_id()):
		return
	_open[e.get_instance_id()] = {"id": e.get_instance_id(), "species": species, "reason": reason, "start": now()}
	chased[e.get_instance_id()] = int(chased.get(e.get_instance_id(), 0)) + 1
	on_notice(e)


static func chase_end(e: Node, why: String) -> void:
	if not enabled or not _open.has(e.get_instance_id()):
		return
	var ep: Dictionary = _open[e.get_instance_id()]
	_open.erase(e.get_instance_id())
	ep["dur"] = now() - float(ep["start"])
	ep["end"] = why
	episodes.append(ep)


static func spin_tick(state_name: String, win: float, spinning: bool, cause: String) -> void:
	if not enabled:
		return
	move_s[state_name] = float(move_s.get(state_name, 0.0)) + win
	if spinning:
		spin_s[state_name] = float(spin_s.get(state_name, 0.0)) + win
		var k := "%s / %s" % [state_name, cause]
		spin_causes[k] = float(spin_causes.get(k, 0.0)) + win


static func chase_tick(delta: float, stuck: bool) -> void:
	if not enabled:
		return
	chase_s += delta
	if stuck:
		stuck_s += delta


static func summary() -> Dictionary:
	var ends := {}
	var durs: Array = []
	var by_reason := {}
	for ep in episodes:
		ends[ep["end"]] = int(ends.get(ep["end"], 0)) + 1
		durs.append(float(ep["dur"]))
		by_reason[ep["reason"]] = int(by_reason.get(ep["reason"], 0)) + 1
	durs.sort()
	return {
		"chase_s": chase_s, "stuck_s": stuck_s, "stuck_share": stuck_s / maxf(chase_s, 0.001),
		"noticed": noticed.size(), "chased": chased.size(), "episodes": episodes.size(), "ends": ends, "by_reason": by_reason,
		"dur_median": durs[durs.size() / 2] if not durs.is_empty() else 0.0,
		"dur_max": durs[-1] if not durs.is_empty() else 0.0,
	}
