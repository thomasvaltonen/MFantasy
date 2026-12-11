class_name TribeMind
extends RefCounted
## Heimopesän muisti ja valppaus (docs/plans/ecology/suunnitelma_heimoreaktiot.md). Puhdas logiikka ilman solmuja: ajat pelitunteina.
## Pesä ei tiedä, kuka on syyllinen: se tietää vain, mitä on löytänyt tai huomannut puuttuvan, ja mistä.
## Tila tallennetaan aluetilaan (`serialize`). Luvut data/tribes.json `mind`.

enum Phase { CALM, SUSPECT, ALARM, WARY }
const PHASE_NAMES := ["calm", "suspect", "alarm", "wary"]

var cfg: Dictionary
var notice := "rounds"              ## "rounds" | "gathering" | "tremor" | "messenger"
var alert := 0.0                    ## 0..1
var phase: int = Phase.CALM
var spot := Vector3.INF             ## viimeisin epäilyttävä paikka (etsinnät ja partiot suuntautuvat sinne)
var dead: Dictionary = {}           ## id -> {"pos": [x,y,z], "h": hetki, "known": bool, "body": bool}
var _alarm_until := -INF
var _checked_h := 0.0
var _clock := -INF


func _init(p_cfg: Dictionary, p_notice: String, now_h: float) -> void:
	cfg = p_cfg
	notice = p_notice
	_checked_h = now_h
	_clock = now_h


static func _v(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


## Kansalainen kuoli. `heavy`: raskas kaatuminen, joka kuuluu ja tuntuu kauas (huomataan heti vain tärinään perustuvassa pesässä).
## Palauttaa true, jos pesä huomasi jotain.
func member_died(id: String, pos: Vector3, now_h: float, heavy: bool) -> bool:
	dead[id] = {"pos": [pos.x, pos.y, pos.z], "h": now_h, "known": false, "body": true}
	if notice == "tremor" and heavy:
		spot = pos
		_raise(float(cfg["tremor_alert"]), now_h)
		return true
	return false


## Joku näki ruumiin (tai viesti ehti perille). Löydetty ruumis hälyttää selvästi enemmän kuin pelkkä katoaminen.
func body_found(id: String, pos: Vector3, now_h: float) -> bool:
	if not dead.has(id) or bool(dead[id]["known"]):
		return false
	dead[id]["known"] = true
	spot = pos
	_raise(float(cfg["body_alert"]), now_h)
	return true


## Kierros tai kokoontuminen: puuttuvat huomataan. Palauttaa huomattujen määrän.
func check_missing(now_h: float) -> int:
	var n := 0
	for id in dead:
		var d: Dictionary = dead[id]
		if not bool(d["known"]):
			d["known"] = true
			n += 1
			spot = _v(d["pos"])
	if n > 0:
		_raise(float(cfg["missing_alert"]) * n, now_h)
	return n


## Joku näki teon tai tavoitti tekijän paikalta.
func culprit_seen(pos: Vector3, now_h: float) -> void:
	spot = pos
	_raise(1.0, now_h)


## Something disturbed the den's silk or eggs: alertness rises by amount (a trip web is not yet a culprit, two in a row are).
func stir(pos: Vector3, amount: float, now_h: float) -> void:
	spot = pos
	_raise(amount, now_h)


func _raise(amount: float, now_h: float) -> void:
	alert = clampf(alert + amount, 0.0, 1.0)
	if alert >= float(cfg["alarm_at"]):
		phase = Phase.ALARM
		_alarm_until = now_h + float(cfg["alarm_hours"])
	elif phase == Phase.CALM:
		phase = Phase.SUSPECT


## Ajan kulku: määräajoin tehtävä tarkistus (kierros, kokoontuminen) ja valppauden hidas lasku.
func tick(now_h: float) -> void:
	var dt := maxf(0.0, now_h - _clock)
	_clock = now_h
	var every := float((cfg["check_hours"] as Dictionary).get(notice, 0.0))
	if every > 0.0 and now_h - _checked_h >= every:
		_checked_h = now_h
		check_missing(now_h)
	if phase == Phase.ALARM:
		if now_h >= _alarm_until:
			phase = Phase.WARY   # valpas jälkitila: ei heti ennalleen
		return
	alert = maxf(0.0, alert - float(cfg["calm_per_hour"]) * dt)
	if alert <= float(cfg["calm_below"]):
		phase = Phase.CALM
		spot = Vector3.INF


func is_wary() -> bool:
	return phase != Phase.CALM


func unknown_bodies() -> Array:
	return dead.keys().filter(func(id: String) -> bool: return not bool(dead[id]["known"]))


func serialize() -> Dictionary:
	return {"alert": alert, "phase": phase, "spot": [] if spot == Vector3.INF else [spot.x, spot.y, spot.z],
		"dead": dead.duplicate(true), "alarm_until": _fin(_alarm_until), "checked": _checked_h, "clock": _fin(_clock)}


## JSON kirjoittaa -INF:n muotoon -1e99999, jonka lukeminen tulostaa varoituksen jokaisesta heimosta; tallennetaan äärellisenä ja palautetaan.
static func _fin(x: float) -> float:
	return -1.0e9 if x <= -1.0e9 else x


static func _unfin(x: float) -> float:
	return -INF if x <= -1.0e9 else x


func restore(d: Dictionary) -> void:
	alert = float(d.get("alert", 0.0))
	phase = int(d.get("phase", Phase.CALM))
	var s: Array = d.get("spot", [])
	spot = _v(s) if s.size() == 3 else Vector3.INF
	dead = (d.get("dead", {}) as Dictionary).duplicate(true)
	_alarm_until = _unfin(float(d.get("alarm_until", -1.0e9)))
	_checked_h = float(d.get("checked", _checked_h))
	_clock = _unfin(float(d.get("clock", _clock)))

