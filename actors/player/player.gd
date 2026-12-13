class_name Player
extends CharacterBody3D
## Pelaajagoblin: kolmannen persoonan liike, hyökkäykset, väistö, taidot.
## Toistaiseksi proseduraalinen placeholder-hahmo, kunnes riggattu malli on saatavilla.

enum State { MOVE, ATTACK, DODGE, STAGGER, SKILL, EAT, DEAD }

const GRAVITY := 24.0
const JUMP_SPEED := 8.0  # noin 1,3 m korkea hyppy
const MODEL_SCALE := 0.62
const START_YAW := PI   ## alkukatse (kamera ja hahmo): intro päättyy täsmälleen tähän kuvaan (ui/intro.gd)
var _model_ready_once := false

var cfg: Dictionary
var combat: Dictionary
var run: RunState
var vitals: Vitals
var state: State = State.MOVE
var sneaking := false
var _sneak_toggle := false   # hiipiminen pysyy päällä, kunnes Ctrl painetaan uudestaan
var near_light := false          # lähellä valonlähdettä (ei oma valo): pimeässä kehittyvät taidot eivät kerry (ks. in_darkness)
var light_level := 0.0          # valotaso pelaajan kohdalla (oma valo + lähellä olevat valonlähteet); vihollisten havainto käyttää tätä
var _own_energy := 0.0   # pelaajan oma valotaso (vain havaitsemislaskentaan; ei näkyvää valoa, pimeys on tarkoituksellista)
var _own_base := 0.0
var _light_t := 0.0
var sprinting := false
var _sprint_locked := false   # väsynyt: juoksu ei onnistu ennen kuin kestävyys on palautunut

var facing := 0.0  # kulma, jossa 0 = -Z
var _yaw := 0.0
var _pitch := 0.087   # hieman ylöspäin katsova oletuskulma (CameraRig)
var camera_mult := 1.0   # kehittäjän vertailukerroin (testimaailman kameraasema)
var _cam_dist := 2.5
var exposure := 1.0   # altistus 0..1 (Detection.exposure): avoimessa kasvaa, ahtaassa ja seinää vasten laskee
var _exposure_t := 0.0
var _form_glow := Color.BLACK   # muodon oma hehku (0 mallillisilla muodoilla)
static var last_combat_s := -1000.0   # viimeisin isku (annettu tai saatu): vihollisen jahti sitoutuu
const SWIM_DEPTH := 0.45   ## uidessa jalat ovat näin paljon vesipinnan alla
const HAS_CLUB := false   ## nuija pois (25.11., käyttäjän linja): hahmo ei kanna nuijaa; true palauttaa sen
var _ambush_foe: Enemy   # väijytysiskun kohde (asetetaan iskun alussa, nollataan osumassa)
var _atk_target: Enemy   # who this attack was pointed at
var _club_sneak := false   # nuijan kantoasento hiipiessä (GoblinRig.set_club_carry)
var _zoom_s := 0.0   # pehmennetty zoom
var _zoom_t := 0.0   # 0 = normaali kuva, 1 = täysi zoom (tarkka katselu)
var _hunted_cache := false
var _hunted_timer := 0.0
var _cam_h := 1.0
var _cam_extra := 0.0   # lisäetäisyys isoa olentoa vastaan (kamera siirtyy kauemmas, jotta olento mahtuu kuvaan)
var _mouse_sens := 0.0028  # kerrotaan asetuksen herkkyydellä

var _model: Node3D
var _ap: AnimationPlayer
var _mats: Array[StandardMaterial3D] = []
var _atk_finisher := false
var _light_idx := -1
var _light_end_clock := -99.0
var _anim_lock := 0.0
var _cam_pivot: Node3D
var _spring: SpringArm3D
var _camera: Camera3D
var _vision_light: DirectionalLight3D
var _shake_amount := 0.0
var _shake_time := 0.0
var _punch := 0.0   ## degrees of view squeeze left from a weighty blow
var _walk_phase := 0.0
var _clock := 0.0

var _atk: Dictionary = {}
var _atk_t := 0.0
var _atk_hit_done := false
var _stand_after_hit := false   # hyökkäys alkoi kyyrystä: noustaan vasta iskun jälkeen
var _atk_heavy := false
var _buffered := ""
var _dodge_t := 0.0
var _dodge_dir := Vector3.ZERO
var _last_dodge_clock := -99.0
var _stagger_t := 0.0
var _noise_override := 0.0
var _noise_override_t := 0.0

var _cooldowns: Dictionary = {}  # taito-id -> jäljellä oleva aika
var _poison_cloud: Dictionary = {}
var _buffs: Array = []  # {mods: Dictionary, until: float}
var _summon: FireElemental
var _lust: Dictionary = {}   # running bloodlust: its buff, effect data and start time
var _skill_def: Dictionary = {}
var _skill_t := 0.0
var _skill_dir := Vector3.ZERO
var _skill_hit := false
var _appraise_cd := 0.0
var _eat_target: Pickup
var _eat_t := 0.0
var _eat_time := 1.0
var _eat_size := ""
var _glow_emission := Color.BLACK
var _stamina_regen_base := 16.0


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--godmode") or OS.get_environment("GORBAVE_GODMODE") == "1" or _windowed_debug_tool():
		immortal = true
	Events.enemy_killed.connect(_on_enemy_killed_heal)
	Events.dealt_damage.connect(_note_combat)
	Events.safe_rest.connect(func() -> void: vitals.heal(99999.0))
	Events.took_damage.connect(_note_combat)
	# Epätasainen maasto: rinteet kävellään, alamäessä pysytään kiinni maassa
	floor_max_angle = deg_to_rad(52.0)
	floor_snap_length = 0.55
	floor_stop_on_slope = true
	floor_constant_speed = true
	cfg = DataDB.balance["player"]
	combat = DataDB.balance["combat"]
	run = GameState.run
	if _windowed_debug_tool() and run.skills.owned.has("dark_sight"):
		run.skills.owned["dark_sight"]["level"] = DEBUG_DARK_SIGHT   # captures must not be blinded by the dark
	vitals = Vitals.new(run.stat("max_hp"), run.stat("max_stamina"), cfg["stamina_regen"], cfg["stamina_regen_delay"], run.stat("max_mp"), cfg["mp_regen"])
	run.changed.connect(_refresh_derived)
	run.progression.leveled.connect(_on_leveled)
	_refresh_derived()
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	_build_body()
	_stamina_regen_base = float(cfg["stamina_regen"])
	_apply_form()
	Events.evolved.connect(_on_evolved)
	_build_camera()
	Fx.shake.connect(_on_shake)
	Fx.punch.connect(func(deg: float) -> void: _punch = maxf(_punch, deg * Settings.get_value("camera_shake")))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Johdetut arvot ---------------------------------------------------------

## Taitojen ja tilapäisten vahvistusten yhteenlaskettu vaikutus.
func mod(key: String) -> float:
	var total := run.mod(key)
	for b in _buffs:
		total += float(b["mods"].get(key, 0.0))
	return total


func _refresh_derived() -> void:
	vitals.set_maximums(
		run.stat("max_hp") + mod("max_hp_add"),
		run.stat("max_stamina") + mod("max_stamina_add"),
		run.stat("max_mp") + mod("max_mp_add"))


## Vauvagoblin on pelin aloitusmuoto (`evolutions.json` goblin_baby): kasvaa tasolla 2 tavalliseksi aloitusgobliniksi samalla evoluutioprosessilla kuin muut muodot (V, lepo, kotelo, kaivautuminen).
func is_baby() -> bool:
	return run != null and run.form_id == "goblin_baby"


func _on_leveled(_lvl: int) -> void:
	_refresh_derived()
	vitals.heal_fraction(DataDB.balance["progression"]["heal_fraction"])


func _attack_mult() -> float:
	return 1.0 + float(combat["attack_stat_scale"]) * (run.stat("attack") - float(combat["base_attack"]))


func _defense_mult() -> float:
	return 1.0 + float(combat["defense_stat_scale"]) * (defense_value() - float(combat["base_defense"]))


## Puolustus tällä hetkellä (myös päällä olevat vahvistukset).
func defense_value() -> float:
	return CombatMath.defense(run.stat("defense"), mod("defense_add"))


func _low_hp() -> bool:
	return vitals.hp > 0.0 and vitals.hp / vitals.max_hp < float(combat["low_hp_frac"])


func _speed_mult() -> float:
	var m := 1.0 + float(combat["speed_stat_scale"]) * (run.stat("speed") - float(combat["base_speed"])) + mod("speed_mult")
	# nopeuden kasvu hidastuu polven jälkeen ja on katossa (nopeushaaran myöhäiset muodot karkasivat yli 2,5-kertaisiksi)
	var knee := float(combat.get("speed_knee", 1.3))
	if m > knee:
		m = knee + (m - knee) * float(combat.get("speed_over_knee", 0.35))
	m = minf(m, float(combat.get("max_speed_mult", 1.55)))
	if _low_hp():
		m += mod("low_hp_speed_mult")
	if run.is_hungry():
		m *= float(DataDB.balance["hunger"]["low_speed_mult"])
	if _carry != null:
		var cc: Dictionary = DataDB.survival["carry"]
		var cm := float(cc["drag_speed_mult"] if _carry_drag else cc["light_speed_mult"])
		m *= lerpf(cm, 1.0, clampf(mod("carry_relief"), 0.0, 0.9))
	return maxf(0.3, m)

## Kantaminen ja raahaus: kuljetettu ruho hidastaa, kuuluu ja haisee (saalistajat löytävät jäljen).
var _carry: Pickup = null
var _carry_drag := false
var _carry_noise_t := 0.0
var _throw_cd := 0.0


func is_carrying() -> bool:
	return _carry != null and is_instance_valid(_carry)


func _try_carry(pk: Pickup) -> void:
	var c: Dictionary = DataDB.survival["carry"]
	var size := pk.meal_size()
	if size in (c["too_big"] as Array):
		Events.message.emit(str(c["msg_too_big"]), "system")
		return
	_carry = pk
	if pk.source != null and is_instance_valid(pk.source):
		pk.source.set_meta("dragged", true)
	_carry_drag = size in (c["heavy_sizes"] as Array)
	Events.message.emit(str(c["msg_drag"] if _carry_drag else c["msg_light"]), "info")


func _drop_carry(silent := false) -> void:
	if _carry == null:
		return
	var pk := _carry
	_carry = null
	if is_instance_valid(pk):
		if pk.source != null and is_instance_valid(pk.source):
			(pk.source as Node3D).global_position = pk.global_position
			_settle_corpse(pk.source as Node3D)   # ruumis lattialle, ei ilmaan
		pk._snap_to_ground.call_deferred()
		if not silent:
			Events.message.emit(str(DataDB.survival["carry"]["msg_drop"]), "quiet")


## Ruumis lattialle: säde alas ruumiin kohdalta, ja kuolleen vihollisen malli lasketaan lattiaan (Enemy._ground_corpse).
func _settle_corpse(body: Node3D) -> void:
	var from := body.global_position + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -14.0, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		body.global_position.y = (hit["position"] as Vector3).y
	if body.has_method("_ground_corpse"):
		body.call("_ground_corpse")


func _tick_carry(delta: float) -> void:
	if _carry == null:
		return
	if not is_instance_valid(_carry) or state == State.DEAD or swimming:
		_drop_carry(true)
		return
	var c: Dictionary = DataDB.survival["carry"]
	var fwd := forward()
	# raahaus: ruumis makaa maassa takana, pää pelaajaa kohti, ja kulkee lattiaa pitkin (kevyetkin raahataan, vain nopeuskerroin eroaa)
	var pos := global_position - fwd * float(c["drag_distance"]) * (1.0 if _carry_drag else 0.8)
	var ray_from := pos + Vector3(0, 1.0, 0)
	var rq := PhysicsRayQueryParameters3D.create(ray_from, ray_from + Vector3(0, -6.0, 0), 1)
	var rh := get_world_3d().direct_space_state.intersect_ray(rq)
	pos.y = (rh["position"] as Vector3).y if not rh.is_empty() else global_position.y
	_carry.global_position = pos
	if _carry.source != null and is_instance_valid(_carry.source):
		var body := _carry.source as Node3D
		body.global_position = pos
		var bm: Variant = body.get("_model")
		if bm is Node3D and is_instance_valid(bm):
			(bm as Node3D).rotation.y = lerp_angle((bm as Node3D).rotation.y, facing + PI, minf(1.0, 8.0 * delta))
	var moved := Vector2(velocity.x, velocity.z).length() * delta
	if moved > 0.0:
		run.add_counter("carried_m", moved * float(c["counter_per_m"]))
		if _carry_drag and GameState.world != null:
			GameState.note_drag_scent(global_position, str(GameState.world.current_region))
		_carry_noise_t -= delta
		if _carry_noise_t <= 0.0:
			_carry_noise_t = 1.2
			GameState.note_noise(global_position)


## Kiven heitto (X): ääni laskeutumispaikalla houkuttelee tai harhauttaa lähellä olevat viholliset.
func _try_throw() -> void:
	var t: Dictionary = DataDB.survival["throw"]
	if _throw_cd > 0.0 or state != State.MOVE or resting:
		return
	var item := str(t["item"])
	if int(run.pouch.get(item, 0)) <= 0:
		Events.message.emit(str(t["msg_none"]), "system")
		return
	run.pouch[item] = int(run.pouch[item]) - 1
	_throw_cd = float(t["cooldown_s"])
	var range_m := float(t["range"]) * (1.0 + mod("throw_range_mult"))
	# heitto sinne, minne tähtäin osoittaa (enintään kantaman päähän)
	var aim := _ground_aim(range_m)
	var from: Vector3 = aim["from"]
	var flat: Vector3 = aim["direction"]
	var land: Vector3 = aim["land"]
	facing = atan2(-flat.x, -flat.z)
	_anim_lock = 0.35
	_play("Punch_Cross", 1.7, 0.05, true)
	var carrying_scent := sneaking and is_carrying() and is_instance_valid(_carry.source)
	var scented := carrying_scent and mod("scent_throw") > 0.0
	var world := GameState.world
	var region := world.current_region if world != null else ""
	var stone := ThrownStone.launch(get_parent(), from + flat * 0.35, land, scented)
	stone.landed.connect(func(at: Vector3) -> void:
		if world != GameState.world or (world != null and region != world.current_region):
			return
		_stone_hits(at)
		if scented:
			GameState.note_drag_scent(at, region)
		else:
			Awareness.broadcast(get_tree(), "noise", at, self, "")
		_stone_strikes(from, at, float(t.get("strike_margin_m", 0.4))))
	run.add_counter("stones_thrown", 1.0)
	if carrying_scent:
		run.add_counter("sneak_drag_throws", 1.0)


func _ground_aim(range_m: float) -> Dictionary:
	var from := global_position + Vector3(0, body_height() * 0.85, 0)
	var look := -_camera.global_transform.basis.z
	var flat := Vector3(look.x, 0.0, look.z).normalized()
	if flat == Vector3.ZERO:
		flat = forward()
	var space := get_world_3d().direct_space_state
	var eye := _camera.global_position
	var seen := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + look * (range_m + eye.distance_to(from)), 1))
	var aim: Vector3 = seen["position"] if not seen.is_empty() else from + look * range_m
	var to := from + (aim - from).limit_length(range_m)
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	var land: Vector3 = (hit["position"] as Vector3) - flat * 0.25 if not hit.is_empty() else to
	var gh := space.intersect_ray(PhysicsRayQueryParameters3D.create(land + Vector3(0, 0.4, 0), land + Vector3(0, -12.0, 0), 1))
	if not gh.is_empty():
		land = gh["position"]
	return {"from": from, "direction": flat, "land": land}


## Heittotaito: kivi satuttaa ja keskeyttää sen, johon se putoaa.
func _stone_hits(at: Vector3) -> void:
	var power := mod("stone_damage")
	if power <= 0.0:
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		var o := n as Enemy
		if o == null or o.is_dead or o.is_giant:
			continue
		if Vector2(o.global_position.x - at.x, o.global_position.z - at.z).length() <= o.body_radius + 0.8 and absf(o.global_position.y - at.y) < o.body_height + 0.5:
			o.take_hit(power, global_position, 2.0, false, false, false, self)
			if not o.is_dead:
				o.force_stagger()
			return


## A stone whose path meets an indifferent giant angers it.
func _stone_strikes(from: Vector3, to: Vector3, margin: float) -> void:
	for n in get_tree().get_nodes_in_group("giants"):
		var g := n as Enemy
		if g == null or g.is_dead or g.giant == null:
			continue
		var mid := g.global_position + Vector3(0, float(g.cfg["height"]) * 0.5, 0)
		var near := Geometry3D.get_closest_point_to_segment(mid, from, to)
		if Vector2(near.x - mid.x, near.z - mid.z).length() <= g.body_radius + margin and absf(near.y - mid.y) <= float(g.cfg["height"]):
			g.giant.anger()


# --- Rakennus ---------------------------------------------------------------

var _body_cap: CapsuleShape3D
var _body_shape: CollisionShape3D


func _build_body() -> void:
	_body_shape = CollisionShape3D.new()
	_body_cap = CapsuleShape3D.new()
	_body_cap.radius = 0.3
	_body_cap.height = 1.0
	_body_shape.shape = _body_cap
	_body_shape.position.y = 0.5
	add_child(_body_shape)

	_model = GoblinRig.create()
	_model.scale = Vector3.ONE * MODEL_SCALE
	add_child(_model)
	if HAS_CLUB:
		GoblinRig.attach_club(_model, Vector3(0, 90, 0))
	_ap = GoblinRig.anim_player(_model)
	_mats = GoblinRig.materials(_model)
	_apply_self_fill()
	_ap.play("Idle")


## Hahmo hohtaa hyvin heikosti omaa väriään, jottei se jää pimeässä mustaksi aukoksi (ei valonlähde: ympäristö ei kirkastu).
## Hohto on emissiotekstuuri (lisätään emissioväriin), joten osumavälähdys ja taitojen hehku toimivat ennallaan.
func _apply_self_fill() -> void:
	var k := float(DataDB.balance["player"].get("self_fill", 0.0))
	if k <= 0.0:
		return
	for m in _mats:
		var sm := m as StandardMaterial3D
		if sm == null:
			continue
		sm.emission_enabled = true
		sm.emission = _glow_color()
		sm.emission_energy_multiplier = 1.0
		sm.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
		sm.emission_texture = _fill_texture(sm.albedo_texture, sm.albedo_color, k)


static var _fill_cache := {}


static func _fill_texture(src: Texture2D, color: Color, k: float) -> Texture2D:
	var key := "%d_%s_%d" % [0 if src == null else src.get_instance_id(), color.to_html(false), int(k * 1000.0)]
	if not _fill_cache.has(key):
		var img: Image = null if src == null else src.get_image()
		if img == null:
			img = Image.create(4, 4, false, Image.FORMAT_RGB8)
			img.fill(Color.WHITE)
		else:
			img = img.duplicate()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGB8)
			img.resize(256, 256, Image.INTERPOLATE_BILINEAR)
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				img.set_pixel(x, y, Color(c.r * color.r * k, c.g * color.g * k, c.b * color.b * k))
		_fill_cache[key] = ImageTexture.create_from_image(img)
	return _fill_cache[key]


## Pelaajan muodon koko (vihollisen sitkeys vertaa tähän).
func size_scale() -> float:
	return _form_scale()


## Muodon omat kamerakertoimet (evolutions.json camera_mult, camera_height_mult): isopäinen pienin muoto ei saa peittää tähtäintä,
## eikä matalan muodon kamera saa painua lattiaan ja sen myötä hahmon kylkeen.
func _form_camera(key: String) -> float:
	if run == null or not run.forms.has(run.form_id):
		return 1.0
	return float((run.forms[run.form_id] as Dictionary).get(key, 1.0))


## Pelikameran etäisyys, korkeus ja kulma tälle muodolle. Tähtäin kulkee pivotin kautta, joten pivot pidetään näkyvän mallin pään yläpuolella
## (balance.json camera.head_clear_mult), ja kamera niin kaukana, ettei iso malli täytä ruutua (head_dist_mult).
func _cam_params() -> Dictionary:
	var c: Dictionary = DataDB.balance["camera"]
	var cp := CameraRig.params(_form_scale(), camera_mult * _form_camera("camera_mult"))
	cp["height"] = maxf(float(cp["height"]) * _form_camera("camera_height_mult"), _head_top * float(c["head_clear_mult"]))
	cp["distance"] = maxf(float(cp["distance"]), minf(_head_top * float(c["head_dist_mult"]), float(c["max_distance"])) * camera_mult)
	return cp


## Näkyvän mallin ylin kohta (m jaloista) lepoasennossa.
var _head_top := 0.0


func _measure_head() -> void:
	if _em != null:
		_head_top = CameraRig.model_top(_em.root, "m:" + _em_id) * _em.base_scale
	else:
		var f: Dictionary = run.forms[run.form_id]
		var rig_scale := MODEL_SCALE * float((f.get("appearance", {}) as Dictionary).get("scale", 1.0))
		_head_top = CameraRig.model_top(_model.get_node("Goblin") as Node3D, "rig", true) * rig_scale


## Muodon koko (data: evolutions.json -> size tai appearance.scale), jonka mukaan kamera skaalautuu.
func _form_scale() -> float:
	return run.form_size() if run != null else 1.0   # muodon mallilla on oma koko; `size` on vain pelin koko (kamera, vihollisen suhtautuminen), ei ulkoasun skaala


func _build_camera() -> void:
	_cam_pivot = Node3D.new()
	_cam_pivot.top_level = true
	add_child(_cam_pivot)
	var cp := _cam_params()
	_cam_dist = float(cp["distance"])
	_cam_h = float(cp["height"])
	_pitch = float(cp["pitch"])
	_cam_pivot.global_position = global_position + Vector3(0, _cam_h, 0)
	_spring = SpringArm3D.new()
	_spring.spring_length = _cam_dist
	_spring.collision_mask = 1
	_spring.margin = 0.3
	var cam_shape := SphereShape3D.new()   # pallomuoto: kamera ei hipoo seinien ja kattojen rakoihin
	cam_shape.radius = 0.3
	_spring.shape = cam_shape
	_cam_pivot.add_child(_spring)
	_camera = Camera3D.new()
	_camera.fov = float(DataDB.balance["camera"]["fov"])
	_camera.current = true
	_spring.add_child(_camera)
	# Pimeänäön katsesuuntavalo: antaa muodoille varjostuksen vasta kun näkö on kehittynyt
	_vision_light = DirectionalLight3D.new()
	_vision_light.light_color = Color(0.8, 0.86, 1.0)
	_vision_light.light_energy = 0.0
	_vision_light.shadow_enabled = false
	_camera.add_child(_vision_light)
	# Pelaajalla ei ole näkyvää valoa (pimeys on OK). Oma valotaso on vain havaitsemisen lukuarvo (balance.json -> world.player_light.energy).
	var pl: Dictionary = DataDB.balance["world"].get("player_light", {})
	if not pl.is_empty():
		_own_base = float(pl["energy"])
		_own_energy = _own_base
	_add_dust()
	_yaw = START_YAW  # katsoo aluksi huoneen keskelle (+Z → kamera takana); hahmo katsoo samaan suuntaan kuin kamera
	facing = START_YAW
	_model.rotation.y = facing
	_cam_pivot.rotation = Vector3(_pitch, _yaw, 0)   # kameran suunta heti oikein (intro ei aja pelaajan _processia)


## A developer scene run in a window (screenshots, previews): the character cannot die, so the window never ends on the death
## screen, and sees in the dark (DEBUG_DARK_SIGHT). Headless measurement runs keep taking damage.
static func _windowed_debug_tool() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	return Array(OS.get_cmdline_args()).any(func(a: String) -> bool: return a.ends_with(".tscn") and a.replace("res://", "").begins_with("debug/"))


# --- Syöte ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = _mouse_sens * float(Settings.get_value("mouse_sens")) * _zoom_sens_factor()   # herkkyys skaalautuu zoomin (fov-suhteen) mukana
		_yaw -= event.relative.x * sens
		var pitch_input: float = event.relative.y * sens
		if Settings.get_value("invert_mouse_y") >= 0.5:
			pitch_input = -pitch_input
		_pitch = clampf(_pitch - pitch_input, deg_to_rad(-60.0), deg_to_rad(80.0))
		if absf(event.relative.y) > 2.0:
			_settle_cam = false   # pelaaja ohjaa itse
		if event.relative.length() > 2.0:
			_look_point = null
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not _talking():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input_dir_world() -> Vector3:
	var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if iv == Vector2.ZERO:
		return Vector3.ZERO
	return (Basis(Vector3.UP, _yaw) * Vector3(iv.x, 0, iv.y)).normalized()


func forward() -> Vector3:
	return Vector3(-sin(facing), 0, -cos(facing))


## Kuinka kauas pelaajan aiheuttama ääni kuuluu juuri nyt.
func noise_radius() -> float:
	var n: Dictionary = DataDB.balance["noise"]
	if _noise_override_t > 0.0:
		return maxf(_noise_override, n["idle"])
	if state == State.DEAD:
		return 0.0
	if Vector2(velocity.x, velocity.z).length() < 0.3:
		return n["idle"]
	if _carry != null:
		return float(n["walk"]) * float(DataDB.survival["carry"]["noise_mult"])
	if sneaking:
		return float(n["sneak"]) * clampf(1.0 + mod("noise_mult_sneak"), 0.2, 1.5)
	if sprinting:
		return n["sprint"]
	return float(n["walk"]) * clampf(1.0 + mod("noise_mult_walk"), 0.2, 1.5)


func active_slots() -> Array:
	var out := []
	var ids := run.skills.active_ids()
	for i in mini(run.skills.slot_limit("active"), ids.size()):
		var id: String = ids[i]
		var a: Dictionary = run.defs[id]["active"]
		out.append({"id": id, "name": run.name_of(id), "cd": float(_cooldowns.get(id, 0.0)) / float(a["cooldown"]), "key": i + 1})
	return out


# --- Päivitys ---------------------------------------------------------------

const DEBUG_DARK_SIGHT := 8

var _explore_t := 0.0
var _talk_hold := 0   ## physics frames left of holding the controls after a dialogue window closes


## A dialogue window holds the controls while the world keeps running. The hold lasts two frames past closing, so the key that
## picked the last answer does not also fire a skill.
func _talking() -> bool:
	return _talk_hold > 0 or get_tree().has_group(DialoguePanel.GROUP)


func _physics_process(delta: float) -> void:
	arrival_safe_t = maxf(0.0, arrival_safe_t - delta)
	slipped_t = maxf(0.0, slipped_t - delta)
	_talk_hold = 2 if get_tree().has_group(DialoguePanel.GROUP) else maxi(0, _talk_hold - 1)
	_explore_t -= delta
	if _explore_t <= 0.0 and state != State.DEAD and GameState.world != null:
		_explore_t = 0.4
		Exploration.reveal(GameState.world.current_region, global_position)   # kartta kerää tietoa kuljetusta alueesta
	_throw_cd = maxf(0.0, _throw_cd - delta)
	_tick_carry(delta)
	_tick_breath(delta)
	_check_dodge_unlock()
	_tick_visitor(delta)
	_threat_cd = maxf(0.0, _threat_cd - delta)
	_clock += delta
	_tick_poison_cloud()
	var starve_dps := run.tick_hunger(delta)
	if starve_dps > 0.0 and state != State.DEAD and not immortal:
		vitals.damage(starve_dps * delta)
		if vitals.is_dead():
			_die("Hunger")
		else:
			Events.counter.emit("starved_seconds", delta)
	vitals.stamina_regen = _stamina_regen_base * (1.0 + mod("stamina_regen_mult")) * (float(DataDB.balance["hunger"]["low_regen_mult"]) if run.is_hungry() else 1.0)   # Kestävyys-taito nopeuttaa palautumista
	vitals.tick(delta, 1.0 + mod("mp_regen_mult"))
	if state != State.DEAD and mod("hp_regen") > 0.0:
		vitals.heal(mod("hp_regen") * delta)   # taito: hidas HP:n palautuminen
	_noise_override_t = maxf(0.0, _noise_override_t - delta)
	_appraise_cd = maxf(0.0, _appraise_cd - delta)
	for id in _cooldowns.keys():
		_cooldowns[id] = maxf(0.0, _cooldowns[id] - delta)
	_tick_lust()
	var expired := _buffs.size()
	_buffs = _buffs.filter(func(b: Dictionary) -> bool: return b["until"] > _clock)
	if _buffs.size() != expired:
		_refresh_derived()
		_refresh_buff_glow()
	if state != State.DEAD and _low_hp():
		Events.activity.emit("low_hp", delta)
	var was_swimming := swimming
	_update_swim()
	if was_swimming != swimming:
		_settle_cam = was_swimming   # rantautuessa ylös jäänyt katse palautetaan: muuten kamera painuu lattian läpi hahmon sisään
	_tick_air(delta)
	_tick_hold(delta)
	if swimming:
		if not was_swimming and velocity.y < -2.5:
			Sfx.play("step_water", 0.0, -2.0)   # veteen hyppäys: roiske
		# veteen sujahdetaan vauhdilla (vauhti hidastuu vähitellen); sen jälkeen pystyliike on pelaajan: hyppy = ylös, juoksu = alas, ja eteenpäin uidessa katseen kallistus kallistaa liikettä
		var surf := _water_y - SWIM_DEPTH
		var cam_fwd := Vector2(-sin(_yaw), -cos(_yaw))
		var fwd_speed := Vector2(velocity.x, velocity.z).dot(cam_fwd)
		var want := (1.6 if Input.is_action_pressed("jump") else 0.0) - (1.6 if Input.is_action_pressed("sprint") else 0.0) + fwd_speed * sin(_pitch) * 1.6
		if fwd_speed > 0.3 and _pitch > -0.25 and not Input.is_action_pressed("sprint"):
			want = maxf(want, 1.0)   # eteenpäin uiminen nostaa pintaan, ellei katso selvästi alas: uusi pelaaja pääsee maihin pelkällä eteenpäin-näppäimellä
		want = clampf(want, -1.8, 1.8)
		if global_position.y >= surf - 0.02:
			want = minf(want, (surf - global_position.y) * 5.0)   # pinnalla ei nousta vedestä
		velocity.y = move_toward(velocity.y, want, 14.0 * delta)
	elif not is_on_floor():
		if was_swimming and _in_water:
			velocity.y = minf(velocity.y, 0.0)   # uinnin loppuessa matalikolle nousuvauhti ei sinkoa ylös
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	match state:
		State.MOVE:
			_tick_move(delta)
		State.ATTACK:
			_tick_attack(delta)
		State.DODGE:
			_tick_dodge(delta)
		State.STAGGER:
			_tick_stagger(delta)
		State.SKILL:
			_tick_skill(delta)
		State.EAT:
			_tick_eat(delta)
		State.DEAD:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
	var falling := velocity.y
	move_and_slide()
	_tick_landing(falling, delta)
	Separation.resolve(self, delta)
	_tick_footsteps(delta)
	_update_visuals(delta)


const LAND_SPEED := -4.5   ## falling slower than this is just a step
var _air_s := 0.0


## Coming down hard is felt: a thud, dust and a short squeeze of the view, stronger the longer the drop. Presentation only.
func _tick_landing(falling: float, delta: float) -> void:
	if not is_on_floor():
		_air_s += delta
		return
	if _air_s > 0.2 and falling < LAND_SPEED and not swimming:
		var force := clampf((LAND_SPEED - falling) / 8.0, 0.0, 1.0)
		Sfx.play("land", 0.15, lerpf(-6.0, 3.0, force))
		Feel.dust(get_parent(), global_position, int(lerpf(6.0, 18.0, force)), lerpf(1.4, 3.0, force))
		Fx.punch.emit(lerpf(0.8, 3.5, force))
		if force > 0.5:
			Fx.shake.emit(0.1 * force, 0.2)
	_air_s = 0.0


const SETTLE_PITCH := 0.087
var _settle_cam := false
var _look_point: Variant = null   ## kamera kääntyy tähän pisteeseen (alkuohjaus); hiiren liike keskeyttää
var _look_left := 0.0
var look_side := 0.0   ## kameran sivusiirtymä (alkuohjaus: hahmon pää ei peitä katseen kohdetta)
var _look_side_s := 0.0


## Kääntää katseen ja hahmon pehmeästi kohti pistettä `seconds` sekunnin ajan.
func look_toward(point: Vector3, seconds := 1.0) -> void:
	_look_point = point
	_look_left = seconds


## Kameran kallistus asteina (positiivinen = ylös); käytetään esim. uintialoituksessa.
func look_pitch(deg: float) -> void:
	_pitch = deg_to_rad(deg)
	if _cam_pivot != null:
		_cam_pivot.rotation = Vector3(_pitch, _yaw, 0)


var swimming := false   ## syvässä vedessä (uimaallas): kelluu pinnalla, hidas, ei hyökkäystä, väistöä, taitoja eikä lepoa
var _water_y := -INF
var _swim_step := 0.0
var _in_water := false   ## jalat vesipinnan alla (myös matalassa vedessä): ei hyppyä


func _update_swim() -> void:
	var lvl := Region.water_level_at(get_tree(), global_position)
	swimming = false
	_in_water = lvl > -INF and global_position.y < lvl
	if lvl > -INF and state != State.DEAD:
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position + Vector3(0, -5.0, 0), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		var floor_y: float = (hit["position"] as Vector3).y if not hit.is_empty() else lvl - 5.0
		swimming = lvl - floor_y > 0.95 and global_position.y < lvl + 0.1   # vasta kun jalat ovat pinnan tasalla (ilmassa putoaminen on normaalia)
		_water_y = lvl


func _tick_move(delta: float) -> void:
	if resting:
		_tick_rest(delta)
		return
	if _talking():
		sprinting = false
		var stop: float = float(cfg["accel"]) * delta
		velocity.x = move_toward(velocity.x, 0.0, stop)
		velocity.z = move_toward(velocity.z, 0.0, stop)
		return
	var dir := _input_dir_world()
	if Input.is_action_just_pressed("jump") and is_on_floor() and not _in_water:
		velocity.y = JUMP_SPEED
		floor_snap_length = 0.0
		Feel.dust(get_parent(), global_position, 5, 1.2)
	elif is_on_floor() or velocity.y < 0.0:
		floor_snap_length = 0.55
	if Input.is_action_just_pressed("sneak"):
		_sneak_toggle = not _sneak_toggle
	if not _lust.is_empty():
		_sneak_toggle = false   # bloodlust: no sneaking
	sneaking = _sneak_toggle
	if sneaking != _club_sneak and _em == null:
		_club_sneak = sneaking
		GoblinRig.set_club_carry(_model, sneaking)
	var want_sprint := Input.is_action_pressed("sprint") and dir != Vector3.ZERO and not sneaking and _zoom_t < 0.05 and not swimming   # zoomatessa ei juosta
	sprinting = false
	var speed: float = cfg["walk_speed"]
	if sneaking:
		speed = float(cfg["sneak_speed"]) * (1.0 + mod("sneak_speed_mult"))
	elif want_sprint and vitals.stamina > 0.5 and not _sprint_locked:
		sprinting = true
		speed = cfg["run_speed"]
		vitals.drain_stamina(float(cfg["sprint_cost_per_s"]) * maxf(0.2, 1.0 + mod("sprint_cost_mult")) * delta)
	speed *= lerpf(1.0, float(DataDB.balance["camera"]["zoom"]["speed_mult"]), _zoom_t)   # zoomatessa liike on hitaampaa
	# Juoksu on lyhyt purske: kun kestävyys loppuu, juoksu lukkiutuu kunnes kestävyys on palautunut (sprint_resume_frac)
	if sprinting and vitals.stamina <= 0.5:
		_sprint_locked = true
	elif _sprint_locked and vitals.stamina >= vitals.max_stamina * float(cfg["sprint_resume_frac"]):
		_sprint_locked = false
	speed *= _speed_mult() * _slow_factor() * (0.5 if swimming else 1.0)

	if dir != Vector3.ZERO:
		if sneaking:
			Events.activity.emit("sneak", delta)
		elif sprinting:
			Events.activity.emit("sprint", delta)

	var target := dir * speed
	var accel: float = cfg["accel"]
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if dir != Vector3.ZERO:
		facing = lerp_angle(facing, atan2(-dir.x, -dir.z), minf(1.0, cfg["turn_speed"] * delta))

	if Input.is_action_just_pressed("dodge"):
		_start_dodge()
	elif Input.is_action_just_pressed("attack_light"):
		_start_attack("light")
	elif Input.is_action_just_pressed("attack_heavy"):
		_start_attack("heavy", _ambush_candidate())
	elif Input.is_action_just_pressed("interact"):
		_try_eat()
	elif Input.is_action_just_pressed("rest"):
		_try_rest()
	elif Input.is_action_just_pressed("stash"):
		_try_stash()
	elif Input.is_action_just_pressed("throw"):
		_try_throw()
	elif Input.is_action_just_pressed("gift"):
		_try_gift()
	elif Input.is_action_just_pressed("threaten"):
		_try_threaten()
	elif Input.is_action_just_pressed("hood"):
		_toggle_hood()
	elif Input.is_action_just_pressed("appraise"):
		_appraise()
	else:
		for i in run.skills.slot_limit("active"):
			if Input.is_action_just_pressed("skill_%d" % (i + 1)):
				_use_active(i)
				break


# --- Hyökkäys ---------------------------------------------------------------

const AIM_ASSIST_DEG := 50.0   ## how far off the pointed direction a creature still draws the blow


## The creature the player is pointing at, within reach: the one under the crosshair, else the one closest to the camera's direction.
## A nearer creature off to the side does not take the blow.
func _pointed_enemy(max_dist: float) -> Enemy:
	var under := _aim_enemy(max_dist + 1.0, global_position + Vector3.UP * body_height() * 0.5)
	if under != null and _can_reach(under):
		return under
	var aim := Basis(Vector3.UP, _yaw) * Vector3(0, 0, -1)
	var best: Enemy = null
	var best_score := deg_to_rad(AIM_ASSIST_DEG)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead:
			continue
		var to := e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d - e.body_radius > max_dist or d < 0.01:
			continue
		var score := maxf(0.0, aim.angle_to(to / d) - atan(e.body_radius / d)) + d * 0.01   # the body's width counts as aimed at
		if score < best_score and _can_reach(e):
			best_score = score
			best = e
	return best


## Turns towards the target, or without one to where the camera points.
func _face_target(target: Node3D) -> void:
	if target == null:
		facing = _yaw
		return
	var to := target.global_position - global_position
	to.y = 0.0
	facing = atan2(-to.x, -to.z)


## Kyyky päättyy automaattisesti, kun pelaaja hyökkää tai häneen hyökätään.
func stand_up() -> void:
	_sneak_toggle = false
	sneaking = false


## Kyyrys säilyy oman hyökkäyksen latausvaiheen ajan: vihollisen osuma ei keskeytä sitä ennenaikaisesti,
## vaan pelaaja nousee vasta oman iskun osuessa (_tick_attack / _stand_after_hit).
func attack_windup_active() -> bool:
	return state == State.ATTACK and _atk_t < float(_atk.get("windup", 0.0))


func _start_attack(kind: String, ambush: Enemy = null) -> void:
	if swimming:
		return
	_ambush_foe = null
	# Kyyky päättyy vasta, kun isku on osunut (_tick_attack): jos pelaaja nousisi jo iskun alussa, vihollinen huomaisi
	# hänet nostovaiheen aikana ja kääntyisi, eikä väijytysisku ehtisi koskaan osua (pelitesti 3.12.2026, regressio).
	_stand_after_hit = sneaking
	var base: Dictionary = cfg[kind]
	if not vitals.spend_stamina(base["cost"]):
		Fx.denied.emit("stamina")
		return
	GameState.note_noise(global_position)
	_ambush_foe = ambush
	var a: Dictionary = base.duplicate()
	_atk_heavy = kind == "heavy"
	_atk_finisher = false
	if not _atk_heavy:
		# Kevyt isku ketjuuntuu kolmen iskun sarjaksi; kolmas on painava päätösisku.
		if _light_idx >= 0 and _clock - _light_end_clock <= float(base["combo_window"]):
			_light_idx = (_light_idx + 1) % int(base["combo_len"])
		else:
			_light_idx = 0
		if _light_idx == int(base["combo_len"]) - 1:
			_atk_finisher = true
			a["windup"] = base["finisher_windup"]
			a["recovery"] = base["finisher_recovery"]
			a["range"] = float(base["range"]) + float(base["finisher_range_bonus"])
			a["damage"] = float(base["damage"]) * float(base["finisher_damage_mult"])
			a["knockback"] = float(base["knockback"]) * float(base["finisher_knockback_mult"])
			a["shake"] = base["finisher_shake"]
			a["lunge_speed"] = 4.5
	var haste := 1.0 + mod("attack_speed_mult")
	a["windup"] = float(a["windup"]) / haste
	a["recovery"] = float(a["recovery"]) / haste
	_atk = a
	_atk_t = 0.0
	_atk_hit_done = false
	_buffered = ""
	state = State.ATTACK
	if _clock - _last_dodge_clock < 0.7:
		Events.counter.emit("attacks_after_dodge", 1.0)

	# The blow goes where the player points (an ambush always at its victim)
	_atk_target = _ambush_foe if _ambush_foe != null else _pointed_enemy(a["assist_range"])
	_face_target(_atk_target)

	Events.attacked.emit(_atk_heavy)

	# Animaatio: osumahetki ajoitetaan windupin loppuun.
	#  - raskas: koko animaatio hitaasti, näkyvä lataus ja hehku
	#  - kevyt 1-2: nopea näpäys animaation keskeltä
	#  - päätösisku: täysi alkuvalmistelu nopeasti
	var start := 0.0
	if not _atk_heavy and not _atk_finisher:
		start = 0.2 if _light_idx == 0 else 0.27
	var strike_at: float = GoblinRig.STRIKE_AT["Sword_Attack"]
	_play("Sword_Attack", (strike_at - start) / float(a["windup"]), 0.05, true, start)
	if _atk_heavy:
		_flash(Color(1.0, 0.55, 0.15), float(a["windup"]) + 0.1)
	elif _atk_finisher:
		_flash(Color(1.0, 0.85, 0.4), float(a["windup"]) + 0.1)


func _tick_attack(delta: float) -> void:
	_atk_t += delta
	var windup: float = _atk["windup"]
	var recovery: float = _atk["recovery"]

	# Etenemisliike iskun aikana
	var lunge: float = _atk["lunge_speed"] if _atk_t < windup + 0.1 else 0.0
	var f := forward()
	if _ambush_foe != null and is_instance_valid(_ambush_foe) and not _ambush_foe.is_dead:
		# Väijytys: syöksy kulkee kohteeseen ja pysähtyy sen eteen, ei ohi.
		var to_foe := _ambush_foe.global_position - global_position
		to_foe.y = 0.0
		if to_foe.length() <= 0.9 + _ambush_foe.body_radius:
			lunge = 0.0
		elif to_foe.length() > 0.01:
			f = to_foe.normalized()
			facing = atan2(-f.x, -f.z)
	velocity.x = move_toward(velocity.x, f.x * lunge, 40.0 * delta)
	velocity.z = move_toward(velocity.z, f.z * lunge, 40.0 * delta)

	if not _atk_hit_done and _atk_t >= windup:
		_atk_hit_done = true
		_noise_override = DataDB.balance["noise"]["combat"]
		_noise_override_t = 0.6
		_do_hit()
		if _stand_after_hit:
			_stand_after_hit = false
			stand_up()

	# Puskuroi seuraava hyökkäys / väistö toipumisvaiheessa
	if _atk_t > windup + recovery * 0.4:
		if Input.is_action_just_pressed("attack_light"):
			_buffered = "light"
		elif Input.is_action_just_pressed("attack_heavy"):
			_buffered = "heavy"
		elif Input.is_action_just_pressed("dodge"):
			_buffered = "dodge"

	if _atk_t >= windup + recovery:
		if not _atk_heavy:
			_light_end_clock = _clock
		state = State.MOVE
		var b := _buffered
		_buffered = ""
		if b == "dodge":
			_start_dodge()
		elif b != "":
			_start_attack(b)


## Väijytys: hiipiessä huomaamattoman vihollisen takana lähellä. Palauttaa kohteen tai null. Kehote ja isku käyttävät samaa ehtoa.
func _ambush_candidate() -> Enemy:
	if not sneaking or swimming or state != State.MOVE:
		return null
	var best: Enemy = null
	var best_d := float(combat.get("ambush_range", 3.3))
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead or e.ambusher or e.buried or not e.visible:   # nothing to see, nothing to ambush
			continue
		var d := global_position.distance_to(e.global_position)
		if d >= best_d or not _is_sneak_attack(e):
			continue
		best = e
		best_d = d
	if best != null and not _can_reach(best):
		return null
	return best


## Kohteen takaa tai sivulta tuleva isku huomaamattomaan viholliseen.
func _is_sneak_attack(e: Enemy) -> bool:
	if not e.is_unaware():
		return false
	var to_me := global_position - e.global_position
	to_me.y = 0.0
	if to_me.length() < 0.01:
		return true
	return e.forward().dot(to_me.normalized()) < float(combat["sneak_behind_dot"])


# --- Tilanteesta riippuvat taidot: vaikutus näkyy pelitavassa, ei pelkässä numerossa ---------------

var _revenge_until := 0.0      # osuman jälkeen: seuraava isku on kovempi
var _wind_cd := 0.0            # viimeisen hengen purske: aikaisintaan uudelleen


## Tämän kohteen iskuun tulevat tilannelisät (kosto, pimeys, korkeus).
func _situation_mult(e: Enemy) -> float:
	var m := 1.0
	if _clock < _revenge_until:
		m += mod("revenge_damage")
		_revenge_until = 0.0
	if not near_light:
		m += mod("dark_damage")
	if global_position.y > e.global_position.y + 0.6:
		m += mod("high_ground_damage")
	if e.is_giant and Quests.claimed(GameState.world, "deep_fire"):
		m += float(DataDB.quests.get("blessing_vs_giants", 0.0))   # vanhan tulen siunaus (liittolaiset)
	return m


## Huomaamattoman tappo ei kuulu eikä näy muille.
func _try_silent_kill(e: Enemy, dmg: float) -> void:
	var s := mod("silent_kill")
	if s > 0.0 and dmg >= e.hp:
		e.dies_silently = true
		_noise_override = float(DataDB.balance["noise"]["idle"])
		vitals.stamina = minf(vitals.max_stamina, vitals.stamina + vitals.max_stamina * minf(s, 1.0))


## Kaadon jälkeiset vaikutukset: mana takaisin ja todistajien säikähdys.
func _on_kill_effects(victim: Enemy) -> void:
	var mp := mod("kill_mp")
	if mp > 0.0:
		vitals.mp = minf(vitals.max_mp, vitals.mp + vitals.max_mp * mp)
	var fear := mod("kill_scare")
	if fear <= 0.0:
		return
	for n in get_tree().get_nodes_in_group("enemies"):
		var o := n as Enemy
		if o != null and o != victim and not o.is_dead and not o.is_giant and o.global_position.distance_to(victim.global_position) <= 7.0:
			o.scare_from(self, fear)


## Osuman jälkeiset vaikutukset: kosto, itiöt ympärille ja viimeinen henki.
func _on_hurt_effects() -> void:
	if mod("revenge_damage") > 0.0:
		_revenge_until = _clock + 3.0
	var thorns := mod("hurt_spores")
	if thorns > 0.0:
		_spawn_ring(global_position + Vector3(0, 0.1, 0), 2.5, Color(0.45, 1.0, 0.45))
		for n in get_tree().get_nodes_in_group("enemies"):
			var o := n as Enemy
			if o != null and not o.is_dead and o.global_position.distance_to(global_position) <= 2.5 + o.body_radius and _can_reach(o):
				o.apply_poison(thorns, 4.0)
	var wind := mod("second_wind")
	if wind > 0.0 and _clock >= _wind_cd and vitals.hp > 0.0 and vitals.hp < vitals.max_hp * 0.2:
		_wind_cd = _clock + 60.0
		vitals.stamina = vitals.max_stamina
		_buffs.append({"mods": {"speed_mult": wind}, "until": _clock + 5.0})
		_refresh_derived()
		_flash(Color(1.0, 0.85, 0.4), 0.45)
		Sfx.play("breath_heavy", 0.0, -3.0)


func _damage_roll(base: float, heavy: bool) -> float:
	var d := base * _attack_mult() * (1.0 + mod("damage_mult"))
	if heavy:
		d *= 1.0 + mod("heavy_damage_mult")
	if _low_hp():
		d *= 1.0 + mod("low_hp_damage_mult")
	return d


## Osumavaikutukset (taidot): myrkytys, verenvuoto raskaasta iskusta, elämänvarkaus.
func _on_hit_effects(e: Enemy, dmg: float, heavy: bool) -> void:
	var pd := mod("poison_on_hit")
	if pd > 0.0 and not e.is_dead:
		e.apply_poison(pd, 4.0 + mod("poison_duration"))
		Events.counter.emit("poison_hits", 1.0)
	var bd := mod("bleed_on_heavy")
	if heavy and bd > 0.0 and not e.is_dead:
		e.apply_poison(bd, 3.0)   # verenvuoto käyttää samaa jatkuvan vahingon mekaniikkaa
	var ls := mod("life_steal")
	if ls > 0.0:
		vitals.heal(dmg * ls)


func body_radius() -> float:
	return _body_cap.radius if _body_cap != null else 0.3


func body_height() -> float:
	return _body_cap.height if _body_cap != null else 1.0


func _can_reach(e: Enemy) -> bool:
	return Reach.can_hit(get_world_3d().direct_space_state, global_position, body_height(), e.global_position, e.body_height)


func _do_hit() -> void:
	var a := _atk
	var f := forward()
	var cos_arc := cos(deg_to_rad(a["half_arc_deg"]))
	var hit_any := false
	var strong := _atk_heavy or _atk_finisher
	# Kohteet: kevyt isku (ja päätösisku) osuu vain lähimpään; raskas isku enintään kolmeen kapeassa kaaressa (lähin täysi vahinko, muut murto-osa, ei keskeytystä).
	var cands: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		if dist > float(a["range"]) + e.body_radius:
			continue
		if dist > 0.01 and f.dot(to / dist) < cos_arc:
			continue
		if not _can_reach(e):
			continue
		cands.append({"e": e, "d": dist})
	var ambush := _ambush_foe
	_ambush_foe = null
	if ambush != null and not ambush.is_dead:
		# Väijytys osuu aina: kohde nostetaan ensimmäiseksi kaaresta ja kantamasta riippumatta (lähtöetäisyys tarkistettiin jo aloituksessa).
		var ad := ambush.global_position.distance_to(global_position)
		for c in cands.duplicate():
			if c["e"] == ambush:
				cands.erase(c)
		if ad <= float(combat.get("ambush_range", 3.3)) + 1.5:
			cands.append({"e": ambush, "d": -1.0})
		else:
			ambush = null
	else:
		ambush = null
	if ambush == null:
		for c in cands:
			if c["e"] == _atk_target:
				c["d"] = -0.5   # the pointed creature takes the blow even with another one closer in the arc
	cands.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["d"]) < float(y["d"]))
	var max_targets := int(a.get("max_targets", 99))
	if _atk_finisher:
		max_targets = 1
	for i in mini(cands.size(), max_targets):
		var e: Enemy = cands[i]["e"]
		var side := i > 0
		var dmg := _damage_roll(a["damage"], _atk_heavy)
		var is_ambush := e == ambush
		var sneak := is_ambush or _is_sneak_attack(e)   # väijytys on aina hiipimisisku, vaikka kohde ehtisi kääntyä windupin aikana
		if sneak and not side:
			dmg *= float(combat["sneak_attack_mult"]) + mod("sneak_attack_mult")
			Events.sneak_attack.emit()
		var kb := float(a["knockback"]) * (1.0 + mod("knockback_mult"))
		if side:
			dmg *= float(a.get("side_damage_frac", 0.33))
			kb *= float(a.get("side_knockback_frac", 0.4))
		if is_ambush:
			pass   # väijytys: vain hiipimisiskun kerroin (sneak_attack_mult), ei kriittistä (käyttäjä 6.12.)
		elif randf() < mod("crit_chance"):
			dmg *= 1.75 + mod("crit_mult")   # kriittinen osuma
			_flash(Color(1.0, 0.95, 0.6), 0.15)
		dmg *= _situation_mult(e)
		if sneak and not side:
			_try_silent_kill(e, dmg)
		e.take_hit(dmg, global_position, kb, strong and not side, sneak and not side, side, self)
		if e.is_dead:
			Fx.punch.emit(1.5)
			_on_kill_effects(e)
		elif _atk_heavy and not side and randf() < mod("heavy_breaks"):
			e.force_stagger()
		Events.dealt_damage.emit(dmg)
		_on_hit_effects(e, dmg, strong and not side)
		hit_any = true
	if hit_any and strong:
		Fx.punch.emit(1.0)
	# Raskas isku ja päätösisku iskevät maahan: näkyvä rengas ja tärähdys myös tyhjään
	if _atk_heavy:
		_spawn_ring(global_position + f * 1.3 + Vector3(0, 0.08, 0), float(cfg["heavy"]["ring_radius"]), Color(1.0, 0.55, 0.2))
		Fx.shake.emit(float(a["shake"]), 0.22)
	elif _atk_finisher:
		_spawn_ring(global_position + f * 1.0 + Vector3(0, 0.08, 0), 1.4, Color(1.0, 0.85, 0.4))
		Fx.shake.emit(float(a["shake"]), 0.18)
	elif hit_any:
		Fx.shake.emit(float(a["shake"]), 0.1)


## Laajeneva maarengas iskun kohdalle.
func _spawn_ring(pos: Vector3, radius: float, color: Color) -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.9
	tm.outer_radius = 1.0
	ring.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, 0.7)
	m.emission_enabled = true
	m.emission = color
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	get_parent().add_child(ring)
	ring.global_position = pos
	ring.scale = Vector3(0.3, 0.3, 0.3)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3(radius, 1.0, radius), 0.3)
	tw.parallel().tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_callback(ring.queue_free)


# --- Aktiiviset taidot ------------------------------------------------------

func _use_active(slot: int) -> void:
	if swimming:
		return
	var ids := run.skills.active_ids()
	if slot >= ids.size():
		return
	var id: String = ids[slot]
	var a: Dictionary = run.defs[id]["active"]
	if a["effect"]["type"] == "summon" and _summon != null and is_instance_valid(_summon) and not _summon.is_dead:
		_command_summon()   # already out: the same key points it at a target, free
		return
	if float(_cooldowns.get(id, 0.0)) > 0.0:
		Fx.denied.emit("slot:%d" % slot)
		return
	var mp_need := run.skills.mp_cost(id, float(a["mp"]))   # hinta halpenee osaamisen myötä
	if vitals.mp < mp_need:
		Events.message.emit("[Not enough MP.]", "warn")
		Fx.denied.emit("mp")
		return
	if vitals.stamina < float(a["stamina"]):
		Fx.denied.emit("stamina")
		return
	Fx.used.emit(slot)
	if mp_need > 0.0:
		vitals.spend_mp(mp_need)
		Events.counter.emit("mp_spent", mp_need)
	if float(a["stamina"]) > 0.0:
		vitals.spend_stamina(a["stamina"])
	_cooldowns[id] = a["cooldown"]
	Events.counter.emit("use_" + id, 1.0)
	var scale := 1.0 + float(a["scale_per_level"]) * (run.skills.level(id) - 1)
	var eff: Dictionary = a["effect"]
	match eff["type"]:
		"burst":
			_effect_burst(eff, scale)
		"buff":
			_effect_buff(eff, scale)
		"bloodlust":
			_effect_bloodlust(eff, scale)
		"fireball":
			_effect_fireball(eff, scale)
		"spit":
			_effect_spit(eff, scale)
		"root":
			_effect_root(eff, scale)
		"summon":
			_effect_summon(eff, scale)
		"spikes":
			RouteArts.earth_spikes(self, eff, scale)
		"drain":
			if not RouteArts.life_drain(self, eff, scale):
				_refund(id, mp_need, float(a["stamina"]))
		"firewall":
			RouteArts.fire_wall(self, eff, scale)
		"void_step":
			if not RouteArts.void_step(self, eff, scale):
				_refund(id, mp_need, float(a["stamina"]))
		"play_dead":
			RouteArts.play_dead(self, eff, scale)
		"prey_sight":
			_effect_prey_sight(eff, scale)
		"lunge":
			_effect_lunge(eff, scale)
		"poison_burst":
			_effect_poison_burst(eff, scale)
		"heal":
			_effect_heal(eff, scale)
		"scare":
			_effect_scare(eff, scale)
		"poison_cloud":
			_effect_poison_cloud(eff, scale)
		"decoy_noise":
			_effect_decoy_noise(eff, scale)
		"interrupt_arc":
			_effect_interrupt_arc(eff, scale)


func _make_signature_zone(at: Vector3, radius: float, half_arc: float, yaw: float, tint: Color) -> AttackZone:
	var zone := AttackZone.create(radius, half_arc)
	zone.top_level = true
	add_child(zone)
	zone.global_position = at
	zone.rotation.y = yaw
	zone.set_tint(tint)
	zone.drape(half_arc, radius, 0.1)
	return zone


func _effect_poison_cloud(eff: Dictionary, scale: float) -> void:
	var duration := float(eff["duration"])
	var at := global_position
	var space := get_world_3d().direct_space_state
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.2, at - Vector3.UP * body_height(), 1))
	if not floor_hit.is_empty():
		at = floor_hit["position"]
	var zone := _make_signature_zone(at, float(eff["radius"]), PI, 0.0, Color(0.42, 0.82, 0.26))
	SporeCloud.release(get_parent(), at, float(eff["radius"]), duration)   # the cloud itself; the faint ring under it shows its reach
	var opacity := 0.16
	zone.set_strength(opacity)
	var fade := zone.create_tween()
	fade.tween_interval(duration * 0.8)
	fade.tween_method(zone.set_strength, opacity, 0.0, duration * 0.2)
	_poison_cloud = {
		"origin": at,
		"zone": zone,
		"world": GameState.world,
		"region": GameState.world.current_region if GameState.world != null else "",
		"effect": eff,
		"scale": scale,
		"expires": _clock + duration,
		"next_pulse": _clock,
	}
	Sfx.play_at("dissolve", global_position, -4.0, 0.0, 1.3)
	_tick_poison_cloud()


func _tick_poison_cloud() -> void:
	if _poison_cloud.is_empty():
		return
	var region := GameState.world.current_region if GameState.world != null else ""
	if state == State.DEAD or _poison_cloud["world"] != GameState.world or _poison_cloud["region"] != region or _clock >= float(_poison_cloud["expires"]):
		_poison_cloud["zone"].queue_free()
		_poison_cloud.clear()
		return
	if _clock < float(_poison_cloud["next_pulse"]):
		return
	var eff: Dictionary = _poison_cloud["effect"]
	_poison_cloud["next_pulse"] = _clock + float(eff["interval"])
	var origin: Vector3 = _poison_cloud["origin"]
	var radius := float(eff["radius"])
	var space := get_world_3d().direct_space_state
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or origin.distance_to(enemy.global_position) > radius + enemy.body_radius:
			continue
		if Reach.can_hit(space, origin, 1.0, enemy.global_position, enemy.body_height):
			if not enemy.is_poisoned():
				Events.counter.emit("poison_hits", 1.0)
			enemy.apply_poison(float(eff["dps"]) * float(_poison_cloud["scale"]), float(eff["poison_duration"]))


func _effect_decoy_noise(eff: Dictionary, scale: float) -> void:
	var aim := _ground_aim(float(eff["range"]))
	var at: Vector3 = aim["land"]
	var zone := _make_signature_zone(at, 0.85, PI, 0.0, Color(0.5, 0.57, 0.95))
	var fade := zone.create_tween()
	fade.tween_method(zone.set_strength, 1.0, 0.0, 0.9)
	fade.tween_callback(zone.queue_free)
	Sfx.play_at("step_stone", at, -3.0, 0.0, 1.2)
	Awareness.broadcast(get_tree(), "noise", at, self, "", float(eff["hearing_radius"]) * scale)


func _effect_interrupt_arc(eff: Dictionary, scale: float) -> void:
	var radius := float(eff["radius"])
	facing = _yaw
	var direction := forward()
	var half_arc := deg_to_rad(float(eff["half_arc_deg"]))
	var arc := cos(half_arc)
	var zone := _make_signature_zone(global_position, radius, half_arc, facing, Color(0.9, 0.88, 0.56))
	_play("Punch_Cross", 1.7, 0.05, true)
	_anim_lock = 0.35
	Sfx.play_at("step_stone", global_position, 2.0, 0.0, 0.65)
	_noise_override = float(DataDB.balance["noise"]["combat"])
	_noise_override_t = 0.5
	var interrupted := false
	for node in get_tree().get_nodes_in_group("enemies"):
		var enemy := node as Enemy
		if enemy == null or enemy.is_dead or enemy.is_giant or enemy.state != Enemy.S.TELEGRAPH:
			continue
		var offset := enemy.global_position - global_position
		if offset.length() > radius + enemy.body_radius:
			continue
		offset.y = 0.0
		if offset.length_squared() > 0.001 and offset.normalized().dot(direction) < arc:
			continue
		if not _can_reach(enemy):
			continue
		enemy.force_stagger()
		var shove := direction * float(eff["push_speed"]) * scale * float(enemy.cfg.get("knockback_mult", 1.0))
		enemy.velocity.x = shove.x
		enemy.velocity.z = shove.z
		interrupted = true
	if interrupted:
		Fx.shake.emit(0.12, 0.18)
	var fade := zone.create_tween()
	fade.tween_method(zone.set_strength, 1.0 if interrupted else 0.55, 0.0, 0.45)
	fade.tween_callback(zone.queue_free)


func _effect_burst(eff: Dictionary, scale: float) -> void:
	var radius: float = eff["radius"]
	_play("Sword_Attack", 3.0, 0.05, true)
	_anim_lock = 0.45
	var any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		var d := global_position.distance_to(e.global_position)
		if d <= radius + e.body_radius and _can_reach(e):
			var dmg := _damage_roll(float(eff["damage"]) * scale, true)
			e.take_hit(dmg, global_position, float(eff["knockback"]) * scale, true, false, false, self)
			Events.dealt_damage.emit(dmg)
			any = true
	_noise_override = DataDB.balance["noise"]["combat"] * 1.3
	_noise_override_t = 0.8
	Fx.shake.emit(0.16, 0.3)
	_spawn_ring(global_position + Vector3(0, 0.1, 0), radius, Color(1, 0.6, 0.2))


## Myrkkypurske: lähellä olevat viholliset myrkyttyvät (jatkuva vahinko) ja saavat pienen alkuvahingon.
func _effect_poison_burst(eff: Dictionary, scale: float) -> void:
	var radius: float = eff["radius"]
	_spawn_ring(global_position + Vector3(0, 0.1, 0), radius, Color(0.4, 1.0, 0.4))
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_dead:
			continue
		if global_position.distance_to(e.global_position) <= radius + e.body_radius and _can_reach(e):
			(e as Enemy).apply_poison(float(eff["dps"]) * scale, float(eff["duration"]))
			Events.counter.emit("poison_hits", 1.0)
	_noise_override = DataDB.balance["noise"]["combat"] * 0.6
	_noise_override_t = 0.6


## Parantava taito: palauttaa HP:ta (osuus enimmäis-HP:sta).
func _effect_heal(eff: Dictionary, scale: float) -> void:
	vitals.heal(vitals.max_hp * float(eff["frac"]) * scale)
	_flash(Color(0.5, 1.0, 0.6), 0.5)


## Pelotus: lähellä olevat tavalliset viholliset pakenevat hetken (jättiläiset eivät).
func _effect_scare(eff: Dictionary, scale: float) -> void:
	var radius: float = eff["radius"]
	_spawn_ring(global_position + Vector3(0, 0.1, 0), radius, Color(0.9, 0.5, 0.2))
	Fx.shake.emit(0.12, 0.3)
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en.is_dead or en.is_giant:
			continue
		if global_position.distance_to(en.global_position) <= radius + en.body_radius:
			en.scare_from(self, float(eff["seconds"]) * scale)
	_noise_override = DataDB.balance["noise"]["combat"] * 1.4
	_noise_override_t = 0.8


func _effect_bloodlust(eff: Dictionary, scale: float) -> void:
	_effect_buff(eff, scale)
	Sfx.play("blood_rush", 0.2)
	if _lust.has("aura"):
		_lust["aura"].queue_free()
	var aura := Flipbook.spawn(self, "bloodlust_loop", body_height() * 1.2)
	aura.position = Vector3(0, body_height() * 0.5, 0)
	aura.material.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	aura.material.albedo_color = Color(0.8, 0.35, 0.35, 0.5)
	_lust = {"buff": _buffs.back(), "eff": eff, "start": _clock, "aura": aura}
	stand_up()
	if not Events.enemy_killed.is_connected(_on_lust_kill):
		Events.enemy_killed.connect(_on_lust_kill)


func _on_lust_kill(_enemy: Node) -> void:
	if _lust.is_empty():
		return
	var longest: float = float(_lust["start"]) + float(_lust["eff"]["longest"])
	_lust["buff"]["until"] = minf(float(_lust["buff"]["until"]) + float(_lust["eff"]["extend"]), longest)


## Bloodlust ends in exhaustion.
func _tick_lust() -> void:
	if _lust.is_empty() or float(_lust["buff"]["until"]) > _clock:
		return
	var eff: Dictionary = _lust["eff"]
	_lust["aura"].queue_free()
	_lust = {}
	_buffs.append({"mods": eff["exhaust"], "until": _clock + float(eff["exhaust_time"])})
	Events.message.emit("[The bloodlust drains away. You are exhausted.]", "warn")


## The enemy under or very near the crosshair.
func _aim_enemy(range_m: float, from: Vector3) -> Enemy:
	var eye := _camera.global_position
	var look := -_camera.global_transform.basis.z
	var best: Enemy = null
	var best_dot := 0.985
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead:
			continue
		var mid := e.global_position + Vector3.UP * e.body_height * 0.5
		var d := (mid - eye).normalized().dot(look)
		if d > best_dot and from.distance_to(mid) <= range_m:
			best_dot = d
			best = e
	return best


## Where the crosshair points, pulled onto an enemy that is close to it.
func _aim_point(range_m: float, from: Vector3) -> Vector3:
	var best := _aim_enemy(range_m, from)
	if best != null:
		return best.global_position + Vector3.UP * best.body_height * 0.5
	var eye := _camera.global_position
	var look := -_camera.global_transform.basis.z
	var reach := range_m + eye.distance_to(from)
	var seen := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + look * reach, 1))
	return seen["position"] if not seen.is_empty() else eye + look * reach


func _cast(range_m: float, speed: float, color: Color, light: bool) -> SkillProjectile:
	var from := global_position + Vector3.UP * body_height() * 0.75
	return _loose(_aim_point(range_m, from), speed, color, light)


## Throws a power at `to`: fire leaves the hand, venom is spat in an arc.
func _loose(to: Vector3, speed: float, color: Color, light: bool) -> SkillProjectile:
	var from := global_position + Vector3.UP * body_height() * 0.75
	var flat := Vector3(to.x - from.x, 0.0, to.z - from.z).normalized()
	if flat != Vector3.ZERO:
		facing = atan2(-flat.x, -flat.z)
		from += flat * 0.4
	stand_up()
	_play("Punch_Cross", 1.7, 0.05, true)
	_anim_lock = 0.35
	var shot := SkillProjectile.launch(get_parent(), from, to, speed, color, light)
	if light:
		shot.gather(hand_position, 0.12, to)
	else:
		shot.lob(to, 8.0)
	return shot


## Where the casting hand is right now (any of the rigs the forms use).
func hand_position() -> Vector3:
	for node in _model.find_children("*", "Skeleton3D", true, false):
		var sk := node as Skeleton3D
		if not sk.is_visible_in_tree():
			continue
		for bone in ["Hand.R", "hand_r", "mixamorig_RightHand", "mixamorig:RightHand", "RightHand"]:
			var i := sk.find_bone(bone)
			if i >= 0:
				return sk.global_transform * sk.get_bone_global_pose(i).origin
	return global_position + Vector3.UP * body_height() * 0.6 + forward() * 0.35


func _effect_fireball(eff: Dictionary, scale: float) -> void:
	var damage := (float(eff["damage"]) + run.stat("magic") * float(eff["magic_scale"])) * scale
	var ball := _cast(float(eff["range"]), float(eff["speed"]), Color(1.0, 0.45, 0.1), true)
	ball.struck.connect(func(at: Vector3, direct: Enemy) -> void: _explode_fire(at, damage, eff, direct))
	Sfx.play_at("cast_fire", global_position, 2.0, 0.0)
	_noise_override = DataDB.balance["noise"]["combat"] * 1.2
	_noise_override_t = 0.8


## Full damage only to what the ball itself strikes; the burst around it does a share. Everyone near the burst or the caster comes for you.
func _explode_fire(at: Vector3, damage: float, eff: Dictionary, direct: Enemy = null) -> void:
	var radius := float(eff["radius"])
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead:
			continue
		if (e.global_position + Vector3.UP * e.body_height * 0.5).distance_to(at) <= radius + e.body_radius:
			var dealt := damage if e == direct else damage * float(eff["splash"])
			e.take_hit(dealt, at, float(eff["knockback"]), true, false, false, self)
			Events.dealt_damage.emit(dealt)
	var reach := float(eff["alert_radius"])
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and (e.global_position.distance_to(at) <= reach or e.global_position.distance_to(global_position) <= reach):
			e.rush(float(eff["rush_s"]))
	_burst_sprite("fire_burst", at, radius * 2.4)
	SkillProjectile.flash(get_parent(), at + Vector3.UP * 0.3, Color(1.0, 0.55, 0.2))
	Sfx.play_at("burst_fire", at, 5.0, 0.0)
	Awareness.broadcast(get_tree(), "noise", at, self, "")


## A skill that found nothing to work on costs nothing.
func _refund(id: String, mp: float, stamina: float) -> void:
	_cooldowns.erase(id)
	vitals.mp = minf(vitals.max_mp, vitals.mp + mp)
	vitals.stamina = minf(vitals.max_stamina, vitals.stamina + stamina)


## Play Dead: lies still until the time runs out or the player moves, strikes or is hit.
var _feign_t := 0.0


func feign_death(seconds: float) -> void:
	_feign_t = seconds
	velocity.x = 0.0
	velocity.z = 0.0
	_play("Death01", 1.4, 0.1, true)
	_anim_lock = seconds


func is_feigning() -> bool:
	return _feign_t > 0.0


## Nests and kin calls cannot point anyone at the player right now. Striking a creature ends it (Enemy.take_hit).
func hidden_from_alarms() -> bool:
	return arrival_safe_t > 0.0 or slipped_t > 0.0 or is_feigning()


func _tick_feign(delta: float) -> void:
	if _feign_t <= 0.0:
		return
	_feign_t -= delta
	if _input_dir_world() != Vector3.ZERO or state != State.MOVE:
		_feign_t = 0.0
	if _feign_t <= 0.0:
		_anim_lock = 0.0


func _effect_root(eff: Dictionary, scale: float) -> void:
	var aimed := _aim_enemy(float(eff["range"]), global_position + Vector3.UP * body_height())
	var at: Vector3 = aimed.global_position if aimed != null else _ground_aim(float(eff["range"]))["land"]
	var radius := float(eff["radius"])
	var zone := _make_signature_zone(at, radius, PI, 0.0, Color(0.35, 0.5, 0.12))
	var fade := zone.create_tween()
	fade.tween_method(zone.set_strength, 0.8, 0.0, 0.7)
	fade.tween_callback(zone.queue_free)
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and e.global_position.distance_to(at) <= radius + e.body_radius:
			e.root(float(eff["time"]) * scale)
	stand_up()
	_play("Punch_Cross", 1.5, 0.05, true)
	_anim_lock = 0.35
	Sfx.play_at("root_burst", at, 4.0, 0.0)


func _effect_summon(eff: Dictionary, scale: float) -> void:
	var world := get_parent()
	var region: Variant = world.get("region")
	var host: Node = region if region is Node else world
	var at: Vector3 = _ground_aim(float(eff["range"]))["land"]
	var hp_value := (float(eff["hp"]) + run.stat("max_mp") * 0.5) * scale
	var damage := (float(eff["damage"]) + run.stat("magic") * float(eff["magic_scale"])) * scale
	Sfx.play_at("summon_rise", at, 3.0, 0.0)
	_summon = FireElemental.summon(host, str(region.id) if region is Node else "", self, at + Vector3(0, 0.15, 0), hp_value, damage, float(eff["time"]))
	stand_up()
	_play("Punch_Cross", 1.2, 0.05, true)
	_anim_lock = 0.45
	Sfx.play_at("swing_heavy", at, 3.0, 0.0, 0.55)


func _command_summon() -> void:
	var target := _aim_enemy(30.0, global_position + Vector3.UP * body_height())
	if target == null:
		return
	_summon.command(target)
	_burst_sprite("fire_burst", target.global_position + Vector3.UP * (target.body_height + 0.3), 0.8)


func _burst_sprite(sheet: String, at: Vector3, size: float) -> void:
	Flipbook.spawn(get_parent(), sheet, size, false, 24.0).global_position = at


func _effect_spit(eff: Dictionary, scale: float) -> void:
	var shot := _cast(float(eff["range"]), float(eff["speed"]), Color(0.45, 0.9, 0.25), false)
	Sfx.play_at("spit_venom", global_position, 0.0, 0.0)
	shot.struck.connect(func(at: Vector3, direct: Enemy) -> void:
		Sfx.play_at("splash_venom", at, 2.0, 0.0)
		if direct != null:
			var damage := float(eff["damage"]) * scale
			direct.take_hit(damage, global_position, 1.0, false, false, false, self)
			Events.dealt_damage.emit(damage)
		for n in get_tree().get_nodes_in_group("enemies"):
			var e := n as Enemy
			if e != null and not e.is_dead and (e == direct or e.global_position.distance_to(at) <= float(eff["splash"]) + e.body_radius):
				e.apply_poison(float(eff["dps"]) * scale, float(eff["duration"]))
				Events.counter.emit("poison_hits", 1.0)
		_burst_sprite("venom_splash", at, float(eff["splash"]) * 2.4))
	Sfx.play_at("swing_light", global_position, 0.0, 0.0, 1.4)


## Predator's sight: every creature within reach is marked; the mist itself shows only while that creature is out of view.
func _effect_prey_sight(eff: Dictionary, scale: float) -> void:
	var reach := float(eff["reach"]) * scale
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and global_position.distance_to(e.global_position) <= reach:
			PreyMist.show_on(e, e.body_radius, e.body_height, float(eff["time"]))
	Sfx.play("blood_rush", 0.2)


func _effect_buff(eff: Dictionary, scale: float) -> void:
	var mods := {}
	for k in eff["mods"]:
		mods[k] = float(eff["mods"][k]) * scale
	# Vahvistuksella ei ole omaa pelaajan animaatiota: päällä olevan vahvistuksen näkee hahmon värihohteesta (effect.glow) ja alkusalamasta
	var b := {"mods": mods, "until": _clock + float(eff["time"])}
	if eff.has("glow"):
		var g: Array = eff["glow"]
		b["glow"] = Color(g[0], g[1], g[2])
	_buffs.append(b)
	_refresh_derived()
	_refresh_buff_glow()
	_flash(Color(1.0, 0.7, 0.2), 0.45)


func _effect_lunge(eff: Dictionary, scale: float) -> void:
	_face_target(_pointed_enemy(7.0))
	_skill_def = {"speed": eff["speed"], "time": eff["time"], "damage": float(eff["damage"]) * scale, "knockback": float(eff["knockback"]) * scale}
	_skill_dir = forward()
	_skill_t = 0.0
	_skill_hit = false
	state = State.SKILL
	_play("Sword_Attack", 0.45 / 0.12, 0.05, true)
	_noise_override = DataDB.balance["noise"]["combat"]
	_noise_override_t = 0.5


func _tick_skill(delta: float) -> void:
	_skill_t += delta
	velocity.x = _skill_dir.x * float(_skill_def["speed"])
	velocity.z = _skill_dir.z * float(_skill_def["speed"])
	if not _skill_hit:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.is_dead:
				continue
			var to: Vector3 = e.global_position - global_position
			to.y = 0.0
			if to.length() <= 1.1 + e.body_radius and _can_reach(e):
				_skill_hit = true
				var sneak := _is_sneak_attack(e)
				var dmg := _damage_roll(_skill_def["damage"], true)
				if sneak:
					dmg *= float(combat["sneak_attack_mult"]) + mod("sneak_attack_mult")
					Events.sneak_attack.emit()
				e.take_hit(dmg, global_position, _skill_def["knockback"], true, sneak, false, self)
				Events.dealt_damage.emit(dmg)
				Fx.shake.emit(0.1, 0.2)
				break
	if _skill_t >= float(_skill_def["time"]) or _skill_hit:
		state = State.MOVE


# --- Arviointi --------------------------------------------------------------

func _appraise_target() -> Enemy:
	var cands: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if not en.is_dead and en.visible and not en.ambusher:   # a creature lying hidden in its burrow cannot be picked out (it showed a red cursor and a name through the rock)
			cands.append(e)
	return Aim.pick(_camera.global_position, -_camera.global_transform.basis.z, cands, _aim_range(16.0), get_world_3d().direct_space_state, [get_rid()]) as Enemy


func aimed_enemy() -> Enemy:
	return _appraise_target()


func _appraise() -> void:
	if _appraise_cd > 0.0:
		return
	_appraise_cd = 0.6
	var lvl := int(mod("appraisal_level"))
	if lvl <= 0:
		return
	var target := _appraise_target()
	var obj0 := _aimed_inspectable() if target == null else null
	if target == null and obj0 == null:
		Sfx.play("step_dirt", 0.3, -16.0)   # ei kohdetta: ei ikkunaa eikä tekstiä, vain hiljainen ääni siitä, että näppäin painui (oma tila on pelaajavalikossa)
		return
	var ac: Dictionary = DataDB.survival["appraise"]   # tarkkailu maksaa MP:tä, ja läheiset herkät viholliset voivat huomata sen
	var look_cost := run.skills.mp_cost("appraisal", float(ac["mp_cost"]))   # tutkiminen halpenee Arviointi-taidon osaamisen myötä
	if vitals.mp < look_cost:
		Events.message.emit(str(ac["no_mp_msg"]), "warn")
		return
	vitals.spend_mp(look_cost)
	if not run.discovered.has("first_inspect"):
		run.discovered["first_inspect"] = true
		vitals.mp = 0.0   # ensimmäinen tutkiminen vie kaikki MP (käyttäjän linja 25.11.)
		Events.message.emit("[Your first inspection drained all your strength. With practice it costs less and shows more]", "info")
	if target != null:
		_alert_near_appraise(ac)
		Events.appraisal_report.emit(target.appraise_lines(lvl))
		Events.appraised.emit(target.monster_id)
		_observed("m_" + str(target.monster_id))
	else:
		var obj := obj0
		if obj != null:
			Events.appraisal_report.emit(obj.appraise_lines(lvl))
			Events.counter.emit("appraisals", 1.0)
			_observed("o_" + str(obj.get_instance_id()))
			var entry_id: String = obj.discovery_id if obj is Landmark else ""
			run.discover("obj_" + str(obj.get("inspect_kind")), entry_id)
			return


var _observed_at: Dictionary = {}


## Tarkkailu kasvattaa: sama kohde antaa kokemusta vasta viiveen jälkeen (data/survival.json -> avoidance).
func _observed(key: String) -> void:
	var a: Dictionary = DataDB.survival["avoidance"]
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_observed_at.get(key, -1.0e9)) < float(a["observe_cooldown_s"]):
		return
	_observed_at[key] = now
	if key.begins_with("m_"):
		run.add_xp(float(a["observe_xp"]), "Watching")   # toistuva tarkkailu kasvattaa vain eläviä kohteita; esineet antavat vain löytö-XP:n
	Events.counter.emit("observations", 1.0)


## Kameran suuntaan osoitettu tutkittava kohde (esine, arkku, pesä, portti, jäänteet, maamerkki).
func _aimed_inspectable() -> Node3D:
	var cands: Array = []
	for n in get_tree().get_nodes_in_group("inspectables"):
		if n.has_method("appraise_lines"):
			cands.append(n)
	return Aim.pick(_camera.global_position, -_camera.global_transform.basis.z, cands, _aim_range(14.0), get_world_3d().direct_space_state, [get_rid()])


## Tarkkailu vie huomiota: lähellä olevat herkkänäköiset viholliset (kantama väh. alert_sight_min) voivat havahtua.
func _alert_near_appraise(ac: Dictionary) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or en.is_dead or en.dormant or en.calm_t > 0.0 or en.global_position.distance_to(global_position) > float(ac["alert_range"]):
			continue
		if float(en.cfg["sight_range"]) >= float(ac["alert_sight_min"]) and GameState.rng.randf() < float(ac["alert_chance"]):
			en.alarmed()


func _self_lines(lvl: int) -> Array:
	var lines: Array = [str(cfg["form_name"])]
	if lvl >= 2:
		lines.append("Level %d   ·   HP %d / %d   ·   MP %d / %d   ·   Stamina %d / %d" % [run.progression.level, vitals.hp, vitals.max_hp, vitals.mp, vitals.max_mp, vitals.stamina, vitals.max_stamina])
	if lvl >= 3:
		lines.append("Attack %.1f   ·   Defense %.1f   ·   Speed %.1f   ·   Magic %.1f" % [run.stat("attack"), defense_value(), run.stat("speed"), run.stat("magic")])
	if lvl >= 4:
		lines.append("Experience %d / %d   ·   Skill points %d   ·   Skills %d" % [run.progression.xp, run.progression.xp_needed(), run.progression.skill_points, run.skills.owned.size()])
	return lines


# --- Väistö -----------------------------------------------------------------

func _dodge_cost() -> float:
	return float(cfg["dodge_cost"]) * maxf(0.3, 1.0 + mod("dodge_cost_mult"))


var _breath_cd := 0.0


## Raskas hengitys, kun Stamina on lopussa; hidas hengitys levossa (data/audio.json -> breath).
## Happi: goblin ei hengitä veden alla. Ilma loppuu, kun pää on vedenpinnan alla (`balance.json` `player.air`); loppuessaan hukkuminen vahingoittaa. Pinnalla ilma palautuu nopeasti.
var air := 1.0   ## 0..1
var air_armed := false   ## ilma kuluu vasta, kun maailma on luovuttanut ohjauksen pelaajalle (ei latauksen aikana)
var _air_warn_cd := 0.0

func head_submerged() -> bool:
	return swimming and _water_y > -INF and global_position.y + float(DataDB.balance["player"]["air"]["head_height"]) < _water_y


func _tick_air(delta: float) -> void:
	if state == State.DEAD or not air_armed:
		return
	var c: Dictionary = DataDB.balance["player"]["air"]
	_air_warn_cd = maxf(0.0, _air_warn_cd - delta)
	if head_submerged():
		Events.counter.emit("swim_seconds", delta)
		air = maxf(0.0, air - delta / float(c["seconds"]) * (1.0 - clampf(mod("air_save"), 0.0, 0.8)))
		if air <= 0.0 and not immortal:
			vitals.damage(float(c["drown_dps"]) * delta)
			if vitals.is_dead():
				_die("Drowned")
		if air < float(c["warn_frac"]) and _air_warn_cd <= 0.0:
			_air_warn_cd = 3.5
			Events.message.emit("[No air! Swim up!]" if air > 0.0 else "[You are drowning! Swim up!]", "warn")
			Sfx.play("breath_heavy", 0.0, -4.0)
	else:
		air = minf(1.0, air + delta / float(c["refill_s"]))


func _tick_breath(delta: float) -> void:
	_breath_cd = maxf(0.0, _breath_cd - delta)
	if _breath_cd > 0.0 or state == State.DEAD:
		return
	var b: Dictionary = DataDB.audio["breath"]
	if resting:
		_breath_cd = float(b["rest_interval_s"])
		Sfx.play("breath_heavy", 0.0, float(b["rest_db"]))
	elif vitals.stamina < vitals.max_stamina * float(b["stamina_frac"]):
		_breath_cd = float(b["cooldown_s"])
		Sfx.play("breath_heavy", 0.0, float(b["db"]))


## Väistö ei ole käytössä alusta asti: se ansaitaan (data/survival.json -> dodge).
func dodge_known() -> bool:
	var d: Dictionary = DataDB.survival["dodge"]
	return run != null and float(run.counters.get(str(d["unlock_counter"]), 0.0)) >= float(d["unlock_gte"])


var _dodge_announced := false


func _check_dodge_unlock() -> void:
	if _dodge_announced or not dodge_known():
		return
	_dodge_announced = true
	Events.message.emit(str(DataDB.survival["dodge"]["unlock_message"]), "highlight")


func _start_dodge() -> void:
	if swimming:
		return
	if not dodge_known():
		return
	if not vitals.spend_stamina(_dodge_cost()):
		Fx.denied.emit("stamina")
		return
	var dir := _input_dir_world()
	if dir == Vector3.ZERO:
		dir = -forward()  # askel taaksepäin
	else:
		facing = atan2(-dir.x, -dir.z)
	_dodge_dir = dir
	_dodge_t = 0.0
	_last_dodge_clock = _clock
	state = State.DODGE
	_buffered = ""
	Events.dodged.emit()
	_noise_override = DataDB.balance["noise"]["combat"]
	_noise_override_t = 0.4
	_play("Roll", GoblinRig.anim_length("Roll") / (float(cfg["dodge_time"]) * 1.25), 0.05, true)


func _tick_dodge(delta: float) -> void:
	_dodge_t += delta
	var t: float = _dodge_t / float(cfg["dodge_time"])
	var s: float = cfg["dodge_speed"] * (1.0 - t * t)
	velocity.x = _dodge_dir.x * s
	velocity.z = _dodge_dir.z * s
	if _dodge_t >= cfg["dodge_time"]:
		state = State.MOVE


func is_invulnerable() -> bool:
	if OS.get_cmdline_user_args().has("--no-damage") or OS.get_environment("GORBAVE_NO_DAMAGE") == "1":
		return true
	if OS.get_cmdline_user_args().has("--godmode") or OS.get_environment("GORBAVE_GODMODE") == "1":
		return true
	return state == State.DEAD or (state == State.DODGE and _dodge_t < float(cfg["dodge_iframes"]) + mod("dodge_iframes_add"))


# --- Vahinko ----------------------------------------------------------------

var arrival_safe_t := 0.0   ## just loaded or woke after death: no creature notices the player yet (survival.json arrival.safe_s)
var slipped_t := 0.0   ## just vanished from their sight (Void Step, Play Dead): an alarm already on its way does not find the player
var immortal := false   # vain mittaustyökaluille (debug/hunt_run): isku lasketaan, mutta pelaaja ei kuole


var _slow_mult := 1.0
var _slow_until := 0.0
var _slow_len := 0.0


## Osuma hidastaa hetkeksi (esim. vihollisen syöksyhyökkäys); hidastus palaa tasaisesti viimeisen 40 % aikana.
func apply_slow(mult: float, secs: float) -> void:
	_slow_mult = clampf(mult, 0.2, 1.0)
	_slow_len = maxf(secs, 0.01)
	_slow_until = Time.get_ticks_msec() / 1000.0 + secs


func _slow_factor() -> float:
	var left := _slow_until - Time.get_ticks_msec() / 1000.0
	if left <= 0.0:
		return 1.0
	return lerpf(1.0, _slow_mult, clampf(left / (_slow_len * 0.4), 0.0, 1.0))


## Vihollisen iskun odotettu vahinko tähän pelaajaan (puolustus ja vähimmäisvahinko huomioiden): iskun vaara-alue näytetään vain, jos se on yli 5 % enimmäis-HP:stä.
func expected_damage(amount: float) -> float:
	return maxf(amount / _defense_mult(), amount * float(combat["min_damage_taken_mult"]))


var _interrupt_free_msec := 0   ## hits before this time still hurt but do not stagger or push (7.12.2026: at least `interrupt_gap_s` of free time between interruptions)
var last_hurt_msec := -100000   ## viimeisin osuma (tallennus ei tapahdu heti taistelun jälkeen)


func take_hit(amount: float, from_pos: Vector3, knockback: float, source: String, type: String = "physical", can_interrupt: bool = true) -> void:
	stand_up()
	if _feign_t > 0.0:
		_feign_t = 0.0
		_anim_lock = 0.0
	last_hurt_msec = Time.get_ticks_msec()
	if immortal:
		Events.took_damage.emit(type, amount)
		return
	if is_invulnerable():
		if state == State.DODGE:
			Events.avoided_hit.emit()
			DamageNumber.spawn(get_parent(), global_position + Vector3(0, 1.7, 0), "Dodge", "avoid")
		return
	if evo_phase == EvoPhase.CROUCH or evo_phase == EvoPhase.CHARGE:
		_evolution_interrupted(from_pos)   # isku rikkoo kotelon: ei vahinkoa, vaan keskeytys
		return
	if resting and evolving == "":
		_end_rest(float(DataDB.survival["rest"]["ambush_keep"]))
		amount *= lerpf(float(DataDB.survival["rest"]["sleep_crit_mult"]), 1.0, clampf(mod("sleep_crit_resist"), 0.0, 0.8))   # nukkuvaan osuu kriittinen isku
		DamageNumber.spawn(get_parent(), global_position + Vector3(0, 2.1, 0), "Critical!", "taken")
	GameState.note_noise(global_position)
	var final := amount / _defense_mult()
	final = maxf(final, amount * float(combat["min_damage_taken_mult"]))
	vitals.damage(final)
	var lethal := vitals.is_dead()
	if not lethal:
		_on_hurt_effects()
	if not lethal:
		Events.took_damage.emit(type, final)   # tappava isku ei kerrytä taitoja: tason nousun täysparannus herätti pelaajan henkiin
	DamageNumber.spawn(get_parent(), global_position + Vector3(0, 1.7, 0), DamageNumber.fmt(final), "taken")
	Fx.shake.emit(0.12, 0.25)
	Fx.hurt.emit(from_pos - global_position, final / maxf(run.stat("max_hp"), 1.0))
	# Raskaan iskun lataus on panssaroitu: osuma ei keskeytä, mutta vahinko menee läpi.
	var armored := state == State.ATTACK and _atk_heavy and bool(_atk.get("armor_windup", false)) and _atk_t < float(_atk["windup"]) + 0.08
	var free := (Time.get_ticks_msec() < _interrupt_free_msec or not can_interrupt) and not lethal   # a recent interruption, or a basic hit from a weaker enemy: it hurts but neither staggers nor pushes
	var away := global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -forward()
	var kb := knockback * (float(_atk["armor_knockback_mult"]) if armored else 1.0)
	if not free:
		velocity.x = away.x * kb
		velocity.z = away.z * kb
		_eat_target = null
	_flash(Color(1, 0.2, 0.1))
	if lethal:
		_die(source)
		return
	if armored or free:
		return
	_interrupt_free_msec = Time.get_ticks_msec() + int((float(cfg["stagger_time"]) + float(cfg.get("interrupt_gap_s", 1.0))) * 1000.0)
	state = State.STAGGER
	_play("Hit_Chest", 1.0, 0.04, true)
	_stagger_t = 0.0
	_buffered = ""


func _tick_stagger(delta: float) -> void:
	_stagger_t += delta
	velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
	if _stagger_t >= cfg["stagger_time"]:
		state = State.MOVE


func _die(source: String) -> void:
	state = State.DEAD
	_play("Death01", 1.3, 0.08, true)
	Events.player_died.emit(source)


## Materiaalin emissioväri: voimakkuus on värissä (kerroin pysyy 1:ssä, jotta oma täytehohto eli emissiotekstuuri ei muutu).
func _glow_color() -> Color:
	var mult := 0.9 if _glow_emission != _form_glow else 0.12
	return Color(_glow_emission.r * mult, _glow_emission.g * mult, _glow_emission.b * mult)


## Päällä olevan vahvistuksen hohde: hahmon materiaalien emissio pysyy värillisenä, kunnes vahvistus päättyy.
func _refresh_buff_glow() -> void:
	var c := _form_glow
	for b in _buffs:
		if b.has("glow"):
			c = (b["glow"] as Color) * 0.45
	_glow_emission = c
	for m in _mats:
		m.emission_enabled = c != Color.BLACK
		m.emission = _glow_color()
		m.emission_energy_multiplier = 1.0
	_apply_self_fill()


## Altistuksen mittaus (4 kertaa sekunnissa): vaakasäteet ympäri vyötärön korkeudelta.
func _update_exposure(delta: float) -> void:
	_exposure_t -= delta
	if _exposure_t > 0.0:
		return
	var ec: Dictionary = DataDB.balance["world"]["exposure"]
	_exposure_t = float(ec["update_s"])
	var n := int(ec["rays"])
	var len := float(ec["ray_len"])
	var from := global_position + Vector3(0, 0.6, 0)
	var space := get_world_3d().direct_space_state
	var lens: Array = []
	for i in n:
		var a := TAU * float(i) / float(n)
		var to := from + Vector3(cos(a), 0, sin(a)) * len
		var q := PhysicsRayQueryParameters3D.create(from, to, 1)
		var hit := space.intersect_ray(q)
		lens.append(len if hit.is_empty() else from.distance_to(hit["position"] as Vector3))
	exposure = Detection.exposure(lens, ec)


func _on_enemy_killed_heal(_e: Node) -> void:
	var h := mod("heal_on_kill")
	if h > 0.0 and state != State.DEAD:
		vitals.heal(vitals.max_hp * h)   # taito: kaadosta palautuu osuus enimmäis-HP:sta


func _note_combat(_a = null, _b = null) -> void:
	Player.last_combat_s = Time.get_ticks_msec() / 1000.0


func _flash(color: Color, dur: float = 0.25) -> void:
	for m in _mats:
		m.emission_enabled = true
		m.emission = color
		var tw := create_tween()
		tw.tween_property(m, "emission", _glow_color(), dur)


# --- Visuaalit --------------------------------------------------------------

func _on_shake(amount: float, duration: float) -> void:
	_shake_amount = maxf(_shake_amount, amount)
	_shake_time = maxf(_shake_time, duration)


func _update_visuals(delta: float) -> void:
	_anim_lock = maxf(0.0, _anim_lock - delta)
	_tick_feign(delta)
	if state != State.DEAD:
		_model.rotation.y = lerp_angle(_model.rotation.y, facing, minf(1.0, 18.0 * delta))
		var own_swim := swimming and _em != null and _em.has_anim("swim")   # mallin omat uinti-animaatiot hoitavat asennon
		_model.rotation.x = lerp_angle(_model.rotation.x, deg_to_rad(-62.0) if swimming and not own_swim else 0.0, minf(1.0, 7.0 * delta))   # uidessa vartalo vaakaan (eteenpäin kallistunut uintiasento)
	if state == State.MOVE and _anim_lock <= 0.0 and not resting:
		var hs := Vector2(velocity.x, velocity.z).length()
		if swimming and _em != null and _em.has_anim("swim"):
			_play("Swim_Fwd" if hs >= 0.3 else "Swim_Idle", 1.0, 0.25)
		elif hs < 0.3:
			_play("Crouch_Idle" if sneaking else "Idle", 1.0, 0.2)
		elif sneaking:
			_play("Crouch_Fwd", clampf(hs / (1.1 * MODEL_SCALE / 0.62), 0.5, 2.0), 0.2)
		elif sprinting:
			_play("Sprint", clampf(hs / 3.9, 0.6, 1.8), 0.15)
		else:
			_play("Jog_Fwd", clampf(hs / 2.4, 0.6, 1.8), 0.15)


## Pimeänäön katsesuuntavalo taidon mukaan (intro kutsuu tätä myös pelaajan ollessa pois käytöstä, jotta kuva on sama kuin pelin ensimmäinen kuva).
func sync_vision_light() -> void:
	if _vision_light != null:
		_vision_light.light_energy = maxf(0.0, mod("night_vision") - float(DataDB.balance["world"].get("vision_floor", 0.0))) * float(DataDB.balance["world"].get("vision_light", 0.9))


func _process(delta: float) -> void:
	_update_light(delta)
	sync_vision_light()
	# Kamera seuraa pehmeästi; etäisyys ja korkeus skaalautuvat hahmon koon mukaan (evoluutio kasvattaa niitä sulavasti)
	var cp := _cam_params()
	var rs := minf(1.0, float(DataDB.balance["camera"]["resize_speed"]) * delta)
	_update_rest_fade(delta)
	_cam_extra = lerpf(_cam_extra, _big_enemy_extra(), minf(1.0, float(DataDB.balance["camera"]["big_enemy"]["speed"]) * delta))
	_update_zoom(delta)
	_update_exposure(delta)
	if _show.is_empty():
		_cam_dist = lerpf(_cam_dist, float(cp["distance"]) + _cam_extra, rs)
		_cam_h = lerpf(_cam_h, float(cp["height"]) + _cam_extra * float(DataDB.balance["camera"]["big_enemy"]["height_frac"]), rs)
	else:   # evoluution aikana kamera väistyy vain sen verran, että isompikin muoto mahtuu kuvaan; muoton vaihtuminen ei muuta kuvakulmaa
		_cam_dist = lerpf(_cam_dist, _show_dist, rs)
		_cam_h = lerpf(_cam_h, _show_h, rs)
	var target := global_position + Vector3(0, _cam_h, 0)
	# pivot ei saa nousta matalan katon yläpuolelle kallion sisään: säde vyötäröltä pivotiin
	var pq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), target + Vector3(0, 0.2, 0), 1)
	var ph := get_world_3d().direct_space_state.intersect_ray(pq)
	if not ph.is_empty():
		var ceiling := (ph["position"] as Vector3).y
		target.y = minf(target.y, maxf(ceiling - 0.25, minf(global_position.y + _head_top + 0.05, ceiling - 0.1)))   # matalassakin tilassa tähtäin pysyy pään yllä, jos kattoon mahtuu
	_cam_pivot.global_position = _cam_pivot.global_position.lerp(target, minf(1.0, float(DataDB.balance["camera"]["follow_speed"]) * delta))
	if _settle_cam:
		_pitch = move_toward(_pitch, SETTLE_PITCH, 1.4 * delta)
		_settle_cam = not is_equal_approx(_pitch, SETTLE_PITCH)
	if _look_point != null:
		var to: Vector3 = (_look_point as Vector3) - _camera.global_position
		var k := minf(1.0, 5.0 * delta)
		_yaw = lerp_angle(_yaw, atan2(-to.x, -to.z), k)
		_pitch = lerpf(_pitch, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.7, 0.2), k)
		facing = lerp_angle(facing, _yaw, k)
		_settle_cam = false
		_look_left -= delta
		if _look_left <= 0.0:
			_look_point = null
	_update_show_cam(delta)
	_cam_pivot.rotation = Vector3(_pitch, _yaw, 0)
	_spring.spring_length = _clear_cam_dist() * lerpf(1.0, float(_show.get("cam_dist_mult", 1.0)), smoothstep(0.0, 1.0, _show_cam))

	_update_camera_shake(delta)


func _update_camera_shake(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time -= delta
		var a := _shake_amount * clampf(_shake_time / 0.25, 0.0, 1.0) * Settings.get_value("camera_shake")
		_camera.h_offset = randf_range(-a, a)
		_camera.v_offset = randf_range(-a, a)
		if _shake_time <= 0.0:
			_shake_amount = 0.0
			_camera.h_offset = 0.0
			_camera.v_offset = 0.0


## Kameran etäisyys ilman kallion sisään menoa: säde pivotista kameraan. Jousivarren pallonmuoto ei havaitse seinää, jos pivot on alle 0,3 m päässä
## kalliosta (matala ulkoneva katto pään yllä): pallo alkaa törmäyksen sisältä eikä osu mihinkään, ja kamera päätyi kiven sisään (F8 18:29:19).
## Zoom-tila (tarkka katselu): pidettävä näppäin, kiinteä fov ja kameran siirto eteenpäin; ei taistelussa.
func zoom_allowed() -> bool:
	if state != State.MOVE or run == null or _talking():
		return false
	return true


func _is_hunted() -> bool:
	return _hunted_cache


func _refresh_hunted() -> void:
	_hunted_cache = false
	for e in get_tree().get_nodes_in_group("enemies"):
		if (e as Enemy).is_aware_of_player():
			_hunted_cache = true
			return


func _update_zoom(delta: float) -> void:
	_hunted_timer -= delta
	if _hunted_timer <= 0.0:
		_hunted_timer = 0.15
		_refresh_hunted()
	var zc: Dictionary = DataDB.balance["camera"]["zoom"]
	var want := Input.is_action_pressed("zoom") and zoom_allowed()
	_zoom_t = move_toward(_zoom_t, 1.0 if want else 0.0, float(zc["lerp_speed"]) * delta)   # lukitus kesken zoomin: kuva palaa pehmeästi
	_zoom_s = _zoom_t * _zoom_t * (3.0 - 2.0 * _zoom_t)
	_punch = move_toward(_punch, 0.0, maxf(_punch * 9.0, 4.0) * delta)
	_camera.fov = lerpf(float(DataDB.balance["camera"]["fov"]), float(zc["fov"]), _zoom_s) - _punch
	_look_side_s = move_toward(_look_side_s, look_side, 1.6 * delta)
	_camera.position.x = float(zc["shoulder"]) * _zoom_s + _look_side_s * (1.0 - _zoom_s)   # olan yli: kamera siirtyy sivuun, ettei hahmon pää peitä kuvaa


## Hiiren herkkyyden kerroin: nykyinen fov suhteessa normaaliin.
func _zoom_sens_factor() -> float:
	if _camera == null:
		return 1.0
	return _camera.fov / maxf(float(DataDB.balance["camera"]["fov"]), 1.0)


## Tähtäyksen kantama: zoomatessa kauemmas.
func _aim_range(base: float) -> float:
	return maxf(base, float(DataDB.balance["camera"]["zoom"]["aim_range"])) if _zoom_t > 0.5 else base


func _clear_cam_dist() -> float:
	var from := _cam_pivot.global_position
	var dir := _cam_pivot.global_transform.basis.z.normalized()
	var dist := maxf(_cam_dist - float(DataDB.balance["camera"]["zoom"]["forward"]) * _zoom_s, 0.6)   # zoom siirtää kameraa eteenpäin
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * (dist + CAM_MARGIN), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return dist
	return clampf(from.distance_to(hit["position"] as Vector3) - CAM_MARGIN, 0.05, dist)


const CAM_MARGIN := 0.4


## Kameran lisäetäisyys: iso olento lähellä (koko selvästi pelaajaa isompi) siirtää kameraa kauemmas, jotta olento ei peitä koko kuvaa. Kasvaa lähestyttäessä, ei portaittain.
func _big_enemy_extra() -> float:
	var bc: Dictionary = DataDB.balance["camera"]["big_enemy"]
	var mine := maxf(1.4 * _form_scale(), 0.5)
	var best := 0.0
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null or e.is_dead or e.dormant:
			continue
		var sz := maxf(float(e.cfg["height"]), 2.0 * float(e.cfg["radius"])) * float(e.cfg.get("scale", 1.0))
		var ratio := sz / mine
		if ratio <= float(bc["ratio_start"]):
			continue
		var d := global_position.distance_to(e.global_position)
		var w := clampf(1.0 - (d - sz) / float(bc["radius"]), 0.0, 1.0)
		best = maxf(best, minf((ratio - float(bc["ratio_start"])) * float(bc["dist_per_ratio"]), float(bc["max_extra_dist"])) * w)
	return best


# --- Syöminen ---------------------------------------------------------------

func _nearest_pickup(max_dist: float) -> Pickup:
	var best: Pickup = null
	var best_d := max_dist
	for n in get_tree().get_nodes_in_group("pickups"):
		var d := global_position.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


## HUD:n kehote: mitä E tekisi juuri nyt.
func interact_prompt() -> String:
	if state != State.MOVE:
		return ""
	if _ambush_candidate() != null:
		return "[RMB] Ambush"
	var ch := _nearest_interactable(2.2)
	if ch != null:
		return ch.prompt()
	var pk := _nearest_pickup(2.2)
	if pk == null:
		var m := _nearest_member(4.0)
		var fighting := _is_hunted() or Time.get_ticks_msec() / 1000.0 - Player.last_combat_s < 8.0
		if m != null and m.attitude() != "hostile" and not fighting and not sneaking:   # hiipiessä ei lahja-/uhkauskehotetta (käyttäjä 6.12.)
			var s := "[G] Gift   [H] Threaten"
			return "%s (%s)
%s" % [str(Factions.cfg()["factions"][m.faction_id()]["name"]), _attitude_fi(m.attitude()), s]
		return ""
	if pk.is_equipment():
		return "[E] Pick up: %s" % pk.display_name()
	if str(pk.item_id) == "mineral":
		return "[E] Gnaw: %s   [T] Keep" % pk.display_name()
	return ("[E] Eat: %s   [T] Carry" if pk.source != null else "[E] Eat: %s   [T] Keep") % pk.display_name()  # sama ruumiille ja esineille


# --- Pitotoiminnot (kätkön kaivaminen, laatan siirto): E pidetään pohjassa ----------------------

var _hold_target: Node3D
var _hold_t := 0.0
var _hold_total := 0.0
var _hold_noise_t := 0.0
var _hold_hp := 0.0
var _hold_done_for: Node3D


func start_hold(target: Node3D, seconds: float) -> void:
	_hold_target = target
	_hold_t = 0.0
	_hold_total = seconds
	_hold_noise_t = 0.0
	_hold_hp = vitals.hp
	velocity.x = 0.0
	velocity.z = 0.0


func holding_done(target: Node3D) -> bool:
	return _hold_done_for == target


## 0..1, tai -1 kun mitään ei pidetä (HUD:n etenemispalkki).
func hold_progress() -> float:
	return -1.0 if _hold_target == null else clampf(_hold_t / _hold_total, 0.0, 1.0)


## Keskeytyy: E irti, liike, väistö, hyppy tai osuma. Ääni toistuu pidon aikana, ja lähellä olevat tulevat katsomaan.
func _tick_hold(delta: float) -> void:
	if _hold_target == null:
		return
	if not is_instance_valid(_hold_target) or state != State.MOVE or not Input.is_action_pressed("interact") or vitals.hp < _hold_hp - 0.5 \
			or Input.get_vector("move_left", "move_right", "move_forward", "move_back") != Vector2.ZERO or Input.is_action_pressed("jump"):
		_hold_target = null
		return
	_hold_t += delta
	_hold_noise_t -= delta
	var st := _hold_target as Stash
	if st != null and _hold_noise_t <= 0.0:
		_hold_noise_t = float(Stash.cfg()["noise_every_s"])
		st.work_noise(self)
	if _hold_t >= _hold_total:
		var t := _hold_target
		_hold_target = null
		_hold_done_for = t
		t.interact(self)
		_hold_done_for = null


func _try_eat() -> void:
	var ch := _nearest_interactable(2.2)
	if ch != null:
		ch.interact(self)
		return
	var pk := _nearest_pickup(2.2)
	if pk == null:
		return
	if pk.is_equipment():
		run.equipment.add_item(pk.item_id)
		Events.message.emit("[You found gear: %s. Open Tab to equip it.]" % pk.display_name(), "highlight")
		Feel.fly_to(pk, self, body_height() * 0.6)
		Sfx.play("pickup_item", 0.05)
		pk.consume()
		return
	_eat_size = pk.meal_size()
	_eat_time = pk.meal_duration()
	var noisy := float(DataDB.survival["heavy_eating"]["noise_mult"]) if _eat_time > 2.0 else 1.0
	_noise_override = float(DataDB.survival["hunt"]["eat_noise"]) * noisy   # syöminen kuuluu (valosta riippumatta)
	_noise_override_t = _eat_time + 0.4
	_eat_target = pk
	_eat_t = 0.0
	state = State.EAT
	var to := pk.global_position - global_position
	to.y = 0.0
	if to.length() > 0.05:
		facing = atan2(-to.x, -to.z)
	_play("Interact", GoblinRig.anim_length("Interact") / _eat_time, 0.1, true)


## A meal is left like a sleep is: by moving, attacking, dodging, jumping or pressing the same key again. Only a new press counts, so a
## direction still held from walking up to the food does not drop it at once. The food stays where it is.
func _cancel_eating() -> bool:
	var pressed := ["move_left", "move_right", "move_forward", "move_back", "attack_light", "attack_heavy", "dodge", "jump", "interact"] \
		.filter(func(a: String) -> bool: return Input.is_action_just_pressed(a))
	if pressed.is_empty():
		return false
	_eat_target = null
	_noise_override_t = 0.0
	_anim_lock = 0.0
	state = State.MOVE
	if "dodge" in pressed:
		_start_dodge()
	elif "attack_light" in pressed:
		_start_attack("light")
	elif "attack_heavy" in pressed:
		_start_attack("heavy", _ambush_candidate())
	return true


func _tick_eat(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
	if _eat_t > 0.0 and _cancel_eating():
		return
	_eat_t += delta
	if _eat_target == null or not is_instance_valid(_eat_target):
		state = State.MOVE
		return
	if _eat_t >= _eat_time:
		var fam := _eat_target.meal_family()
		var he: Dictionary = DataDB.survival["heavy_eating"]
		var hm := float(he["hunger_mult"].get(_eat_size, 1.0))
		var result := run.eat(_eat_target.item_id, fam, hm)
		if not result.is_empty():
			var healed_from := vitals.hp
			vitals.heal(float(result["heal"]) * (1.0 + mod("eat_heal_mult")))
			if vitals.hp - healed_from >= 0.5:
				DamageNumber.spawn(get_parent(), global_position + Vector3(0, body_height() + 0.3, 0), "+" + DamageNumber.fmt(vitals.hp - healed_from), "heal")
			Events.ate.emit()
			if _eat_size != "":
				run.add_counter("heavy_meals", 1.0)
			var fx: Dictionary = he["family_effects"].get(fam, {})
			if not fx.is_empty():
				_effect_buff(fx, hm)
				Events.message.emit(str(he["msg_effect"]), "info")
		if _eat_target == _carry:
			_carry = null
		_eat_target.consume()
		_eat_target = null
		state = State.MOVE


# --- Muoto ja ulkoasu ---------------------------------------------------------

## Törmäyskapseli seuraa muodon kokoa (iso muoto ei mahdu ahtaisiin rakoihin, pieni mahtuu); koko 1,0 = perusmuoto.
func _update_body_size() -> void:
	if _body_cap == null:
		return
	var sc := clampf(_form_scale(), 0.7, 2.0)
	_body_cap.radius = 0.3 * sc
	_body_cap.height = 1.0 * sc
	_body_shape.position.y = 0.5 * sc


func _apply_form() -> void:
	var f: Dictionary = run.forms[run.form_id]
	if _hood != null:
		_hood.clear()   # kangas pois muodon materiaalien keruun ajaksi; rakentuu uudelle muodolle heti perään
	_update_body_size()
	# muodolla on oma malli: se on sellaisenaan valmis, eikä vanhan goblin-rigin sävyä, hehkua, lisäosia tai skaalaa sovelleta
	var ap: Dictionary = {} if f.has("model") else f["appearance"]
	GoblinRig.set_posture(_model, Posture.for_form(run.form_id), _model_ready_once == false)
	_model_ready_once = true
	GoblinRig.apply_appearance(_model, ap, MODEL_SCALE)
	var g: Variant = ap.get("glow")
	_form_glow = Color(g[0], g[1], g[2]) if g is Array else Color.BLACK
	_glow_emission = _form_glow
	_refresh_buff_glow()
	_apply_form_model(f)
	_apply_skin(f)
	_measure_head()


## Muodon oma ihotekstuuri (evolutions.json `skin`, tools/assets/make_player_skin.py); ilman sitä alkuperäinen palautetaan. Vain pelaajan materiaalikopiot muuttuvat.
func _apply_skin(f: Dictionary) -> void:
	var path := str(f.get("skin", ""))
	var changed := false
	for m in _mats:
		var sm := m as StandardMaterial3D
		if sm == null:
			continue
		if not sm.has_meta("orig_albedo"):
			sm.set_meta("orig_albedo", sm.albedo_texture)
		var tex: Texture2D = load(path) if path != "" else sm.get_meta("orig_albedo") as Texture2D
		if sm.albedo_texture != tex:
			sm.albedo_texture = tex
			changed = true
	if changed:
		_apply_self_fill()   # heikko oma hohto lasketaan uudesta väristä


## Muodon oma 3D-malli (evolutions.json `model`, models.json): vaihtaa goblin-rigin tilalle Meshy-mallin; animaatiot kulkevat `_play`n kautta.
var _em: EnemyModel
var _em_id := ""
var _hidden_goblin: Array = []

const ANIM_MAP := {"Swim_Idle": "swim_idle", "Swim_Fwd": "swim", "Idle": "idle", "Crouch_Idle": "crouch_idle", "Crouch_Fwd": "crouch", "Jog_Fwd": "jog", "Sprint": "sprint", "Sword_Attack": "telegraph", "Punch_Cross": "punch", "Roll": "roll", "Hit_Chest": "hit", "Death01": "death", "Interact": "interact"}


func _apply_form_model(f: Dictionary) -> void:
	var mid := str(f.get("model", ""))
	if mid != "" and not DataDB.models.has(mid):
		mid = ""
	var key := mid + (":" + str(f["like_species"]) if f.has("like_species") else "")
	if key != _em_id:
		_em_id = key
		if _em != null:
			_em.root.queue_free()
			_em = null
		if mid != "":
			_em = EnemyModel.for_form(f)
			_model.add_child(_em.root)
			if not _em.mats.is_empty():
				_mats = _em.mats
		else:
			_mats = GoblinRig.materials(_model)
		_apply_self_fill()
	if _em != null:
		_em.root.scale = Vector3.ONE * (_em.base_scale / maxf(_model.scale.x, 0.001))   # goblin-rigin juuren skaala (koko x muoto) kumotaan: mallin oma koko ratkaisee
		_em.play("idle")
	# goblin-rigin omat meshit piiloon vain muodon mallin ajaksi (palautetaan vain ne, jotka piilotettiin)
	for mi in _hidden_goblin:
		if is_instance_valid(mi):
			(mi as Node3D).visible = true
	_hidden_goblin.clear()
	if _em != null:
		for mi in _model.find_children("*", "MeshInstance3D", true, false):
			if not _em.root.is_ancestor_of(mi) and (mi as Node3D).visible:
				(mi as Node3D).visible = false
				_hidden_goblin.append(mi)


## Animaatio: goblin-rigin nimillä; muodon oma malli saa vastaavan loogisen animaation (puuttuva animaatio jää väliin).
func _play(anim: String, speed: float = 1.0, blend: float = 0.12, force: bool = false, start: float = 0.0) -> void:
	if _em == null:
		GoblinRig.play(_ap, anim, speed, blend, force, start)
		return
	var logical: String = ANIM_MAP.get(anim, "idle")
	if logical == "hit" and not _em.has_anim("hit"):
		return
	if not _em.has_anim(logical):
		logical = {"crouch_idle": "idle", "crouch": "walk", "punch": "telegraph", "roll": "sprint", "interact": "idle"}.get(logical, logical)   # mallit ilman omaa vastaavaa animaatiota
	_em.play(logical, speed * float(_em.def.get("anim_speed", {}).get(logical, 1.0)), blend, force, start)


## Sama asento ja ulkoasu toiselle goblin-mallille (intron hahmo on täsmälleen pelaajan näköinen, kun intro päättyy).
func apply_form_to(model: Node3D) -> void:
	if run == null or not run.forms.has(run.form_id):
		return
	GoblinRig.set_posture(model, Posture.for_form(run.form_id), true)
	var f: Dictionary = run.forms[run.form_id]
	GoblinRig.apply_appearance(model, {} if f.has("model") else f["appearance"], MODEL_SCALE)


func _on_evolved(_form_id: String) -> void:
	var from_scale := _model.scale
	_apply_form()
	var to_scale := _model.scale
	_model.scale = from_scale * 0.7
	var tw := create_tween()
	tw.tween_property(_model, "scale", to_scale * 1.15, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_model, "scale", to_scale, 0.2)
	_flash(Color(1.0, 0.9, 0.5), 0.8)
	Fx.shake.emit(0.2, 0.4)
	_refresh_derived()
	vitals.heal_fraction(0.6)


## Ilmassa leijuvia pölyhiukkasia: valaistuina ne tuovat syvyyttä, pimeässä ne eivät näy.
func _add_dust() -> void:
	var p := GPUParticles3D.new()
	p.amount = 60
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-12, -3, -12), Vector3(24, 8, 24))
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(10, 2.0, 10)
	pm.gravity = Vector3(0, -0.01, 0)
	pm.direction = Vector3(0.3, 0.1, 0.2)
	pm.spread = 180.0
	pm.initial_velocity_min = 0.03
	pm.initial_velocity_max = 0.14
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.25
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.025, 0.025)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.85, 0.8, 0.7, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	q.material = m
	p.draw_pass_1 = q
	p.position = Vector3(0, 1.4, 0)
	add_child(p)


## Lähin käyttökelpoinen kohde (arkku yms.), jolla on vielä tekemistä.
func _nearest_interactable(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for n in get_tree().get_nodes_in_group("interactables"):
		if n.has_method("prompt") and n.prompt() == "":
			continue
		if n.has_method("visible_to") and not n.visible_to(self):
			continue
		var at := (n as Node3D).global_position
		if n.has_method("focus_point"):
			at = n.focus_point()   # an opening is used at its dark part, not at its origin
			if n.has_method("seen_from") and not n.seen_from(self):
				continue
		var d := global_position.distance_to(at)
		if n.has_method("focus_point"):
			d = Vector2(at.x - global_position.x, at.z - global_position.z).length() + maxf(0.0, absf(at.y - global_position.y) - 1.8)
		var reach: Variant = n.get("reach")
		var limit := float(reach) if reach != null else max_dist
		if d < limit and d < best_d:
			best_d = d
			best = n
	return best


# --- Askeläänet ---------------------------------------------------------------------

var _step_dist := 0.0


func _tick_footsteps(delta: float) -> void:
	_sync_hood()
	if swimming and state != State.DEAD:
		var sv := Vector2(velocity.x, velocity.z).length()
		_swim_step += sv * delta
		if _swim_step >= 1.1:
			_swim_step = 0.0
			Sfx.play("step_water", 0.1, -10.0)
		return
	if not is_on_floor() or state == State.DEAD:
		return
	var hs := Vector2(velocity.x, velocity.z).length()
	if hs < 0.6:
		_step_dist = 0.0
		return
	_step_dist += hs * delta
	var stride := 1.2 if sneaking else (2.2 if sprinting else 1.6)
	if _step_dist >= stride:
		_step_dist = 0.0
		Sfx.play("step_" + Audio.surface_for(GameState.world.current_region if GameState.world != null else ""), 0.1, -14.0 if sneaking else (-2.0 if sprinting else -7.0))


## Pelaajan isku osuu lähellä olevaan pesään (tuhoutuvat kohteet).
# --- Ryhmittymät: lahjat, uhkailu, seuraajat (ei-sanallinen vuorovaikutus) ------------------------

var _threat_cd := 0.0


func _attitude_fi(a: String) -> String:
	return {"allied": "ally", "friendly": "friendly", "neutral": "indifferent", "hostile": "hostile"}.get(a, a)


## Lähin ryhmittymän jäsen (elävä, ei pomo).
func _nearest_member(max_dist: float) -> Enemy:
	var best: Enemy = null
	var best_d := max_dist
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or en.is_dead or en.is_giant or en.guard_mode or en.faction_id() == "" or not Ecology.is_social(en.monster_id):
			continue
		var d := global_position.distance_to(en.global_position)
		if d < best_d:
			best_d = d
			best = en
	return best


## Ota syötävä talteen lahjoiksi (T).
func _try_stash() -> void:
	if _carry != null:
		_drop_carry()
		return
	var pk := _nearest_pickup(2.2)
	if pk == null or pk.is_equipment():
		return
	if pk.source != null:
		_try_carry(pk)   # ruho kannetaan tai raahataan (ei pussiin)
		return
	run.pouch[pk.item_id] = int(run.pouch.get(pk.item_id, 0)) + 1
	var what: String = ("Meat (%s)" % pk.display_name()) if pk.source != null else pk.display_name()
	Events.message.emit("[Kept: %s. In pouch: %d.]" % [what, int(run.pouch[pk.item_id])], "info")
	Feel.fly_to(pk, self, body_height() * 0.6)
	Sfx.play("pickup_item", 0.05)
	pk.consume()  # ruumis hupenee, esine poistuu


## Anna lahja lähimmälle jäsenelle (G): nostaa ryhmittymän mainetta, ellei se ole vihamielinen.
func _try_gift() -> void:
	var m := _nearest_member(4.0)
	if m == null:
		return
	if m.attitude() == "hostile":
		Events.message.emit("[Gift refused. The hostile will not accept it.]", "warn")
		return
	var diet: Array = Ecology.species(m.monster_id).get("diet", [])
	var item := ""
	for id in run.pouch:
		if int(run.pouch[id]) > 0 and (str(id) in diet or (str(id) == "raw_meat" and "corpse" in diet)):
			item = str(id)
			break
	if item == "":
		for id in run.pouch:
			if int(run.pouch[id]) > 0:
				item = str(id)
				break
	if item == "":
		Events.message.emit("[Nothing to give. Keep some food (T).]", "warn")
		return
	run.pouch[item] = int(run.pouch[item]) - 1
	if int(run.pouch[item]) <= 0:
		run.pouch.erase(item)
	var g: Dictionary = DataDB.factions["gift"]
	var matches := item in diet or (item == "raw_meat" and "corpse" in diet)
	var gain := float(g["match_diet"]) if matches else float(g["other"])
	Factions.change(GameState.world, m.faction_id(), gain)
	m._flash(Color(0.4, 1.0, 0.5), 0.5)
	Events.counter.emit("gifts_given", 1.0)
	Events.message.emit("[Gift accepted: %s. %s now regards you as %s.]" % [DataDB.items[item]["name"], str(Factions.cfg()["factions"][m.faction_id()]["name"]), _attitude_fi(m.attitude())], "info")


## Uhkaa lähellä olevia (H): heikommat pakenevat, vahvemmat suuttuvat.
## Hood on/off (story: among humans the hood stays up). Narrative switch for now: dialogue conditions read it (flag "hooded").
func _toggle_hood() -> void:
	var on := not bool(run.flags.get("hooded", false))
	run.flags["hooded"] = on
	var small := _form_scale() <= float(DataDB.balance["world"]["village"]["hood_max_size"])
	var text := "up" if on else "down"
	Events.message.emit("[You pull your hood %s]" % text if small or not on else "[Your hood is up, but a body this size will not pass as a traveller]", "info")
	Sfx.play("ui_open", 0.2, -10.0)
	_sync_hood()


var _hood: HoodMesh


## Näkyvä huppu seuraa lippua (myös ladatussa pelissä ja muodon vaihtuessa).
func _sync_hood() -> void:
	var on := run != null and bool(run.flags.get("hooded", false))
	if _hood == null:
		if not on:
			return
		_hood = HoodMesh.new()
		_hood.player = self
		add_child(_hood)
	_hood.visible = on


func _try_threaten() -> void:
	if _threat_cd > 0.0:
		return
	_threat_cd = 4.0
	var scared := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		var en := e as Enemy
		if en == null or en.is_dead or en.is_giant or not Ecology.is_social(en.monster_id):
			continue
		if global_position.distance_to(en.global_position) > 6.0:
			continue
		Factions.change(GameState.world, en.faction_id(), float(DataDB.factions["threat_rep"]))
		if Ecology.caution(Ecology.strength_ratio(run, en.monster_id)) >= 0.4:
			en._begin_flee(self, 4.0, false)
			scared += 1
		else:
			en.provoked = true
	Fx.shake.emit(0.1, 0.2)
	Events.counter.emit("threats", 1.0)
	Events.message.emit("[You threaten those nearby.%s]" % (" Some flee." if scared > 0 else " Some grow angry."), "info")





## Syö repun esineen (inventaarion Syö-nappi).
func eat_from_pouch(item_id: String) -> void:
	if int(run.pouch.get(item_id, 0)) <= 0 or not DataDB.items.has(item_id):
		return
	run.pouch[item_id] = int(run.pouch[item_id]) - 1
	if int(run.pouch[item_id]) <= 0:
		run.pouch.erase(item_id)
	var result := run.eat(item_id)
	if not result.is_empty():
		vitals.heal(float(result["heal"]))
		Events.ate.emit()


## Oma valo himmenee hiipiessä; valotaso päivitetään 5 kertaa sekunnissa (valonlähteet ryhmässä light_sources).
func _update_light(delta: float) -> void:
	var cfg: Dictionary = DataDB.balance["world"].get("detection", {})
	if cfg.is_empty():
		return
	var target := Detection.own_light_energy(_own_base, sneaking, cfg)
	_own_energy = move_toward(_own_energy, target, float(cfg.get("own_light_dim_speed", 6.0)) * delta)
	_light_t -= delta
	if _light_t > 0.0:
		return
	_light_t = 0.2
	var sources := 0.0
	for n in get_tree().get_nodes_in_group("light_sources"):
		var l := n as OmniLight3D
		if l != null and l.visible and l.is_inside_tree():
			sources += Detection.source_contribution(l.light_energy, l.omni_range, l.global_position.distance_to(global_position))
	light_level = _own_energy + sources
	near_light = sources >= float(cfg.get("near_light_min", 0.35))


# --- Lepo -----------------------------------------------------------------------------------------------
# HP ei palaudu itsestään: lepo palauttaa sitä ajan kanssa, mutta lepäävä voi joutua yllätetyksi. Yllätyksen todennäköisyys
# lasketaan maailman tilasta (Survival.rest_risk), yllättäjällä on aina läsnäolon syy, ja ennen yllätystä kuuluu vihje.

var resting := false
enum EvoPhase { NONE, CROUCH, CHARGE, REVEAL }
var evo_phase := EvoPhase.NONE   # evoluution vaihe: kyyristyminen, valon lataus, uuden muodon paljastus
var _evo_phase_t := 0.0
var _show: Dictionary = {}   # käynnissä olevan evoluution valoesitys (`survival.json` evolution.show), tyhjä = ei evoluutiota
var _show_dist := 0.0        # kameran etäisyys ja korkeus esityksen ajaksi (mitoitettu suuremman muodon mukaan)
var _show_h := 0.0
var _fx: EvolutionFx
var _show_yaw := 0.0         # pelaajan oma kamerakulma: palautetaan esityksen lopussa
var _show_pitch := 0.0
var _show_cam := 0.0         # 0..1 kameran siirtymä esityskuvakulmaan
var _model_y0 := 0.0
var evolving := ""           # evoluutio on lepohetki: kohdemuodon tunnus, kun evoluutio on käynnissä (pelaaja puolustuskyvytön)
var _evo_t := 0.0
var _rest_pending := 0.0
var _rest_check_t := 0.0
var _visitor_t := -1.0
var _visitor_src: Dictionary = {}
var rest_eval: Dictionary = {}


func vigilance() -> int:
	var key := str(DataDB.survival["rest"]["vigilance"]["counter"])
	return Survival.vigilance_level(float(run.counters.get(key, 0.0)))


func rest_context() -> Dictionary:
	return Survival.scan(get_tree(), global_position, _rest_hour(), GameState.noise_age(), GameState.noise_pos)


func _rest_hour() -> float:
	return Ecology.hour_of(GameState.world.play_seconds) if GameState.world != null else 12.0


## Evoluutio vaatii lepoa ja kestää aikaa: pelaaja on sen ajan puolustuskyvytön ja yllätyksen riski lasketaan samalla tavalla kuin levossa.
## Huonossa paikassa (reitti, pesä, valo, melu) vierailija voi saapua kesken kaiken. Palauttaa false, jos evoluutiota ei voi aloittaa.
func start_evolution(form_id: String) -> bool:
	if resting or evolving != "":
		return false
	if not is_on_floor():
		return false
	_drop_carry(true)
	var ev: Dictionary = DataDB.survival["evolution"]
	rest_eval = Survival.rest_risk(rest_context())
	Events.message.emit(str(ev["text_start"]), "quiet")
	Events.message.emit(Survival.hint_text(float(rest_eval["risk"]), GameState.rng.randf_range(-0.08, 0.08)), "system")   # epämääräinen vihje paikan turvallisuudesta
	evolving = form_id
	_show = ev["show"]
	evo_phase = EvoPhase.CROUCH   # peruutus ei ole enää mahdollista
	_evo_t = float(_show["charge_s"])
	_evo_phase_t = float(_show["crouch_s"])
	_model_y0 = _model.position.y
	_begin_show(form_id)
	resting = true
	sneaking = false
	_sneak_toggle = false
	sprinting = false
	_rest_pending = 0.0
	_rest_check_t = float(DataDB.survival["rest"]["check_interval_s"])
	velocity.x = 0.0
	velocity.z = 0.0
	return true


## Valoesitys: hahmo kyyristyy, valo latautuu, välähdyksessä muoto vaihtuu, uusi hahmo nousee ja ottaa asennon. Efekti ja kamera
## mitoitetaan lähtö- ja kohdemuodosta suuremman korkeuden mukaan.
func _begin_show(form_id: String) -> void:
	var fit := maxf(_form_height(run.form_id), _form_height(form_id))
	var cp := _cam_params()
	_show_dist = maxf(float(cp["distance"]) + _cam_extra, fit * float(_show["cam_dist_fit"]) / float(_show["cam_dist_mult"]))
	_show_h = maxf(float(cp["height"]), fit * float(_show["cam_height_fit"]))
	_show_yaw = _yaw
	_show_pitch = _pitch
	_show_cam = 0.0
	_play_show("crouch", 0.35)
	_fx = EvolutionFx.new()
	_fx.setup(_model, fit * float(_show["fx_scale"]), float(_show["crouch_s"]) + float(_show["charge_s"]))
	get_parent().add_child(_fx)
	_fx.global_position = global_position
	_fx.rotation.y = facing
	_fx.cover(_model)
	Events.evolution_phase.emit("show")


## Muodon näkyvä korkeus lepoasennossa (ylin luu); mallillinen muoto luodaan hetkeksi mittausta varten (samalla se latautuu valmiiksi).
func _form_height(id: String) -> float:
	var form: Dictionary = run.forms.get(id, {})
	var mid := str(form.get("model", ""))
	var root: Node3D = _model
	var tmp: EnemyModel = null
	if mid != "" and DataDB.models.has(mid):
		tmp = EnemyModel.for_form(form)
		tmp.root.visible = false
		add_child(tmp.root)
		tmp.root.scale = Vector3.ONE * tmp.base_scale
		root = tmp.root
	var top := 0.0
	for n in root.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		if tmp == null and _em != null and _em.root.is_ancestor_of(sk):
			continue   # goblin-rigin muoto: mitataan rigin oma luuranko, ei nykyisen muodon mallia
		for i in sk.get_bone_count():
			top = maxf(top, (sk.global_transform * sk.get_bone_global_rest(i)).origin.y - global_position.y)
	if tmp != null:
		tmp.root.free()   # heti: materiaalit vapautuvat `tmp`:n mukana, joten solmu ei saa jäädä niiden jälkeen
	return maxf(top, 0.3)


## Esityksen asento: muodon mallilla omat evo_-animaatiot (models.json), goblin-rigillä `survival.json`in klippi.
func _play_show(key: String, blend: float, speed: float = 1.0) -> void:
	_anim_lock = 0.0
	if _em != null and _em.has_anim("evo_" + key):
		_em.play("evo_" + key, speed, blend, true)
	else:
		_play(str(_show[key + "_anim"]), speed, blend, true)
	_anim_lock = 60.0   # liikeanimaatiot eivät saa korvata esityksen asentoja


## Lataus päättyy: muoto vaihtuu välähdyksen alla (REVEAL).
func _begin_reveal() -> void:
	var id := evolving
	_visitor_t = -1.0
	evo_phase = EvoPhase.REVEAL
	_evo_phase_t = float(_show["rise_s"]) + float(_show["pose_s"])
	if _fx != null:
		_fx.burst()
	run.evolve(id)
	_play_show("rise", 0.0)
	if _fx != null:
		_fx.cover(_model)
	Sfx.play("evolve_reveal", 0.5)
	Fx.flash.emit(Color(1.0, 0.92, 0.72), 0.8)
	Fx.punch.emit(9.0)
	Fx.shake.emit(0.25, 0.6)
	get_tree().create_timer(float(_show["rise_s"]), false).timeout.connect(_show_pose)
	GameState.autosave()   # lepo on tallennus


func _show_pose() -> void:
	if evo_phase != EvoPhase.REVEAL or _show.is_empty():
		return
	_play_show("pose", 0.35, float(_show.get("pose_speed", 1.0)))
	Fx.shake.emit(0.1, 0.3)
	Fx.title.emit(run.form_name(), "You have changed")


func _end_show(restore_cam: bool) -> void:
	if _fx != null and is_instance_valid(_fx):
		_fx.finish()
	_fx = null
	if restore_cam:
		_yaw = _show_yaw
		_pitch = _show_pitch
	_anim_lock = 0.0
	_show = {}


## Kamera kiertää eteen näyttämään hahmon kasvot ja palaa lopuksi pelaajan omaan kulmaan.
func _update_show_cam(delta: float) -> void:
	if _show.is_empty() or evolving == "":
		return
	var back := evo_phase == EvoPhase.REVEAL and _evo_phase_t < float(_show["cam_return_s"])
	var span := float(_show["cam_return_s"]) if back else float(_show["cam_move_s"])
	_show_cam = move_toward(_show_cam, 0.0 if back else 1.0, delta / maxf(span, 0.1))
	var k := smoothstep(0.0, 1.0, _show_cam)
	_yaw = lerp_angle(_show_yaw, facing + PI + float(_show["cam_side"]), k)
	_pitch = lerpf(_show_pitch, float(_show["cam_pitch"]), k)


func _end_reveal() -> void:
	_end_show(true)
	evo_phase = EvoPhase.NONE
	evolving = ""
	resting = false
	_model.position.y = _model_y0
	Events.message.emit(str(DataDB.survival["evolution"]["text_done"]), "system")
	Events.evolution_phase.emit("end")
	# A new form is the biggest step forward: death returns here, not to the noon before it (user 11.12.2026: a level 4 shaman was sent back to a level 16 weak goblin).
	if GameState.write_checkpoint():
		Events.message.emit("[The way back is set here.]", "quiet")


## Vihollisen isku kesken evoluution (kyyristyminen tai lataus): valo sammuu, hahmo lentää pois kehittymättömänä ja HP on puolet maksimista.
func _evolution_interrupted(from_pos: Vector3) -> void:
	var ev: Dictionary = DataDB.survival["evolution"]
	evo_phase = EvoPhase.NONE
	evolving = ""
	resting = false
	_visitor_t = -1.0
	_evo_t = 0.0
	_end_show(true)
	_model.visible = true
	_model.rotation.x = 0.0
	_model.position.y = _model_y0
	_anim_lock = 0.0
	vitals.hp = vitals.max_hp * float(ev["break_hp_frac"])
	var away := global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else -forward()
	velocity = Vector3(away.x * float(ev["break_throw"]), 5.0, away.z * float(ev["break_throw"]))
	floor_snap_length = 0.0
	state = State.STAGGER
	_stagger_t = -0.5
	_buffered = ""
	_play("Hit_Chest", 1.0, 0.04, true)
	_flash(Color(1, 0.3, 0.1), 0.5)
	Fx.shake.emit(0.3, 0.5)
	Events.message.emit(str(ev["text_break"]), "warn")
	Events.evolution_phase.emit("interrupted")


## Lepo näkyy: ruutu pimenee hitaasti unen tullessa ja kirkastuu herätessä (ei evoluutiossa, jolla on oma valoesityksensä).
var _rest_fade: ColorRect
var _rest_fade_a := 0.0
var _rest_amb_t := 6.0


func _update_rest_fade(delta: float) -> void:
	var rc: Dictionary = DataDB.survival["rest"]
	var target := float(rc["fade_alpha"]) if (resting and evolving == "") else 0.0
	if _rest_fade == null:
		if target <= 0.0:
			return
		var layer := CanvasLayer.new()
		layer.layer = 55
		add_child(layer)
		_rest_fade = ColorRect.new()
		_rest_fade.color = Color(0.0, 0.0, 0.02, 0.0)
		_rest_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rest_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_rest_fade)
	_rest_fade_a = move_toward(_rest_fade_a, target, delta * float(rc["fade_alpha"]) / maxf(float(rc["fade_s"]), 0.1))
	_rest_fade.color.a = _rest_fade_a


## Levossa ympäristö elää: riskin mukaan kuuluu kaukaa askelia (voimistuvat, kun paikka on vaarallinen), joten lepo ei ole hiljainen ja turvallinen.
func _rest_ambient(delta: float, risk: float) -> void:
	var r: Dictionary = DataDB.survival["rest"]
	_rest_amb_t -= delta
	if _rest_amb_t > 0.0:
		return
	_rest_amb_t = GameState.rng.randf_range(float(r["ambient_min_s"]), float(r["ambient_max_s"])) / (1.0 + risk * 2.0)
	var dd: Array = r["ambient_distance"]
	var ang := GameState.rng.randf() * TAU
	var dist := GameState.rng.randf_range(float(dd[0]), float(dd[1]))
	Sfx.play_at("step_stone", global_position + Vector3(cos(ang) * dist, 0.0, sin(ang) * dist), float(r["ambient_db"]) + risk * float(r["ambient_db_per_risk"]), 0.0)


func _try_rest() -> void:
	if swimming:
		return
	if evolving != "":
		return
	if resting:
		_end_rest(float(DataDB.survival["rest"]["stop_keep"]))
		return
	_drop_carry(true)
	if vitals.hp >= vitals.max_hp - 0.5:
		Events.message.emit("[You do not need rest.]", "system")
		return
	if not is_on_floor():
		return
	rest_eval = Survival.rest_risk(rest_context())
	Events.message.emit(Survival.hint_text(float(rest_eval["risk"]), GameState.rng.randf_range(-0.08, 0.08)), "system")   # epämääräinen vihje, ei lukua
	resting = true
	_play("Death01", 1.3, 0.15, true)   # hahmo käy makaamaan
	sneaking = false
	_sneak_toggle = false
	sprinting = false
	_rest_pending = 0.0
	_rest_check_t = float(DataDB.survival["rest"]["check_interval_s"])
	velocity.x = 0.0
	velocity.z = 0.0


func _tick_rest(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 30.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 30.0 * delta)
	var r: Dictionary = DataDB.survival["rest"]
	var evo := evolving != ""
	if evo:
		# puolustuskyvytön: syötteet eivät keskeytä, eikä evoluutiota voi perua (kyyristyminen -> lataus -> paljastus)
		match evo_phase:
			EvoPhase.CROUCH:
				_evo_phase_t -= delta
				if _evo_phase_t <= 0.0:
					evo_phase = EvoPhase.CHARGE
			EvoPhase.CHARGE:
				_evo_t -= delta
				if _evo_t <= 0.0 and _visitor_t < 0.0:
					_begin_reveal()
					return
			EvoPhase.REVEAL:
				_evo_phase_t -= delta
				if _evo_phase_t <= 0.0:
					_end_reveal()
				return   # paljastuksen aikana ei tule uusia vierailijoita
	else:
		if Input.get_vector("move_left", "move_right", "move_forward", "move_back") != Vector2.ZERO or Input.is_action_just_pressed("attack_light") 				or Input.is_action_just_pressed("attack_heavy") or Input.is_action_just_pressed("dodge") or Input.is_action_just_pressed("jump"):
			_end_rest(float(r["stop_keep"]))
			return
		_rest_pending += vitals.max_hp * float(r["hp_frac_per_s"]) * delta
		if GameState.world != null:
			GameState.world.play_seconds += delta * (float(r["time_skip_mult"]) - 1.0)   # aika kuluu nopeasti unen aikana
		if vitals.hp + _rest_pending >= vitals.max_hp:
			vitals.heal(_rest_pending)
			resting = false
			Events.counter.emit(str(r["vigilance"]["counter"]), 1.0)
			Events.message.emit("[Rest ended. Your strength returned.]", "quiet")
			GameState.autosave()   # lepo on tallennus
			return
	if _visitor_t >= 0.0:
		return
	if not evo:
		_rest_ambient(delta, float(rest_eval.get("risk", 0.0)))
	_rest_check_t -= delta
	if _rest_check_t > 0.0:
		return
	_rest_check_t = float(r["check_interval_s"])
	rest_eval = Survival.rest_risk(rest_context())
	var risk := float(rest_eval["risk"])
	if is_baby() or risk < float(r["min_risk_to_roll"]) or (rest_eval["source"] as Dictionary).is_empty():   # ensimmäinen evoluutio (vauva) on turvallinen: opetushetki
		return
	# yllätyksen todennäköisyys tulee maailman tilasta (riski), ei vakiosta
	var mult := float(DataDB.survival["evolution"]["surprise_mult"]) if evo else 1.0
	if GameState.rng.randf() < clampf(risk * mult * float(r["base_surprise_per_s"]) * float(r["check_interval_s"]), 0.0, 0.9):
		_visitor_src = (rest_eval["source"] as Dictionary).duplicate()
		_visitor_t = Survival.cue_seconds(vigilance())
		Events.message.emit("[Something stirs in the dark.]", "warn")
		if not evo and Survival.wakes_on_cue(vigilance(), GameState.rng.randf()):
			_end_rest(float(r["stop_keep"]))   # vihje herätti ennen hyökkäystä


func _end_rest(keep: float) -> void:
	if not resting:
		return
	resting = false
	vitals.heal(_rest_pending * keep)
	_rest_pending = 0.0


func _tick_visitor(delta: float) -> void:
	if _visitor_t < 0.0:
		return
	_visitor_t -= delta
	if _visitor_t > 0.0:
		return
	_visitor_t = -1.0
	var close := resting
	if resting and evolving == "":
		pass   # nukkuja ei herää vihjeestä pakolla: vierailija saapuu ja herääminen tapahtuu iskusta
	else:
		Events.counter.emit(str(DataDB.survival["rest"]["vigilance"]["counter"]), 1.0)   # vihje ehti herättää: valppaus kasvaa
	Events.rest_visitor_requested.emit(global_position, _visitor_src, close)
	_visitor_src = {}
