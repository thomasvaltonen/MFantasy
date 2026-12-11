class_name VillageWatch
extends Node
## Kylän silmät (käyttäjän linja): huppupäistä ja kaukana olevaa pidetään kulkijana; läheltä, juosten, hiipien tai ilman huppua goblin tunnistetaan.
## Tunnistus vaatii hetken katsomista (näkyvä epäily); sen jälkeen asukkaat huutavat ja pakenevat koteihinsa ja vartijat yrittävät tappaa.
## Luvut balance.json `world.village`.

var region: Region
var alarmed := false
var doubt := 0.0               ## 0..1: joku katsoo ja miettii
var _calm_t := 0.0
var _t := 0.0
var _doubt_said := false
var mind: TribeMind            ## kylän muisti: valppaus säilyy ja laskee hitaasti (sama järjestelmä kuin heimopesillä)
var _fallen: Dictionary = {}   ## kaatunut vartija (tunnus) -> hetki
var _save_t := 0.0


func _ready() -> void:
	add_to_group("village_watch")
	var now := _now()
	mind = TribeMind.new(cfg()["mind"], "rounds", now)
	var saved: Dictionary = GameState.world.region(region.id).get("village", {})
	if not saved.is_empty():
		mind.restore(saved.get("mind", {}))
		_fallen = (saved.get("fallen", {}) as Dictionary).duplicate()
		mind.check_missing(now)
		mind.tick(now)
	_replace_guards(now)
	Events.enemy_died.connect(_on_died)
	_save()


func _now() -> float:
	return GameState.world.game_hours if GameState.world != null else 0.0


func _save() -> void:
	if GameState.world != null:
		GameState.world.region(region.id)["village"] = {"mind": mind.serialize(), "fallen": _fallen.duplicate()}


## Kaatunut vartija on kylälle iso asia: joku näkee tyhjän portin pian.
func _on_died(e: Node) -> void:
	var g := e as Enemy
	if g == null or g.monster_id != "village_guard" or not g.has_meta("sentinel_id") or g.region_id != region.id:
		return
	var gid := str(g.get_meta("sentinel_id"))
	var now := _now()
	_fallen[gid] = now
	mind.member_died(gid, g.global_position, now, true)
	mind.body_found(gid, g.global_position, now)
	_save()


## Aikanaan kaupungista tulee uusi vartija kaatuneen tilalle (ei silmien edessä: vain alueelle palatessa).
func _replace_guards(now: float) -> void:
	var st: Dictionary = GameState.world.region(region.id)
	var dead: Array = st.get("sentinels_dead", [])
	for gid in _fallen.keys():
		if now - float(_fallen[gid]) >= float(cfg()["guard_return_h"]):
			dead.erase(gid)
			_fallen.erase(gid)
			mind.dead.erase(gid)
	st["sentinels_dead"] = dead


## Valpas kylä tuntee muukalaiset: etäisyydet kasvavat ja tunnistus nopeutuu.
func wariness() -> float:
	return mind.alert if mind != null else 0.0


func cfg() -> Dictionary:
	return DataDB.balance["world"]["village"]


func hooded() -> bool:
	return GameState.run != null and bool(GameState.run.flags.get("hooded", false))


func watchers() -> Array:
	var out: Array = get_tree().get_nodes_in_group("villagers").filter(func(v: Node) -> bool: return not (v as Villager).is_inside() and not (v as Villager).unafraid)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e.monster_id == "village_guard" and not e.is_dead:
			out.append(e)
	return out


## Huppu kätkee vain pienen ja keskikokoisen muodon (käyttäjän päätös); isompi tunnistetaan kuin paljain päin.
func hood_hides(player: Player) -> bool:
	return player._form_scale() <= float(cfg()["hood_max_size"])


## Kuinka kaukaa tämä pelaaja tällä hetkellä tunnistetaan.
func recognise_range(player: Player) -> float:
	var c := cfg()
	var r := float(c["bare_m"])
	if hooded() and hood_hides(player):
		r = float(c["hood_close_m"])
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		if Quests.rank(GameState.world) >= int(c.get("trusted_rank", 2)):
			pass   # tunnettu seikkailija: huppupäisen juoksu ja hiipiminen eivät herätä epäilyksiä
		elif speed > float(DataDB.balance["player"]["walk_speed"]) + 0.5:
			r = float(c["hood_run_m"])
		elif player.sneaking:
			r = float(c["hood_sneak_m"])   # hiipivä huppupää herättää epäilyksiä
	if GameState.world != null and Ecology.is_night(Ecology.hour_of(GameState.world.play_seconds)):
		r *= float(c["night_mult"])
	return r * (1.0 + wariness() * float(c["wary_range_mult"]))


func _sees(w: Node3D, player: Player, reach: float) -> bool:
	var to := player.global_position - w.global_position
	if to.length() > reach or absf(to.y) > 4.0:
		return false
	var face: Vector3 = (w as Villager).facing_dir() if w is Villager else (w as Enemy).forward()
	if to.length() > 2.5 and face.dot(Vector3(to.x, 0, to.z).normalized()) < -0.25:
		return false   # selän takana
	var q := PhysicsRayQueryParameters3D.create(w.global_position + Vector3(0, 1.5, 0), player.global_position + Vector3(0, 0.6, 0), 1)
	var hit := w.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).distance_to(player.global_position) < 0.8


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < 0.2:
		return
	var dt := _t
	_t = 0.0
	mind.tick(_now())
	if GameState.run != null:
		GameState.run.flags["village_wary"] = alarmed or mind.is_wary()   # valpas kylä ei käy kauppaa
	_save_t += dt
	if _save_t >= 2.0:
		_save_t = 0.0
		_save()
	var player := region.player
	if player == null or player.vitals.hp <= 0.0 or GameState.ghost_mode:
		return
	var reach := recognise_range(player)
	var who: Node3D = null
	for w in watchers():
		if w is Enemy and ((w as Enemy).provoked or (w as Enemy).state == Enemy.S.CHASE):
			if not alarmed:
				raise_alarm(w)
			who = w
			break
		if _sees(w, player, reach):
			who = w
			break
	if alarmed:
		_calm_t = 0.0 if who != null or _sees_any(player, float(cfg()["bare_m"])) else _calm_t + dt
		if _calm_t >= float(cfg()["calm_s"]):
			_end_alarm()
		return
	if who == null:
		doubt = maxf(0.0, doubt - dt / float(cfg()["recognise_s"]))
		_doubt_said = _doubt_said and doubt > 0.0
		return
	doubt = minf(1.0, doubt + dt * trust_mult() / (float(cfg()["recognise_s"]) * (1.0 - 0.5 * wariness())))
	if who is Villager:
		(who as Villager).look_at_player(player.global_position)
	if doubt > 0.35 and not _doubt_said:
		_doubt_said = true
		Events.message.emit("[Someone is staring at you]", "warn")
	if doubt >= 1.0:
		raise_alarm(who)


## Kylän maine (V3): tunnettu kulkija herättää epäilyksiä hitaammin (balance `world.village.trust_mult`, porras -> kerroin).
func trust_mult() -> float:
	if GameState.world == null:
		return 1.0
	var tm: Array = cfg().get("trust_mult", [1.0])
	var m := float(tm[mini(Quests.rank(GameState.world), tm.size() - 1)])
	if float((GameState.world.flags.get("story", {}) as Dictionary).get("vouched", 0.0)) >= 1.0:
		m *= float(cfg().get("vouched_mult", 1.0))   # joku luotettu on puhunut puolesta
	if Ecology.is_night(Ecology.hour_of(GameState.world.play_seconds)) and Quests.rank(GameState.world) < 2:
		m *= float(cfg().get("night_stranger_mult", 1.0))   # V6: portti on yöllä kiinni vierailta; tuntematon kulkija pimeällä herättää epäilyksiä nopeammin
	var feud := str(int(float((GameState.world.flags.get("story", {}) as Dictionary).get("feud_end", 0.0))))
	return m * float((cfg().get("feud_mult", {}) as Dictionary).get(feud, 1.0))   # V4: leirin puolelle asettunut tunnetaan kylässä


func _sees_any(player: Player, reach: float) -> bool:
	return watchers().any(func(w: Node3D) -> bool: return _sees(w, player, reach))


func raise_alarm(who: Node3D) -> void:
	alarmed = true
	doubt = 1.0
	_calm_t = 0.0
	if mind != null:
		mind.culprit_seen(who.global_position, _now())
		_save()
	Sfx.play_at("telegraph", who.global_position, 8.0, 0.0, 1.3)
	Events.message.emit("[A cry: \"Goblin!\" The guards are coming]", "warn")
	for v in get_tree().get_nodes_in_group("villagers"):
		if not (v as Villager).unafraid:
			(v as Villager).flee_home()
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e.monster_id == "village_guard" and not e.is_dead:
			e.provoked = true
			e.post = Vector3.INF
			e.alarmed()


func _end_alarm() -> void:
	alarmed = false
	doubt = 0.0
	_doubt_said = false
	for v in get_tree().get_nodes_in_group("villagers"):
		(v as Villager).calm_down()
		(v as Villager).wary = mind != null and mind.is_wary()
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e.monster_id == "village_guard" and not e.is_dead:
			e.provoked = false
