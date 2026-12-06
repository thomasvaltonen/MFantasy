class_name DenBarrow
extends Nest
## Necromancerin pyhäkkö (7.12.2026, aiemmin hautakumpu): salin reunoilla nostopaikat (riimuobeliski tai pata, luita), keskellä riimuobeliski ja sitä kiertävä
## patarengas, ja salin laidalta laskeutuu ramppi kallion alle kammioon, jossa johtaja lepää sarkofagin ääressä. Ei savua, ei vuoteita: vain kylmä, vihertävä
## liekki. Jokaisella esineellä on tarkoitus (rituaali); irtonaisia koristekasoja ei ole.
##
## Kohtaaminen (käyttäjän linja 5.12.):
## - Lähellä (pelaaja salissa, `core_r`): koko kumpu herää, myös vartijat ja johtaja, ja ne puolustavat salia (eivät luovuta reviirirajalla).
## - Kauempana: pesä lähettää partion (kaksi tavallista asukasta) tutkimaan paikkaa; vartijat ja johtaja pysyvät paikoillaan.
## - Jos partiolainen kaatuu, kumpu on hetken hereillä (`roused`): seuraava huomio herättää koko kummun (partioita ei voi poimia loputtomiin yksitellen).
## - Johtajan eläessä kaatunut asukas nousee haudastaan (rajallinen määrä): hauta hehkuu ensin, ja hehkuvan haudan vieressä lyöminen tai sille astuminen estää nousun.

var den: Dictionary = {}
var _graves: Array = []        # [{node: Node3D, pos: Vector3 (maailma), light: OmniLight3D, rising: float (-1 = ei)}]
var _crypt_pos := Vector3.INF
var _crypt_taken: Array = []   # kammion esineet [xz kammion keskeltä, säde]: löytö ja kallot niiden ohi
var _roused_t := 0.0
var _patrol: Array = []        # tällä hetkellä tutkimassa olevat asukkaat
var _full := false             # koko kumpu hälytetty
var _calm_t := 0.0
var _raises_left := 0
var _grave_mat: StandardMaterial3D

const PATROL_SIZE := 2
const OUTER_R := 34.0          # tämän ulkopuolelta huomio ei liikuta pesää lainkaan
const ROUSED_S := 90.0
const RAISE_DELAY_S := 6.0     # kaatumisesta haudan hehkuun
const RAISE_TELE_S := 4.0      # hehkusta nousuun: aikaa estää
const RAISE_MAX := 4           # nousuja kumpua kohden (latauskerta)
const STOMP_R := 2.0


func _build_den() -> void:
	den = den_data
	_raises_left = RAISE_MAX
	_glow = _mat(Color(0.45, 0.85, 0.6), 0.8, 0.25)
	_glow_base = _glow.emission_energy_multiplier
	_grave_mat = _mat(Color(0.5, 1.0, 0.7), 0.6, 0.0)
	_grave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_grave_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_grave_mat.albedo_color = Color(0.3, 0.8, 0.45, 0.35)
	_grave_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mound = Node3D.new()
	add_child(_mound)
	var grng := RandomNumberGenerator.new()
	grng.seed = hash([nest_id, "barrow"])
	for g in den.get("graves", []):
		_build_grave(Vector2(float(g[0]), float(g[1])), float(g[2]), grng)
	_build_altar(grng)
	_build_mouth(grng)
	_build_crypt(grng)
	if abandoned:
		_go_cold()
	Events.enemy_died.connect(_on_enemy_died)
	Events.attacked.connect(_on_player_attacked)


## Hauta: hautakivi pään puolella (salin seinää vasten), matala multakumpu ja luita; osassa avattu arkku (joku on jo noussut).
func _build_grave(xz: Vector2, ang: float, grng: RandomNumberGenerator) -> void:
	xz = _clear_of_wall(xz)
	if xz.x == INF:
		return
	var base := _floor_local(xz.x, xz.y)
	var node := Node3D.new()
	node.position = base
	node.rotation.y = -ang + PI * 0.5   # hautakivi seinän puolella, kumpu salin keskustaa kohti
	_mound.add_child(node)
	var stone: Node3D
	if _graves.size() % 2 == 0:
		stone = PropKit.make("necro_obelisk", grng, grng.randf_range(1.5, 2.0), "height")   # nostopaikan riimuobeliski seinän puolella
		stone.rotation.y = PI + grng.randf_range(-0.2, 0.2)
	else:
		stone = _cauldron(grng, 0.95)   # nostopaikan pata: kylmä liekki sytytetään nousun aikana
		stone.rotation.y = grng.randf() * TAU
	node.add_child(stone)
	stone.position = Vector3(0, 0, 0.9)
	settle_part(stone)
	var glow: Array = stone.find_children("*", "MeshInstance3D", true, false)   # nousun hehku hautakiven päälle (overlay)
	var inner := Vector2(xz.x - global_position.x, xz.y - global_position.z).length() < 4.5   # sisäkehän paikan arkku osoittaisi keskiobeliskiin
	if not inner and grng.randf() < 0.35:
		var cof := PropKit.make("coffin", grng, 1.7, "width")   # avattu hauta: joku on jo noussut
		node.add_child(cof)
		cof.position = Vector3(grng.randf_range(-0.9, 0.9), 0.0, -1.6)
		cof.rotation.y = grng.randf_range(-0.6, 0.6) + PI * 0.5
		if ground.is_valid() and not Placement.settle_node(cof, ground, 1.0, 0.3, true):
			cof.queue_free()
	for k in 2:
		var bn := PropKit.make("bone", grng, grng.randf_range(0.35, 0.6), "width")
		node.add_child(bn)
		bn.position = Vector3(grng.randf_range(-0.9, 0.9), 0.03, grng.randf_range(-1.6, -0.5))   # hautakiven edessä: kiven törmäyslaatikko ei peitä luuta
		bn.rotation.y = grng.randf() * TAU
		var reg: Object = ground.get_object() if ground.is_valid() else null
		if ground.is_valid() and (not Placement.settle_node(bn, ground, 1.0, 0.15, true) or (reg != null and reg.has_method("_flat_spot") and not reg.call("_flat_spot", bn.global_position, 0.3, 0.06))):
			bn.queue_free()   # luu vain tasaiselle kohdalle: rinteessä se uppoaa toisesta päästään
	var l := OmniLight3D.new()   # haudan oma valo: sammunut, syttyy vihreäksi nousun alkaessa
	l.light_color = Color(0.45, 1.0, 0.6)
	l.light_energy = 0.0
	l.omni_range = 4.0
	l.shadow_enabled = false
	l.position = Vector3(0, 0.6, -0.4)
	node.add_child(l)
	_graves.append({"node": node, "glow": glow, "light": l, "rising": -1.0})


## Hauta ei saa olla seinän tai matalan katon alla: siirretään salin keskustaa kohti, kunnes metrin korkeudella on tilaa (enintään 2,4 m).
func _clear_of_wall(xz: Vector2) -> Vector2:
	var reg: Object = ground.get_object() if ground.is_valid() else null
	if reg == null or not ("cave" in reg) or reg.get("cave") == null:
		return xz
	var sdf: CaveSdf = (reg.get("cave") as CaveWorld).sdf
	var c := Vector2(global_position.x, global_position.z)
	var dir := (c - xz).normalized()
	for k in 7:
		var p := xz + dir * 0.4 * float(k)
		var g: Vector3 = ground.call(p.x, p.y)
		if g.y == -INF:
			continue
		if sdf.air(g + Vector3(0, 1.0, 0)) < -0.55 and sdf.air(g + Vector3(0, 1.8, 0)) < -0.4:
			return p
	return Vector2(INF, INF)


## Pyhäkön sydän: riimuobeliski keskellä, sitä kiertää neljä pataa (kaksi niistä valaisee salin) ja niiden välissä uhriluukasat.
func _build_altar(grng: RandomNumberGenerator) -> void:
	var ob := PropKit.make("necro_obelisk", grng, 2.8, "height")
	_put(_mound, ob, 0.0, 0.0)
	ob.rotation.y = grng.randf() * TAU
	for k in 4:
		var a := PI * 0.25 + PI * 0.5 * float(k)
		var cp := _flat_along(Vector3.ZERO, Vector3(cos(a), 0, sin(a)), 2.3, 0.6)
		if cp.x == INF:
			continue
		var cd := _cauldron(grng, 1.0)
		_put(_decor, cd, cp.x, cp.z)
		if k % 2 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(0.55, 0.95, 0.7)
			l.light_energy = 0.7
			l.omni_range = 7.0
			l.shadow_enabled = false
			l.position = cd.position + Vector3(0, 1.1, 0)
			l.add_to_group("light_sources")
			add_child(l)
			if _fire == null:
				_fire = l   # varoitusvihje välkyttää tätä
		var ba := a + PI * 0.25
		var bp := _flat_along(Vector3.ZERO, Vector3(cos(ba), 0, sin(ba)), 2.2, 0.6)
		if bp.x != INF:
			var bpile := PropKit.make("bone_pile", grng, 1.0, "width")   # uhrin jäänteet patojen välissä
			_put(_decor, bpile, bp.x, bp.z)
			bpile.rotation.y = grng.randf() * TAU


## Pata ja sen kylmä liekki (vihreä, ei lämpöä): pyhäkön rituaaliesine, ei koriste.
func _cauldron(grng: RandomNumberGenerator, h: float) -> Node3D:
	var c := PropKit.make("necro_cauldron", grng, h, "height")
	var fl := PropKit.make("flame", grng, h * 0.55, "height", Vector3.ONE, _glow)
	c.add_child(fl)
	fl.position = Vector3(0, h * 0.6, 0)
	return c


## Rampin suu: kaksi riimuobeliskia kertoo, että alas mennään johonkin tärkeään.
func _build_mouth(grng: RandomNumberGenerator) -> void:
	var m: Array = den.get("mouth", [])
	if m.size() < 2:
		return
	var mouth := to_local(Vector3(float(m[0]), global_position.y, float(m[1])))
	var inward := (Vector3.ZERO - mouth)
	inward.y = 0.0
	inward = inward.normalized()
	var side := Vector3(-inward.z, 0, inward.x)
	for s: float in [-1.0, 1.0]:
		var p := _flat_along(mouth + side * 2.3 * s, inward, 1.6, 0.7)
		if p.x == INF:
			continue
		var col := PropKit.make("necro_obelisk", grng, 2.6, "height")   # riimuobeliskit kertovat, että alas mennään pyhäkön sydämeen
		_put(_decor, col, p.x, p.z)


## Ensimmäinen tasainen kohta suunnassa `dir` (rampin suu viettää: pylväs ei saa leijua eikä upota). Paikallinen koordinaatisto; INF jos ei löydy.
func _flat_along(start: Vector3, dir: Vector3, from: float, r: float) -> Vector3:
	var reg: Object = ground.get_object() if ground.is_valid() else null
	for k in 8:
		var p := start + dir * (from + 0.5 * float(k))
		var wp := to_global(p)
		var g: Vector3 = ground.call(wp.x, wp.z) if ground.is_valid() else wp
		if g.y == -INF:
			continue
		if reg == null or not reg.has_method("_flat_spot") or reg.call("_flat_spot", g, r, 0.15):
			return p
	return Vector3(INF, 0, 0)


## Hautakammio kallion alla: sarkofagi, patsaat, luukasat ja lyhdyt. Johtajan paikka.
func _build_crypt(grng: RandomNumberGenerator) -> void:
	var c: Array = den.get("crypt", [])
	if c.size() < 3 or not ground.is_valid():
		return
	var cx := float(c[0])
	var cz := float(c[2])
	var g: Vector3 = ground.call(cx, cz)
	var cy := float(c[1])
	# lattia kammiosta (ground-kutsu katsoo pesän kerroksen kautta; kammio on alempana, joten haetaan alueen omalla kyselyllä)
	var reg: Object = ground.get_object()
	if reg != null and reg.has_method("floor_near"):
		g = reg.call("floor_near", cx, cz, cy + 2.0)
	if g.y == -INF or absf(g.y - cy) > 2.0:
		g = Vector3(cx, cy, cz)
	_crypt_pos = g
	var holder := Node3D.new()
	add_child(holder)
	holder.global_position = g
	var r := float(den.get("crypt_r", 4.0))
	var parts := [["sarcophagus", 2.4, "width", Vector2(0.0, -r * 0.45)], ["necro_obelisk", 2.0, "height", Vector2(-r * 0.55, -r * 0.4)],
		["necro_obelisk", 2.0, "height", Vector2(r * 0.55, -r * 0.4)], ["necro_cauldron", 1.0, "height", Vector2(-r * 0.6, r * 0.2)],
		["necro_cauldron", 1.0, "height", Vector2(r * 0.65, r * 0.1)], ["bone_pile", 1.2, "width", Vector2(-r * 0.15, r * 0.5)]]
	var mouth: Array = den.get("ramp", [])
	var face := 0.0
	if mouth.size() > 0:
		var last: Array = mouth[mouth.size() - 1]
		face = atan2(float(last[0]) - cx, float(last[2]) - cz)   # kammion "etuosa" rampin puolella; sarkofagi takaseinällä
	var taken: Array = []   # [paikka xz, säde]: kallo ei osu sarkofagiin
	for p in parts:
		var o0: Vector2 = (p[3] as Vector2).rotated(-face)
		var rad := float(p[1]) * 0.5
		var o := Vector2(INF, INF)
		for f: float in [1.0, 0.85, 0.7, 0.55, 0.4, 0.25, 0.1, 0.0]:   # kammion lattia on kuppi: haetaan tasaisin kohta seinältä keskustaa kohti
			var g2 := _crypt_floor(g.x + o0.x * f, g.z + o0.y * f)
			if g2.y != -INF and (reg == null or not reg.has_method("_flat_spot") or reg.call("_flat_spot", g2, rad, 0.12)):
				o = o0 * f
				break
		if o.x == INF:
			if str(p[0]) != "sarcophagus":
				continue   # koriste jää pois, ei leiju
			var best := INF   # sarkofagi on pakollinen: tasaisin ehdokas kammion takaosasta keskustaan
			for f: float in [1.0, 0.8, 0.6, 0.4, 0.2, 0.0]:
				var hs := Placement.heights(Callable(self, "_crypt_floor"), g.x + o0.x * f, g.z + o0.y * f, rad)
				var sp := Placement.spread(hs)
				if sp < best:
					best = sp
					o = o0 * f
		var n := _cauldron(grng, float(p[1])) if str(p[0]) == "necro_cauldron" else PropKit.make(str(p[0]), grng, float(p[1]), str(p[2]))
		holder.add_child(n)
		n.position = Vector3(o.x, 0.0, o.y)
		n.rotation.y = face + PI
		Placement.settle_node(n, Callable(self, "_crypt_floor"), 1.0, INF, true)
		if str(p[0]) == "sarcophagus":   # raskas sarkofagi painuu lattiaan: ei ilmaa alla
			var bb := Placement.bounds_of(n)
			var hs2 := Placement.heights(Callable(self, "_crypt_floor"), bb.get_center().x, bb.get_center().z, minf(bb.size.x, bb.size.z) * 0.45)
			n.global_position.y -= Placement.spread(hs2) * 0.5
		taken.append([o, rad + 0.3])
	_crypt_taken = taken
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 0.95, 0.65)
	l.light_energy = 1.0
	l.omni_range = 8.0
	l.shadow_enabled = false
	l.position = Vector3(0, 1.6, 0)
	l.add_to_group("light_sources")
	holder.add_child(l)


## Pesän löytö (Region._spawn_nest_find): johtajan kammiossa, tasaisella kohdalla kammion esineiden välissä. INF jos ei löydy.
func find_spot() -> Vector3:
	if _crypt_pos == Vector3.INF or not ground.is_valid():
		return Vector3.INF
	var reg: Object = ground.get_object()
	for rr: float in [1.8, 2.4, 1.2]:
		for k in 8:
			var o := Vector2(rr, 0).rotated(TAU * float(k) / 8.0)
			var hit := false
			for t in _crypt_taken:
				if o.distance_to(t[0]) < float(t[1]) + 0.8:
					hit = true
					break
			if hit:
				continue
			var g := _crypt_floor(_crypt_pos.x + o.x, _crypt_pos.z + o.y)
			if g.y != -INF and (reg == null or not reg.has_method("_flat_spot") or reg.call("_flat_spot", g, 0.75, 0.15)):
				return g
	return Vector3.INF


func _crypt_floor(x: float, z: float) -> Vector3:
	var reg: Object = ground.get_object()
	if reg != null and reg.has_method("floor_near"):
		return reg.call("floor_near", x, z, _crypt_pos.y + 1.5)
	return Vector3(x, _crypt_pos.y, z)


## Johtajan lepopaikka hautakammiossa (Region._spawn_leader).
func leader_home() -> Vector3:
	return _crypt_pos


func _pulse_nodes() -> Array:
	var out: Array = []   # jokainen hauta sykkii omassa paikassaan (koko ytimen skaalaus siirsi hautoja pesän keskustaa kohti)
	for g in _graves:
		out.append(g["node"])
	return out


func hit_points() -> Array:
	var out: Array = []
	for g in _graves:
		out.append((g["node"] as Node3D).global_position + Vector3(0, 0.4, 0))
	return out


# --- Kohtaaminen -------------------------------------------------------------------------

func configure(e: Enemy, is_guard: bool) -> void:
	super.configure(e, is_guard)
	if e == null:
		return
	e.den_node = self
	if is_guard or e.is_leader:
		e.defend_center = global_position
		e.defend_radius = float(den.get("core_r", 10.0)) + 4.0   # puolustaa koko salia, ei vain vartiopaikkaa (ei luovu jahdista 11 m:n reviirirajalla)
		if e.is_leader and _crypt_pos != Vector3.INF:
			e.defend_radius = maxf(e.defend_radius, global_position.distance_to(_crypt_pos) + float(den.get("crypt_r", 4.0)) + 2.0)   # johtaja puolustaa myös hautakammiotaan


func _player() -> Node3D:
	return get_tree().get_first_node_in_group("player") as Node3D


func _flat_to_player(pl: Node3D) -> float:
	return Vector2(pl.global_position.x - global_position.x, pl.global_position.z - global_position.z).length()


func _in_core(p: Vector3) -> bool:
	if Vector2(p.x - global_position.x, p.z - global_position.z).length() < float(den.get("core_r", 10.0)):
		return p.y > global_position.y - 8.0 and p.y < global_position.y + 6.0
	return _crypt_pos != Vector3.INF and p.distance_to(_crypt_pos) < float(den.get("crypt_r", 4.0)) + 6.0


## Asukas huomasi pelaajan (Enemy._raise_alarm). Lähellä koko kumpu herää; kauempana partio lähtee tutkimaan.
func resident_alert(src: Enemy) -> void:
	if is_destroyed:
		return
	var pl := _player()
	if pl == null:
		return
	if _in_core(pl.global_position) or _roused_t > 0.0 or src.is_guard or src.is_leader:
		_full_alarm(src)
		return
	if _flat_to_player(pl) > OUTER_R:
		return
	_send_patrol(pl.global_position, src)


func _full_alarm(src: Enemy) -> void:
	if _full:
		return
	_full = true
	_calm_t = 0.0
	cue_emitted.emit("alarm")
	Sfx.play_at("voice_wraith", src.global_position, -2.0, 0.5, 0.7)   # kummun huuto
	for e in residents:
		if not is_instance_valid(e):
			continue
		var en := e as Enemy
		if en == null or en == src or en.is_dead:
			continue
		var delay := en.global_position.distance_to(src.global_position) / 12.0
		get_tree().create_timer(delay).timeout.connect(func() -> void:
			if is_instance_valid(en) and not en.is_dead:
				en.alarmed())


func _send_patrol(pos: Vector3, src: Enemy) -> void:
	_patrol = _patrol.filter(func(x: Variant) -> bool: return is_instance_valid(x) and not (x as Enemy).is_dead)
	if not _patrol.is_empty():
		return   # partio on jo liikkeellä
	var cands: Array = []
	for e in residents:
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.is_dead or en == src or en.is_guard or en.is_leader:
			continue
		if en.state in [Enemy.S.IDLE, Enemy.S.WANDER, Enemy.S.SEARCH]:
			cands.append(en)
	cands.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_to(pos) < b.global_position.distance_to(pos))
	for i in mini(PATROL_SIZE, cands.size()):
		var en: Enemy = cands[i]
		_patrol.append(en)
		en.investigate(pos)
	if is_instance_valid(src):
		_patrol.append(src)


func _on_enemy_died(e: Node) -> void:
	var en := e as Enemy
	if en == null or not residents.has(en) or is_destroyed:
		return
	if _patrol.has(en) and not _full:
		_roused_t = ROUSED_S   # partio ei palannut: kumpu valvoo
	if en.is_leader:
		_raises_left = 0
		for g in _graves:
			_end_rise(g)
		return
	_queue_raise(en)


func _leader() -> Enemy:
	for e in residents:
		if not is_instance_valid(e):
			continue   # vapautettu asukas (alueen purku): cast ennen tarkistusta kaatuu
		var en := e as Enemy
		if en != null and en.is_leader and not en.is_dead:
			return en
	return null


## Johtajan eläessä kaatunut asukas nousee lähimmästä vapaasta haudasta, jos se kaatui kummun lähellä.
func _queue_raise(en: Enemy) -> void:
	if _raises_left <= 0 or _leader() == null or not _in_core(en.global_position):
		return
	var best: Dictionary = {}
	var bd := INF
	for g in _graves:
		if float(g["rising"]) >= 0.0:
			continue
		var d := (g["node"] as Node3D).global_position.distance_to(en.global_position)
		if d < bd:
			bd = d
			best = g
	if best.is_empty():
		return
	_raises_left -= 1
	best["rising"] = RAISE_DELAY_S + RAISE_TELE_S


func _on_player_attacked(_heavy: bool) -> void:
	var pl := _player()
	if pl == null:
		return
	for g in _graves:
		if float(g["rising"]) >= 0.0 and float(g["rising"]) <= RAISE_TELE_S and (g["node"] as Node3D).global_position.distance_to(pl.global_position) < STOMP_R + 0.6:
			_break_rise(g)


func _break_rise(g: Dictionary) -> void:
	_end_rise(g)
	_dust_at((g["node"] as Node3D).global_position, Color(0.3, 0.28, 0.25, 0.6))
	Sfx.play_at("step_stone", (g["node"] as Node3D).global_position, -4.0, 0.5, 0.8)
	Events.message.emit("The grave falls still.", "quiet")


func _end_rise(g: Dictionary) -> void:
	g["rising"] = -1.0
	var l := g["light"] as OmniLight3D
	if is_instance_valid(l):
		l.light_energy = 0.0
		l.remove_from_group("light_sources")
	for m in g["glow"]:
		if is_instance_valid(m):
			(m as MeshInstance3D).material_overlay = null


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_destroyed:
		return
	_roused_t = maxf(0.0, _roused_t - delta)
	# hälytyksen loppu: kukaan ei jahtaa 15 s
	if _full:
		var any := false
		for e in residents:
			var en := e as Enemy
			if en != null and is_instance_valid(en) and not en.is_dead and en.state in [Enemy.S.CHASE, Enemy.S.TELEGRAPH, Enemy.S.STRIKE, Enemy.S.SEARCH]:
				any = true
				break
		_calm_t = 0.0 if any else _calm_t + delta
		if _calm_t > 15.0:
			_full = false
	var pl := _player()
	for g in _graves:
		var t := float(g["rising"])
		if t < 0.0:
			continue
		t -= delta
		g["rising"] = t
		var node := g["node"] as Node3D
		if t <= RAISE_TELE_S:
			var l := g["light"] as OmniLight3D
			if l.light_energy == 0.0:
				l.add_to_group("light_sources")
				for m in g["glow"]:
					if is_instance_valid(m):
						(m as MeshInstance3D).material_overlay = _grave_mat
				Sfx.play_at("voice_wraith", node.global_position, -8.0, 0.5, 0.55)
			var k := 1.0 - t / RAISE_TELE_S
			l.light_energy = 0.6 + 1.8 * k + 0.4 * sin(Time.get_ticks_msec() * 0.012)
			_grave_mat.emission_enabled = true
			_grave_mat.emission = Color(0.4, 1.0, 0.6)
			_grave_mat.emission_energy_multiplier = 0.6 + 1.6 * k
			if pl != null and node.global_position.distance_to(pl.global_position) < STOMP_R * 0.6:
				_break_rise(g)   # pelaaja seisoo haudan päällä
				continue
		if t <= 0.0:
			_end_rise(g)
			_rise(g)


func _rise(g: Dictionary) -> void:
	if _leader() == null:
		return
	var reg := get_parent()
	if reg == null or not reg.has_method("_spawn_resident") or GameState.world == null:
		return
	var wn: Dictionary = GameState.world.nest(str(reg.get("id")), nest_id)
	if wn.is_empty():
		return
	wn["pop"] = minf(float(wn.get("cap", 10.0)), float(wn["pop"]) + 1.0)
	var e: Enemy = reg.call("_spawn_resident", wn, int(wn.get("guards", 0)) + 1)
	if e == null:
		return
	var node := g["node"] as Node3D
	e.global_position = node.global_position + Vector3(0, 0.2, 0)
	_dust_at(node.global_position, Color(0.25, 0.22, 0.2, 0.7))
	Sfx.play_at("voice_rattle", node.global_position, -2.0, 0.5, 0.8)
	var pl := _player()
	if pl != null and _in_core(pl.global_position):
		e.alarmed.call_deferred()


func _dust_at(wp: Vector3, col: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 20
	p.lifetime = 1.4
	p.one_shot = true
	p.explosiveness = 0.8
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0, -2.0, 0)
	p.scale_amount_min = 0.08
	p.scale_amount_max = 0.2
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	p.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.material_override = mat
	add_child(p)
	p.global_position = wp + Vector3(0, 0.3, 0)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)
