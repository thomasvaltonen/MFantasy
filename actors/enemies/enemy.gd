class_name Enemy
extends CharacterBody3D
## Datapohjainen vihollinen: tila-automaatti, aistit (näkö, kuulo) ja NavigationAgent3D.

enum S { IDLE, WANDER, CHASE, SEARCH, TELEGRAPH, STRIKE, RECOVER, STAGGER, FLEE, DEAD, HUNT, ADV, SPECIAL }

const GRAVITY := 24.0

var _struck_by_player_s := -1000.0
var _hit_player_s := -1000.0
## Who has been aggravating this creature more: damage taken from the player and from other creatures, both fading (survival.json war.grudge_halflife_s).
var _grudge_player := 0.0
var _grudge_foe := 0.0
var _grudge_at := -1000.0

var monster_id := "test_enemy"
var cfg: Dictionary
var hp := 1.0
var is_dead := false
var killed_unaware := false
var provoked := false
var _flee_used := false
var tribe_watch: TribeWatch         ## heimopesän valvonta (vain kansalaisilla ja päämiehellä)
var patrol: Array = []              ## vartiokierroksen jäljellä olevat pisteet
var patrol_urgent := false          ## viestinviejä juoksee
var busy_t := 0.0                   ## absorbed in a task (world/hunting_chances.gd): notices little
var exposed_t := 0.0                  ## a weak moment (world/hunting_chances.gd): cannot move or fight, and blows bite deep
var exposed_mult := 1.0
var patrol_loop: Array = []         ## jatkuva vartiokierros (kylän vartija)
var post := Vector3.INF             ## vartiopaikka (pesän reaktio): sinne mennään ja siinä seistään
var post_look := Vector3.ZERO       ## mihin vartiossa katsotaan
var weak_sight := 1.0               ## yksin jäänyt johtaja havaitsee huonommin
var _saw_player_msec := -100000
var dies_silently := false   ## kaato, jota muut eivät huomaa (pelaajan taito)
var body_radius := 0.4
var body_height := 1.0
var _body_cap: CapsuleShape3D
var _nav_fitted := false
var _nav_fit_t := 0.0
var _nav_fit_tries := 0
var _nav_class := 0   # navigointiverkon kokoluokka (Region.NAV_CLASSES): iso olento kulkee leveämmällä verkolla, jottei se tartu kulmiin
var state: S = S.IDLE

var _model: Node3D
var _em: EnemyModel
var _base_scale := Vector3.ONE
var _base_color: Color
var nav: NavigationAgent3D
var _player: Player
var _facing := 0.0
var _t := 0.0
var _home := Vector3.ZERO
var _wander_target := Vector3.ZERO
var _lost_t := 0.0
var _seen_now := true
var _strike_hit_done := false
var _strike_connected := false
var _stagger_t := 0.0
var _stagger_len := 0.4
var _walk_phase := 0.0
var _repath_t := 0.0
var _chase_t := 0.0
var _search_pos := Vector3.ZERO
const OUTDOOR_PURSUIT_ALLOWANCE := 0.65
var _disengage_t := 0.0
var _territory_reentry_radius := 0.0
var rare := false
var _caution := 0.0     # varovaisuus (Ecology.caution), päivittyy sekunnin välein
var _nerve := 0.5       # yksilön rohkeus 0..1: varovainen yksilö jättää hyökkäämättä, kun varovaisuus ylittää sen
var is_giant := false
var giant: GiantLife   ## calm life of a giant that ignores small things (temper "indifferent")
var nest_id := ""
var nest_pos := Vector3.ZERO
var is_wanderer := false      # pesätön yksilö: kulkee kiinteää reittiä kotipisteestä (nest_pos) reitin päähän ilman pesää
var wander_id := ""
var route: Array = []          # kiinteä reitti pesältä ruokapaikalle (Vector3-pisteet); asukas kulkee vuorotellen pesälle ja reitin päähän
var night_route: Array = []    # yöreitti (valinnainen): yöllä asukas kulkee pesältä tälle ruokapaikalle päivän reitin sijaan
var _route_idx := 0            # kohta reittijonossa [koti, piste 1, piste 2, ...]: kulkee edestakaisin (0 = koti)
var _leg_route := false        # the current walk is a leg of the route (uses the wander variation: data survival.wander)
var _leg_speed := 1.0
var _gaze_t := -1.0            # < 0 = not looking around during this stop
var _look: LookAround
var _via_to := Vector3.INF     # second half of a looping leg
var _loiter_left := 0          # short strolls left around a reached route point
var _loiter_at := Vector3.ZERO
var _sense_k := 1.0            # how well the last perception sees that direction (1 = straight ahead)
var _route_dir := 1
var is_guard := false
var den_node: Node = null          ## oma pesäsolmu: huomio ja taistelun ääni kulkevat pesän hälytysportaiden kautta (Nest.resident_alert, combat_heard)
var defend_center := Vector3.INF   ## pesän puolustaja: jahtaa tämän alueen sisällä eikä luovu reviirirajalla (0 = ei käytössä)
var defend_radius := 0.0
var _spawn_pos := Vector3.ZERO
var is_leader := false
var group_id := ""                  ## kohtaamisryhmä (data/organization.json groups): liikkuu ja hälyttää yhdessä
var group_kind := ""                ## ryhmän käytös: patrol / pack / scavengers (organization.json behaviors)
var group_head := false             ## ryhmän johtaja: seuraajat pitävät paikkansa sen vierellä
var group_leader: Enemy = null      ## seuraajan johtaja (null johtajalla itsellään)
var group_slot := Vector3.ZERO      ## seuraajan paikka johtajan suhteen (x oikealle, z taakse)
var killed_by_enemy := false
var killed_by_player := false
var _prey: Enemy
var _threat: Node3D
var _flee_len := 3.5
var _flee_goal := Vector3.INF   # pakenemisen päämäärä navigointiverkolla
var _flee_goal_t := 0.0
var _flee_cornered_t := 0.0
var _flee_to_chase := true
var _flee_clear_t := 0.0
var _hurt_hidden := false
var _eco_t := 0.0
var _react_cache := "normal"
var _react_t := 0.0
var _bite_t := 0.0
var _war := false          ## nykyinen metsästys on ryhmien välinen yhteenotto (hitaampi, rajattu etäisyys)
var _war_from := Vector3.ZERO
var _war_ready_t := 0.0    ## tämän hetken jälkeen uusi yhteenotto on mahdollinen
var world_id := -1  # WorldState-id (pysyvä); -1 = ei pysyvä
var region_id := ""
var dormant := false  # lepotilassa oleva pomo ei huomaa pelaajaa ennen herätystä
var ambusher := false  # väijyjä: piilossa (näkymätön, ei törmäystä) kunnes pesä laukaisee väijytyksen (spring)
var presence_reason := ""   # läsnäolon syy (data/presence.json); jokaisella viholliselle pakollinen
var presence_anchor := Vector3.ZERO
var has_anchor := false
var roamer_id := ""         # pesän ulkopuolinen kulkija (simulaation tapahtumasta); tyhjä = pesän asukas tai vartija
var _arrived := false
signal presence_done(e: Enemy)

var pursuit: Pursuit = null   ## memory and searching, only in regions listed in survival.json "pursuit"
var calm_t := 0.0   ## first encounter (ui/instinct.gd): busy and looking away, notices only a loud or touching player
var _aggro_t := 0.0  # vahingon jälkeen tietää pelaajan paikan tämän ajan
var _after_stagger_flee := false
var sleeping := false  # nukkuja: huomaa huonosti (näkö ja kuulo heikentyneet) kunnes herää (huomio, isku tai hälytys)
var enraged := false
var max_hp := 1.0
var _speed_mult := 1.0
var _tele_mult := 1.0
var special: BossSpecial            ## pomon omat hyökkäykset (monsters.json "specials"), null muilla
var special_pitch := 0.0            ## kehon kallistus erikoishyökkäyksen aikana (astetta)
var _turn := 10.0
var _accel := 30.0
var guard_mode := false   ## left on watch (area data `guard_family`): attacks everything that is not a guard, the player's kind included


func _ready() -> void:
	cfg = DataDB.monsters[monster_id]
	if DataDB.regions["regions"].has(region_id):
		guard_mode = str(DataDB.region_def(region_id).get("guard_family", "-")) == str(cfg.get("family", ""))
	is_giant = cfg.get("size", "") == "giant"
	max_hp = float(cfg["max_hp"]) * (1.6 if rare else 1.0)   # lajin kiinteä arvo; vain harvinainen yksilö poikkeaa
	hp = max_hp
	var hc: Dictionary = DataDB.survival["hunt"]
	satiety = GameState.rng.randf_range(float(hc["satiety_start_min"]), float(hc["satiety_start_max"]))
	if is_giant:
		add_to_group("giants")
	add_to_group("enemies")
	if OS.get_cmdline_user_args().has("--no-enemies"):   # look-only developer runs: nothing walks into the picture or acts
		visible = false
		set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	_eco_t = float(get_instance_id() % 50) * 0.01   # tilannetarkkailu hajautetaan vihollisten kesken (ei yhteistä piikkiä)
	_lod_phase = int(get_instance_id() % 7)
	collision_layer = 4
	floor_max_angle = deg_to_rad(62.0)   # jyrkempi kuin pelaajalla (52): navigointireitin jyrkimmät kohdat ovat noin 58 astetta, eikä rinne saa estää seuraamista (F8)
	floor_snap_length = 0.55
	floor_stop_on_slope = true
	collision_mask = 1 | 2 | 4
	_home = nest_pos if nest_id != "" else global_position
	_spawn_pos = global_position
	_turn = float(cfg.get("turn_rate", 10.0))
	_accel = float(cfg.get("accel", 30.0))
	_facing = GameState.rng.randf() * TAU
	_build_body()
	nav = NavigationAgent3D.new()
	nav.path_desired_distance = 0.5
	nav.target_desired_distance = 0.8
	nav.radius = 0.4
	add_child(nav)
	nav.set_navigation_map(Region.nav_map_for(self, _nav_class))   # oman kokoluokan kartta
	_t = GameState.rng.randf_range(0.5, 2.0)
	_nerve = GameState.rng.randf()
	_madness = Madness.of(monster_id)
	if not _madness.is_empty():
		_mrng.seed = hash(str(get_meta("madness_seed", "")) + str(get_instance_id()))
		_mad_wait = Madness.next_wait(_madness, _mrng)
	if temper_of() == "indifferent":
		giant = GiantLife.new(self, get_meta("routine", []))
		Events.ate.connect(_on_player_ate)


func _build_body() -> void:
	var s: float = float(cfg["scale"]) * (float(DataDB.balance["world"].get("rare_scale", 1.08)) if rare else 1.0)   # harvinainen yksilö on hieman isompi (tunnistetaan ensisijaisesti kultaisesta sävystä)
	var col: Array = cfg["color"]
	_base_color = Color(col[0], col[1], col[2])
	var tint := EnemyModel.species_tint(cfg)
	if rare:
		tint = Color(1.9, 1.5, 0.45)  # harvinainen: kullankeltainen

	var r: float = float(cfg["radius"]) * s
	var h: float = float(cfg["height"]) * s
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	body_radius = r
	if cfg.has("specials"):
		special = BossSpecial.new(self, cfg["specials"])
	body_height = h
	_nav_class = Region.nav_class(r, maxf(h, r * 2.0 + 0.01))
	# Törmäyskapseli ei saa olla leveämpi kuin oman kokoluokan navigointiverkon agentti (leveä kapseli osui seiniin jatkuvasti verkon reitilläkin: kallis fysiikassa ja jumitti).
	cap.radius = minf(r, float(Region.NAV_CLASSES[_nav_class]["r"]))
	_body_cap = cap
	cap.height = maxf(h, cap.radius * 2.0 + 0.01)
	shape.shape = cap
	shape.position.y = cap.height * 0.5
	add_child(shape)

	_em = EnemyModel.create(cfg["model"], tint, s, cfg.get("style", {}))
	_em.set_posture(Posture.for_monster(monster_id))
	_model = _em.root
	_base_scale = _model.scale
	add_child(_model)
	_em.play("idle", 1.0, 0.0)
	if _em.ap != null:
		_em.ap.advance(randf() * 2.0)  # eri vaiheet, ettei kaikki heilu samaa tahtia


func _set_glow(color: Color, energy: float = 1.0) -> void:
	for m in _em.mats:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy


# --- Aistit -----------------------------------------------------------------

func _find_player() -> void:
	if _player != null and (not is_instance_valid(_player) or _player.is_queued_for_deletion()):
		_player = null   # freed with its region or on a restart: drop it so no state below reads a freed node
	if _player == null:
		var p := get_tree().get_first_node_in_group("player")
		if p is Player and not p.is_queued_for_deletion():
			_player = p


func _player_alive() -> bool:
	return _player != null and is_instance_valid(_player) and _player.state != Player.State.DEAD


func _eye_pos() -> Vector3:
	return global_position + Vector3(0, 1.1, 0)


var _los_t := -1.0
var _los_val := false


## Näköyhteys (välimuisti 0,12 s: säde luolan kolmioverkkoa vasten on kallis, eikä tulos muutu kuvasta kuvaan).
func _has_line_of_sight() -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _los_t < 0.12:
		return _los_val
	_los_t = now
	var q := PhysicsRayQueryParameters3D.create(_eye_pos(), _player.global_position + Vector3(0, 0.8, 0), 1)
	_los_val = get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	return _los_val


var _snd_t := 0.0
var _snd_len := 0.0


## Äänen kulkema matka vihollisen ja pelaajan välillä: navigointireitin pituus (ei kiven läpi); jos reittiä ei ole (ei navigointia), suora etäisyys.
func _sound_path_len(straight: float) -> float:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _snd_t < float(DataDB.survival["hunt"]["hearing_cache_s"]):
		return _snd_len
	_snd_t = now
	_snd_len = straight
	var map := nav.get_navigation_map() if nav != null else RID()
	if map.is_valid() and NavigationServer3D.map_get_iteration_id(map) > 0 and not _open_ground(_player.global_position):
		var path := NavigationServer3D.map_get_path(map, global_position, _player.global_position, true)
		if path.size() >= 2:
			var len := 0.0
			for i in path.size() - 1:
				len += (path[i] as Vector3).distance_to(path[i + 1])
			_snd_len = len
	return _snd_len


## Reviirin raja: syyn raja plus reitin pituus (partioiva ja ruokaileva liikkuu reittinsä päässä ilman, että se lasketaan reviirin ylitykseksi).
func _leash_limit(leash: float) -> float:
	var far := 0.0
	for rp in route:
		far = maxf(far, nest_pos.distance_to(rp as Vector3))
	return leash + far


## Reviirin keskus: pesän asukkaalla pesä, muilla läsnäolon ankkuri; tehtävällä tai puolustautuessaan oma paikka (_engage_at).
func _leash_center() -> Vector3:
	return _engage_at if _engage_at != Vector3.INF else _home_center()


func _home_center() -> Vector3:
	return nest_pos if nest_id != "" else presence_anchor


const STRUCK_RUSH_S := 6.0
const DUTY_HOME_M := 4.0   ## this close to home an errand is over
const TRIP_MAX_S := 60.0
var _search_trip := false       ## the current search is a den errand: walks all the way to the spot
var _search_arrived := false
var _stand_at := Vector3.INF   ## where a creature on an errand was when you walked up to it
var _errand := false            ## sent out by its den (patrol, search, post), possibly far beyond its own leash
var _engage_at := Vector3.INF   ## the leash is measured from here instead of home (errand, or struck far from home)


## A creature sent out by its den guards the ground it is on, not the chamber it came from: without this a scout beyond its leash noticed nothing,
## and a blow started a chase that the territory limit dropped on the next frame.
func _tick_duty() -> void:
	if state in [S.IDLE, S.WANDER]:
		_stand_at = Vector3.INF
	if _errand:
		if state not in [S.IDLE, S.WANDER, S.SEARCH]:
			return   # fighting: the spot where it engaged stays put
		if state == S.IDLE and patrol.is_empty() and post == Vector3.INF and global_position.distance_to(_home_center()) < DUTY_HOME_M:
			_errand = false
			_engage_at = Vector3.INF
		elif _disengage_t <= 0.0 and (pursuit == null or pursuit.mode == ""):   # searching for a lost player is not an errand: the anchor stays
			# the errand carries its ground with it, but never further from home than errand_max_m (F8 13.12.: a spider followed 40 m)
			var home := _home_center()
			_engage_at = home + (global_position - home).limit_length(float(DataDB.survival["chase"]["errand_max_m"]))
	elif _engage_at != Vector3.INF and _disengage_t <= 0.0 and state in [S.IDLE, S.WANDER]:
		_engage_at = Vector3.INF


## Territorial trigger distance: grows when the player runs past (a guard cannot be passed on speed alone; data/survival.json territory.runner_mult).
func _territory_trigger() -> float:
	var base := float(cfg.get("trigger_range", 4.5))
	if not _player_alive():
		return base
	var walk := float(DataDB.balance["player"]["walk_speed"])
	var run := float(DataDB.balance["player"]["run_speed"])
	var v := Vector2(_player.velocity.x, _player.velocity.z).length()
	var frac := clampf((v - walk) / maxf(run - walk, 0.1), 0.0, 1.0)
	var sneak_k := float(DataDB.survival["territory"]["sneak_wake_mult"]) if _player.sneaking else 1.0   # sneaking shrinks the guard's zone
	return base * (1.0 + float(DataDB.survival["territory"]["runner_mult"]) * frac) * sneak_k


## A territorial guard only reacts to what it can see: line of sight plus its field of view. A sneaking player behind it is
## noticed only at touching distance (hearing); in the open it still sees you in front as before.
func _territory_sees_player(to_p: Vector3, reach: float) -> bool:
	if not _has_line_of_sight():
		return false
	var d := to_p.length()
	var close := 1.2 if _player.sneaking else 2.5
	if d < close:
		return true
	return d <= maxf(close, reach * _angle_mult("sight_sneak" if _player.sneaking else "sight", to_p, true))


## How well a sense works toward `to`: 1 ahead, falling off to the sides, least behind (balance.json world.senses). Sight follows the head.
func _angle_mult(sense: String, to: Vector3, head: bool) -> float:
	var s: Dictionary = DataDB.balance["world"]["senses"]
	var yaw := _facing + (_look.head_yaw if head and _look != null else 0.0)
	var flat := Vector3(to.x, 0.0, to.z)
	var deg := 0.0 if flat.length() < 0.01 else rad_to_deg(Vector3(-sin(yaw), 0, -cos(yaw)).angle_to(flat))
	var v: Dictionary = s[sense]
	return Detection.angle_mult(deg, float(cfg["fov_deg"]) * float(s["front_frac_of_fov"]), float(v["side"]), float(v["back"]))


func _awaiting_territory_reentry() -> bool:
	if _territory_reentry_radius <= 0.0:
		return false
	if _disengage_t > 0.0 or not _player_alive():
		return true
	var center := _leash_center()
	if global_position.distance_to(center) > _territory_reentry_radius or _player.global_position.distance_to(center) > _territory_reentry_radius:
		return true
	_territory_reentry_radius = 0.0
	return false


## Everything but the senses: may it start on the player at all, here and now.
func _may_start_on_player() -> bool:
	if calm_t > 0.0 or (giant != null and not provoked):
		return false
	if GameState.ghost_mode:
		return false
	if not _player_alive():
		return false
	if _player.arrival_safe_t > 0.0 and not provoked:
		return false
	if dormant:
		return false
	if _disengage_t > 0.0 or _awaiting_territory_reentry():
		return false
	if is_friendly_to_player():
		return false
	if _player.is_feigning() and can_be_fooled():
		return false
	if _holds_back() and not provoked and not is_hungry() and not guard_mode:
		return false
	if defend_radius > 0.0:
		return _player.global_position.distance_to(defend_center) <= defend_radius
	var leash := float(Survival.chase_params(monster_id, presence_reason)["leash"])
	if leash > 0.0 and (has_anchor or nest_id != "") and not provoked and not is_giant:
		return _player.global_position.distance_to(_leash_center()) <= _leash_limit(leash) + 3.0 or _close_on_errand()
	return true


## A creature sent out beyond its own ground still deals with someone who walks right up to it, without following them away from that spot.
func _close_on_errand() -> bool:
	var near := float(DataDB.survival["chase"]["errand_near_m"])
	return _errand and _player.global_position.distance_to(global_position) < near \
			and (_stand_at == Vector3.INF or global_position.distance_to(_stand_at) < near)


func _standing_ground() -> bool:
	var near := float(DataDB.survival["chase"]["errand_near_m"])
	return _errand and _stand_at != Vector3.INF and global_position.distance_to(_stand_at) < near \
			and _player.global_position.distance_to(_stand_at) < near * 2.0


func _can_notice_player() -> bool:
	if calm_t > 0.0 or (giant != null and not provoked):
		return false
	if GameState.ghost_mode:
		return false
	if not _player_alive():
		return false
	if _player.arrival_safe_t > 0.0 and not provoked:
		return false
	if dormant:
		return false
	if _disengage_t > 0.0 or _awaiting_territory_reentry():
		return false
	if is_friendly_to_player():
		return false
	var att := attitude()
	var temper := temper_of()
	var to_p := _player.global_position - global_position
	to_p.y = 0.0
	# Reviiriään puolustava ei lähde perään pelaajan perässä reviirin ulkopuolelle (ei edestakaista vilkuilua rajalla); metsästäjä ja nälkäinen eivät rajaa.
	var lp := Survival.chase_params(monster_id, presence_reason)
	if defend_radius > 0.0:
		if _player.global_position.distance_to(defend_center) > defend_radius:
			return false
	elif float(lp["leash"]) > 0.0 and (has_anchor or nest_id != "") and not provoked and not is_giant:
		if _player.global_position.distance_to(_leash_center()) > _leash_limit(float(lp["leash"])) + 3.0 and not _close_on_errand():
			return false
	# Kylläinen saalistaja on passiivinen: reagoi vain aivan läheltä.
	if satiety > float(DataDB.survival["hunt"]["sated_above"]) and not provoked and not is_giant and not (Ecology.species(monster_id).get("prey", []) as Array).is_empty():
		return to_p.length() < float(cfg["close_range"]) and _has_line_of_sight()
	if not provoked and att != "hostile":
		if temper == "passive" or temper == "skittish":
			return false
		if temper == "territorial":
			# vain jos tulet liian lähelle (ei näkö- tai kuulokenttää)
			return to_p.length() < _territory_trigger() and _territory_sees_player(to_p, _territory_trigger())
	if _holds_back() and not provoked and not is_hungry() and not guard_mode:
		return false  # pelaaja on vahvempi: ei aloiteta hyökkäystä (nälkäinen ottaa riskin)
	if _player.is_feigning() and can_be_fooled():
		return false
	var to := _player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	# Kuulo: ääni kulkee käytäviä pitkin, ei kiven läpi (reitin pituus), ja toimii valosta riippumatta.
	var mad_sense := Madness.sense_mult(_madness, madness_kind) if not _madness.is_empty() else 1.0   # mutiseva kohtaus heikentää aisteja
	var hear := _player.noise_radius() * (0.5 if _is_resting() or busy_t > 0.0 else 1.0) * mad_sense
	hear *= _angle_mult("hearing", to, false)
	_sense_k = 1.0
	if dist < hear and _sound_path_len(dist) <= hear * float(DataDB.survival["hunt"]["hearing_path_mult"]):
		return true
	var sight: float = float(cfg["sight_range"]) * mad_sense
	if _player.sneaking:
		sight *= 0.5
	if _player.sneaking and Vector2(_player.velocity.x, _player.velocity.z).length() < 0.25:
		sight *= 1.0 - clampf(_player.mod("still_hide"), 0.0, 0.7)   # liikkumaton hiipijä katoaa taustaan (taito)
	if tribe_watch != null and is_instance_valid(tribe_watch):
		sight *= (1.0 + tribe_watch.mind.alert * float(tribe_watch.mind.cfg["alert_sight_mult"])) * weak_sight   # valpas pesä näkee tarkemmin, yksin jäänyt huonommin
	sight *= Detection.exposure_mult(_player.exposure, DataDB.balance["world"]["exposure"])   # avoimessa erottuu kauemmas, ahtaassa ja seinää vasten huonommin
	var dcfg: Dictionary = DataDB.balance["world"].get("detection", {})
	if not dcfg.is_empty():
		sight *= Detection.sight_mult(_player.light_level, dcfg)   # pimeässä pysyvä pelaaja näkyy lyhyemmälle, valossa kauemmas
	if _is_resting() or busy_t > 0.0:
		sight *= 0.35  # nukkuvat ja työhönsä uppoutuneet huomaavat huonosti
	# Pimeys ei tee pelaajasta näkymätöntä: näkökantamalla on alaraja (kuulo ja lähihavainto ovat joka tapauksessa valosta riippumattomia)
	sight = maxf(sight, float(cfg["sight_range"]) * float(dcfg.get("min_sight_frac", 0.0)) * (0.35 if _is_resting() else 1.0))
	_sense_k = _angle_mult("sight_sneak" if _player.sneaking else "sight", to, true)
	sight *= _sense_k
	if dist > sight:
		return false
	var frac := _cover_fraction()
	if frac <= 0.0:
		return false   # täysi suoja: ei näe
	return dist <= sight * Detection.cover_mult(frac, DataDB.balance["world"]["cover"])   # osittainen suoja lyhentää näkökantamaa


# --- Päivitys ---------------------------------------------------------------

var satiety := 1.0            # kylläisyys 0..1: syönyt saalistaja on passiivinen, nälkäinen ottaa riskejä (data/survival.json -> hunt)
var _investigating_scent := false
var _hunt_goal := Vector3.ZERO
var _hunt_scan_t := 0.0
var _investigated_scent_positions: Array[Dictionary] = []
var _prev_state := S.IDLE
var _end_reason := "muu"


## Mittauskoukku (core/hunt_log.gd): takaa-ajojaksot ja niiden päättymissyyt.
func _log_state() -> void:
	if state == _prev_state:
		return
	if state == S.CHASE and _prev_state not in [S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER, S.ADV]:
		HuntLog.chase_start(self, monster_id, presence_reason)
	elif state in [S.SEARCH, S.IDLE, S.WANDER, S.FLEE, S.DEAD, S.HUNT] and _prev_state in [S.CHASE, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER, S.ADV]:
		HuntLog.chase_end(self, _end_reason)
		_end_reason = "muu"
	_prev_state = state


var _lod_frozen := false


## Suorituskyky: kaukana oleva jättiläinen (iso törmäyskapseli luolan kolmioverkkoa vasten maksaa fysiikassa paljon) ei päivity, kun pelaaja on kaukana eikä se ole jahdissa.
## Hystereesi: jäätyy kauempana kuin `giant_freeze_dist` ja jatkaa lähempänä kuin `giant_resume_dist`. Jättiläiset elävät omassa elintilassaan, joten paikallaan pysyminen ei näy pelaajalle.
## Muut rauhalliset (IDLE/WANDER, ei provosoitu) jäätyvät samoin `freeze_dist`/`freeze_resume_dist`-rajoilla (piirtoetäisyyden takana, ei näy pelaajalle).
func _lod_skip() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	if state in [S.CHASE, S.SEARCH, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER, S.ADV, S.HUNT, S.FLEE] or (not is_giant and (provoked or _aggro_t > 0.0 or not (state == S.IDLE or state == S.WANDER))):
		_lod_frozen = false
		return false
	var lc: Dictionary = DataDB.balance["world"]["enemy_lod"]
	var d := global_position.distance_to(_player.global_position)
	var pre := "giant_" if is_giant else ""
	if _lod_frozen:
		_lod_frozen = d > float(lc[pre + ("resume_dist" if is_giant else "freeze_resume_dist")])
	else:
		_lod_frozen = d > float(lc[pre + "freeze_dist"])
	return _lod_frozen


## Suorituskyky: rauhallinen vihollinen (IDLE/WANDER) päivittyy harvemmin etäisyyden mukaan (yli `mid_dist` joka `mid_stride`:nnessä, yli `reduced_dist` joka `reduced_stride`:nnessä
## fysiikkakuvassa kertyneellä ajalla) ja liikkuu silti täydellä nopeudella (nopeus kerrotaan askeleella). Lähempänä ja valppaana kaikki on täydellä taajuudella.
var _lod_reduced := false
var _lod_mid := false
var _lod_acc := 0.0
var _lod_scale := 1.0
var _lod_phase := 0


func _lod_stride_now() -> int:
	if _player == null or not is_instance_valid(_player) or provoked or _aggro_t > 0.0 or not (state == S.IDLE or state == S.WANDER):
		_lod_reduced = false
		_lod_mid = false
		return 1
	var lc: Dictionary = DataDB.balance["world"]["enemy_lod"]
	var d2 := global_position.distance_squared_to(_player.global_position)
	var lim := float(lc["reduced_resume_dist"]) if _lod_reduced else float(lc["reduced_dist"])
	_lod_reduced = d2 > lim * lim
	var mid := float(lc["mid_resume_dist"]) if _lod_mid else float(lc["mid_dist"])
	_lod_mid = d2 > mid * mid
	if _lod_reduced:
		return int(lc["reduced_stride"])
	return int(lc["mid_stride"]) if _lod_mid else 1


## Suorituskyky (piirto): kauempana olento ei heitä varjoa, vielä kauempana sen animaatio pysähtyy ja lopulta malli jätetään piirtämättä
## (`enemy_lod` shadow_dist / anim_dist / hide_dist kameraan; jättiläisillä etäisyydet `giant_view_mult`-kertaisina eikä niitä piiloteta).
var _view_t := 0.0
var _view_meshes: Array = []
var _view_near_shadow: Array = []


func _process(delta: float) -> void:
	_view_t -= delta
	if _view_t > 0.0 or DisplayServer.get_name() == "headless":
		return
	_view_t = 0.3 + 0.01 * float(_lod_phase)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		apply_view_distance(global_position.distance_to(cam.global_position))


func apply_view_distance(d: float) -> void:
	if _model == null or not is_instance_valid(_model):
		return
	var lc: Dictionary = DataDB.balance["world"]["enemy_lod"]
	var m := float(lc["giant_view_mult"]) if is_giant else 1.0
	if _view_meshes.is_empty():
		_view_meshes = _model.find_children("*", "MeshInstance3D", true, false)
		for mi in _view_meshes:
			_view_near_shadow.append((mi as MeshInstance3D).cast_shadow)
			if not is_giant:
				(mi as MeshInstance3D).visibility_range_end = float(lc["hide_dist"])
				(mi as MeshInstance3D).visibility_range_end_margin = 3.0
	var shadows := d < float(lc["shadow_dist"]) * m
	for i in _view_meshes.size():
		if not is_instance_valid(_view_meshes[i]):   # a swapped model freed it: drop the cache and collect the new meshes next time
			_view_meshes.clear()
			_view_near_shadow.clear()
			return
		var mi := _view_meshes[i] as MeshInstance3D
		if mi != null:
			mi.cast_shadow = _view_near_shadow[i] if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _em != null and _em.ap != null:
		_em.ap.active = is_dead or d < float(lc["anim_dist"]) * m


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_tick_poison(delta)
	if is_dead:
		return
	if HuntLog.enabled:
		_log_state()
	_find_player()
	if not _nav_fitted:
		_fit_nav_class(delta)
	if _leap_t > 0.0:
		_tick_leap(delta)
		return
	if _lod_skip():
		velocity = Vector3.ZERO
		return
	var stride := _lod_stride_now()
	if stride > 1:
		_lod_acc += delta
		if (Engine.get_physics_frames() + _lod_phase) % stride != 0:
			return
		delta = _lod_acc
		_lod_acc = 0.0
		_lod_scale = float(stride)
	else:
		_lod_acc = 0.0
		_lod_scale = 1.0
	_disengage_t = maxf(0.0, _disengage_t - delta)
	_rush_t = maxf(0.0, _rush_t - delta)
	_tick_duty()
	if pursuit != null:
		pursuit.tick_time(delta)
		if state != S.SEARCH and pursuit.mode != "":
			pursuit.mode = ""
			_model.rotation.x = 0.0
	_climb_t = maxf(0.0, _climb_t - delta)
	if _climb_t <= 0.0 and _climb_dir != Vector3.ZERO:
		_climb_dir = Vector3.ZERO   # kiipeäminen keskeytyi (tainnutus, isku): painovoima hoitaa loput
	_aggro_t = maxf(0.0, _aggro_t - delta)
	var hcfg: Dictionary = DataDB.survival["hunt"]
	satiety = clampf(satiety - delta / 60.0 * float(hcfg["decay_per_min_predator"] if not (Ecology.species(monster_id).get("prey", []) as Array).is_empty() else hcfg["decay_per_min_default"]), 0.0, 1.0)
	if _adv_cd > 0.0:
		_adv_cd = maxf(0.0, _adv_cd - delta)
	if special != null:
		special.tick_cooldowns(delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	_want = Vector3.ZERO   # _move_to asettaa, jos tässä kuvassa yritetään liikkua
	busy_t = maxf(0.0, busy_t - delta)
	if exposed_t > 0.0:   # helpless until the weak moment passes
		exposed_t = maxf(0.0, exposed_t - delta)
		_model.rotation.z = sin(exposed_t * 31.0) * 0.09 if exposed_t > 0.0 else 0.0
		_stop(delta)
		move_and_slide()
		_update_visuals(delta)
		return

	if dormant and state != S.DEAD:   # unawakened: no wandering, patrolling, looking around or separation push, whatever the state was when it was laid asleep
		if state != S.IDLE:
			state = S.IDLE
		_stop(delta)
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		_update_visuals(delta)
		return
	if calm_t > 0.0:
		_tick_calm(delta)
		if calm_t > 0.0:
			_step_up()
			move_and_slide()
			_update_visuals(delta)
			return
	if not _madness.is_empty() and _tick_madness(delta):
		_step_up()
		move_and_slide()
		Separation.resolve(self, delta)
		_update_visuals(delta)
		return
	_eco_t -= delta
	if _eco_t <= 0.0:
		_eco_t = 0.5
		_eco_scan()
		_tick_skittish()
	if _zone != null and state != S.TELEGRAPH:
		_clear_zone()
	if _blink_mark != null and state != S.ADV:
		_clear_blink_mark()
		_blink_to = Vector3.INF
	if (_ability_node != null or (_art != null and _art.kind != "")) and state != S.ADV:   # interrupted
		_clear_ability()
		_model.rotation.x = 0.0
	if giant != null and provoked:
		giant.tick_angry(delta)
	if cfg.get("dread", false):
		_tick_dread(delta)
	var at_ease := giant != null and not provoked and state in [S.IDLE, S.WANDER]
	if at_ease:
		giant.tick_calm(delta)
	match -1 if at_ease else int(state):
		S.IDLE:
			_tick_idle(delta)
		S.WANDER:
			_tick_wander(delta)
		S.CHASE:
			_tick_chase(delta)
		S.TELEGRAPH:
			_tick_telegraph(delta)
		S.STRIKE:
			_tick_strike(delta)
		S.RECOVER:
			_tick_recover(delta)
		S.STAGGER:
			_tick_stagger(delta)
		S.SEARCH:
			_tick_search(delta)
		S.FLEE:
			_tick_flee(delta)
		S.HUNT:
			_tick_hunt(delta)
		S.ADV:
			_tick_adv(delta)
		S.SPECIAL:
			if not _player_alive():
				special.clear()
				special_pitch = 0.0
				state = S.IDLE
			elif special.tick(delta):
				state = S.RECOVER
				_t = 0.0

	if state == S.IDLE and is_on_floor() and not _climbed and velocity.x * velocity.x + velocity.z * velocity.z < 0.0004:   # kiivennyt tarkistaa silti, pääseekö kotiin (_check_stranded)
		if _shield != null:
			_shield.visible = false
		return   # paikallaan seisova: ei törmäyslaskentaa (lattia ei muutu)
	_step_up()
	if rooted_t > 0.0:
		rooted_t -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		_want = Vector3.ZERO   # held, not stuck: the anti-stuck checks must not slip it free
	if _lod_scale > 1.0:
		velocity.x *= _lod_scale
		velocity.z *= _lod_scale
		move_and_slide()
		velocity.x /= _lod_scale
		velocity.z /= _lod_scale
	else:
		move_and_slide()
	Separation.resolve(self, delta)
	if rooted_t <= 0.0:
		_check_stall(delta)
		_check_unstuck(delta)
		_check_stranded(delta)
	_update_visuals(delta)


var _stuck_t := 0.0
var _stuck_ref := Vector3.ZERO


## Nousukorkeus koon mukaan (data/survival.json -> movement): pieni noin 5 cm, iso enemmän. Sama arvo ohjaa navigointiverkon askelkorkeutta (Region.step_height).
static func step_height(radius: float) -> float:
	var m: Dictionary = DataDB.survival["movement"]
	return minf(float(m["step_base"]) + float(m["step_per_radius"]) * maxf(0.0, radius - 0.3), float(m["step_max"]))


## Askelnosto: jos vaakaliike tyssää matalaan kohoumaan (kaltevuuden särmä, lattian epätasaisuus, verkon sauma), olento nostetaan askelkorkeuden verran ja liike jatkuu;
## lattiaan kiinnitys (floor_snap) laskee sen takaisin maahan. Tämä vastaa jalkojen nostoa ilmaan, mutta origo pysyy jaloissa, joten sijoittelu, lattiakyselyt ja malli eivät muutu.
func _step_up() -> void:
	if not is_on_floor():
		return
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	if hv.length() < 0.2:
		return
	var rv := get_real_velocity()
	if Vector2(rv.x, rv.z).length() > hv.length() * _lod_scale * 0.75:
		return   # liikkuu esteettä (edellinen liike eteni lähes täyteen): askelnostoa ei tarvita, ja test_move on kallis
	var motion := hv.normalized() * maxf(hv.length() * get_physics_process_delta_time(), body_radius * 0.5)
	if not test_move(global_transform, motion):
		return
	var h := step_height(body_radius)
	var up := Vector3.UP * h
	if test_move(global_transform, up):
		return   # katto estää nousun
	if test_move(global_transform.translated(up), motion):
		return   # este on korkeampi kuin askel
	global_position.y += h


const STALL_CHECK_S := 0.4     # näin usein tarkistetaan, eteneekö liikkumaan yrittävä
const STALL_MIN_MOVE := 0.15   # alle tämän siirtymä tarkistusvälillä on pysähdys
const LEDGE_UP := [0.35, 0.55, 0.75]   # nousukokeilut; ylin = navigointiverkon agent_max_climb (Region)

var _want := Vector3.ZERO      # suunta, johon _move_to tässä kuvassa yrittää
var _stall_t := 0.0
var _stall_ref := Vector3.ZERO
var _side_t := 0.0             # >0: kierretään estettä suuntaan _side_dir
var _side_dir := Vector3.ZERO
var _side_sign := 1.0
var _hang_n := 0
var _jam_n := 0


## Nopea reaktio pysähdykseen (10.12.2026, mitattu: hunt_run STUCK_DIAG): reitti on olemassa mutta keho ei etene.
## Kallion kielekkeelle ilmaan kiilautunut työnnetään irti, matala porras (verkko sallii 0,75 m, askelnosto vain 0,3 m) noustaan,
## ja toinen olento tai seinä kierretään sivulta. Siirto vastapisteeseen (_check_unstuck) on vasta viimeinen keino.
func _check_stall(delta: float) -> void:
	if _want == Vector3.ZERO or dormant or _climb_t > 0.0:
		_stall_t = 0.0
		_stall_ref = global_position
		return
	_stall_t += delta
	if _stall_t < STALL_CHECK_S:
		return
	var moved := global_position.distance_to(_stall_ref)
	_stall_t = 0.0
	_stall_ref = global_position
	if moved >= STALL_MIN_MOVE:
		_hang_n = 0
		_jam_n = 0
		return
	if not is_on_floor():
		_hang_n += 1
		var n := get_wall_normal() if is_on_wall() else -_want
		var push := Vector3(n.x, 0.0, n.z).normalized() * 0.3
		if _hang_n < 2 and push != Vector3.ZERO and not test_move(global_transform, push):
			global_position += push
			velocity = Vector3.ZERO
			return
		# kallion sisään painunut keho: työntö ei auta, palautetaan kävelyverkolle (ennen: roikkui ilmassa loputtomiin)
		var cp := NavigationServer3D.map_get_closest_point(nav.get_navigation_map(), global_position)
		if cp != Vector3.ZERO and cp.distance_to(global_position) < 8.0:
			global_position = cp + Vector3(0, 0.1, 0)
			velocity = Vector3.ZERO
			_nav_goal = Vector3.INF
		return
	var other: Node3D = null
	for i in get_slide_collision_count():
		var c := get_slide_collision(i).get_collider()
		if c is CharacterBody3D:
			other = c
	_side_sign = -_side_sign   # jos edellinen puoli ei auttanut, kokeillaan toista
	if other != null:
		_jam_n += 1
		if _jam_n >= 2 and other is Enemy:
			_slip_past(other as Enemy)   # kapeassa kohdassa vastakkain: sivuaskel ei mahdu
		_side_dir = _want.rotated(Vector3.UP, 1.4 * _side_sign)
		_side_t = 0.6
		return
	_drop_t = 0.0   # pudottautuminen seinää päin keskeytetään
	_drop_check_t = 2.0
	var ahead := _want * 0.25
	for h in LEDGE_UP:
		var up := Vector3.UP * float(h)
		if test_move(global_transform, up):
			break   # katto estää
		if not test_move(global_transform.translated(up), ahead):
			global_position += up + ahead
			return
	var wn := get_wall_normal() if is_on_wall() else -_want
	wn.y = 0.0
	var along := wn.normalized().cross(Vector3.UP) * _side_sign
	_side_dir = (along + wn.normalized() * 0.4).normalized()
	_side_t = 0.5


## Kaksi vihollista päästetään hetkeksi toistensa läpi (ei koske pelaajaa).
func _slip_past(other: Enemy) -> void:
	add_collision_exception_with(other)
	other.add_collision_exception_with(self)
	var a: WeakRef = weakref(self)
	var b: WeakRef = weakref(other)
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		var x: Enemy = a.get_ref()
		var y: Enemy = b.get_ref()
		if x != null and y != null:
			x.remove_collision_exception_with(y)
			y.remove_collision_exception_with(x))


## Jumivalvonta: jos liikkeessä oleva olento ei etene 2 sekunnissa (alle 0,5 m) (kiven sisällä tai kulmassa), se siirretään lähimmälle navigointipisteelle (F8: vihollinen juuttui kiven sisälle).
func _check_unstuck(delta: float) -> void:
	if _climb_t > 0.0:
		_stuck_t = 0.0
		return   # kiipeäjä ei etene vaakatasossa: ei ole jumissa
	# vaakaetäisyys: suoraan kohteen ala- tai yläpuolella seisova ei ole jumissa; reitin päähän pysähtynyttä (_blocked_t) ei siirretä
	var wants_move := _blocked_t <= 0.0 and ((state == S.CHASE and _player != null and Vector2(global_position.x - _player.global_position.x, global_position.z - _player.global_position.z).length() > 2.5) or (state == S.WANDER and Vector2(global_position.x - _wander_target.x, global_position.z - _wander_target.z).length() > 1.5))
	if not wants_move or dormant:
		_stuck_t = 0.0
		_stuck_ref = global_position
		return
	_stuck_t += delta
	if _stuck_t < 2.0:
		return
	if global_position.distance_to(_stuck_ref) < 0.5:   # ei etene (jumissa tai edestakaista tärinää paikallaan)
		var cp := NavigationServer3D.map_get_closest_point(nav.get_navigation_map(), global_position)
		if HuntLog.enabled and OS.get_environment("STUCK_DIAG") != "":
			_diag_move("UNSTUCK(%s)" % str((cp - global_position).snapped(Vector3.ONE * 0.1)))
		if cp != Vector3.ZERO and cp.distance_to(global_position) < 4.0 and cp.distance_to(global_position) > 0.05:
			global_position = cp + Vector3(0, 0.1, 0)
			velocity = Vector3.ZERO
			if HuntLog.enabled:
				HuntLog.unstuck_n += 1
	_stuck_t = 0.0
	_stuck_ref = global_position


func _diag_move(tag: String) -> void:
	var cols := []
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		cols.append("%s n=%s" % [(c.get_collider() as Object).get_class(), str(c.get_normal().snapped(Vector3.ONE * 0.1))])
	var tr: Dictionary = _dbg_trace[-1] if not _dbg_trace.is_empty() else {}
	var near := []
	for i in mini(4, _nav_path.size()):
		near.append((_nav_path[i] - global_position).snapped(Vector3.ONE * 0.1))
	var cp := NavigationServer3D.map_get_closest_point(nav.get_navigation_map(), global_position)
	print("DIAG ", tag, " ", monster_id, " st=", S.keys()[state], " pos=", global_position.snapped(Vector3.ONE * 0.1), " floor=", is_on_floor(), " wall=", is_on_wall(), " cls=", _nav_class, " offmesh=", snappedf(cp.distance_to(global_position), 0.1), " last=", tr, " path=", _nav_path.size(), near, " cols=", cols)


func _stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, _accel * 0.8 * delta)
	velocity.z = move_toward(velocity.z, 0.0, _accel * 0.8 * delta)


var _meas_pos := Vector3.ZERO
var _meas_t := 0.0


## Mittaus (vain hunt_run): ikkunamittaus 1 s välein: jos jahtaaja on edennyt alle 30 % tavoitevauhdista, kohde on yli 2,5 m päässä ja navigointiverkon reitti kohteeseen on olemassa, ikkuna lasketaan jumiksi.
func _measure_chase(p: Vector3, speed: float, delta: float) -> void:
	_meas_t += delta
	if _meas_t < 1.0:
		return
	var moved := Vector2(global_position.x - _meas_pos.x, global_position.z - _meas_pos.z).length() / _meas_t
	var win := _meas_t
	_meas_t = 0.0
	_meas_pos = global_position
	var stuck := false
	if moved < 0.3 * speed and global_position.distance_to(p) > 2.5:
		var m := nav.get_navigation_map()
		var path := NavigationServer3D.map_get_path(m, global_position, p, true)
		stuck = path.size() > 1 and path[path.size() - 1].distance_to(p) < 1.5
		if stuck and OS.get_environment("STUCK_DIAG") != "" and HuntLog.diag < 60:
			HuntLog.diag += 1
			var dd := _follow_path(_nav_path)
			dd.y = 0.0
			var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.5, 0), global_position + Vector3(0, 0.5, 0) + dd.normalized() * (body_radius + 0.8), 1 | 2 | 4)
			q.exclude = [get_rid()]
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			var col := ""
			if not hit.is_empty():
				var cn := hit["collider"] as Node
				col = " ESTE=%s/%s" % [cn.get_class(), cn.get_parent().get_class() if cn.get_parent() != null else ""]
			_diag_move("STUCK")
			print("STUCK ", monster_id, " r=", snappedf(body_radius, 0.01), " pos ", global_position.snapped(Vector3(0.1, 0.1, 0.1)), " target ", p.snapped(Vector3(0.1, 0.1, 0.1)), " distance ", snappedf(global_position.distance_to(p), 0.1), " path ", path.size(), " v ", velocity.snapped(Vector3(0.1, 0.1, 0.1)), " moved ", snappedf(moved, 0.01), col)
	HuntLog.chase_tick(win, stuck)


var _blocked_t := 0.0   # kuinka kauan _move_to ei ole löytänyt liikesuuntaa (reitin loppu: kohde saavuttamaton)
var _spin_t := 0.0
var _spin_turn := 0.0
var _spin_pos := Vector3.ZERO
var _spin_prev_f := 0.0


## Mittaus (vain hunt_run): pyöriminen = 1 s ikkunassa kääntymistä yli 2,5 rad mutta siirtymää alle 0,6 m, kun kohde on yli 1,5 m päässä. Syy luokitellaan ikkunan lopussa.
## Olennon paikan projektio reittiin (vaakatasossa): lähin segmentti, projektiopiste ja etäisyys reitistä. i = -1, jos reittiä ei ole.
func _path_progress(path: PackedVector3Array) -> Dictionary:
	var best := {"i": -1, "pt": Vector3.ZERO, "dist": INF}
	var pos := Vector2(global_position.x, global_position.z)
	for i in range(path.size() - 1):
		var a := Vector2(path[i].x, path[i].z)
		var b := Vector2(path[i + 1].x, path[i + 1].z)
		var ab := b - a
		var t := clampf((pos - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var dist := pos.distance_to(a + ab * t)
		if dist < float(best["dist"]):
			best = {"i": i, "pt": (path[i] as Vector3).lerp(path[i + 1], t), "dist": dist}
	return best


## Suunta reitin pisteeseen 1 m edetyn kohdan edessä. Vector3.ZERO, jos reittiä ei ole tai se on vanhentunut (olento yli 3 m reitistä).
func _follow_path(path: PackedVector3Array) -> Vector3:
	var prog := _path_progress(path)
	if int(prog["i"]) < 0 or float(prog["dist"]) > 3.0:
		return Vector3.ZERO
	var cur: Vector3 = prog["pt"]
	var i: int = int(prog["i"])
	var remaining := 1.0
	var target: Vector3 = path[path.size() - 1]
	while i < path.size() - 1:
		var seg_end: Vector3 = path[i + 1]
		var seg := Vector2(seg_end.x - cur.x, seg_end.z - cur.z).length()
		if seg >= remaining:
			target = cur.lerp(seg_end, remaining / maxf(seg, 0.0001))
			break
		# Reach the corner before aiming across it; the capsule can catch on the inside wall.
		var to_corner := Vector2(seg_end.x - global_position.x, seg_end.z - global_position.z)
		var incoming := Vector2(seg_end.x - path[i].x, seg_end.z - path[i].z)
		var passed := to_corner.dot(incoming) <= 0.0 and to_corner.length() < body_radius + 0.4   # beyond it already: turning back made them twitch
		if seg > 0.05 and not passed and to_corner.length() > maxf(0.18, (body_radius - 0.4) * 1.2):   # iso keho ei osu 18 cm:n tarkkuudella ja jäi kiertämään kulmapistettä
			target = seg_end
			break
		remaining -= seg
		cur = seg_end
		i += 1
	var out := target - global_position
	if Vector2(out.x, out.z).length() < 0.05:
		return Vector3.ZERO   # perillä reitin päässä
	return out


## Reittipysyvyys: hyväksytäänkö uusi reitti nykyisen tilalle. Aina, jos nykyistä ei ole tai se on vanhentunut (olento yli 3 m reitistä); muuten vain, jos uuden alkusuunta ei ole
## vastakkainen nykyiselle (yli 90 astetta) tai uusi on yli 2 m lyhyempi kuin nykyisen jäljellä oleva osuus. Estää reitin vaihdon edestakaisin silmukoissa.
var _nav_path: PackedVector3Array = PackedVector3Array()
var _nav_goal := Vector3(1e9, 1e9, 1e9)


func _accept_path(new_path: PackedVector3Array) -> bool:
	if new_path.size() < 2:
		return false
	var prog := _path_progress(_nav_path)
	if int(prog["i"]) < 0 or float(prog["dist"]) > 3.0:
		return true
	var oi: int = int(prog["i"]) + 1
	var old_rem := global_position.distance_to(_nav_path[oi])
	for i in range(oi, _nav_path.size() - 1):
		old_rem += (_nav_path[i] as Vector3).distance_to(_nav_path[i + 1])
	var new_len := 0.0
	for i in new_path.size() - 1:
		new_len += (new_path[i] as Vector3).distance_to(new_path[i + 1])
	var d_old := (_nav_path[oi] as Vector3) - global_position
	var j := 1
	while j < new_path.size() - 1 and Vector2(new_path[j].x - global_position.x, new_path[j].z - global_position.z).length() < 0.4:
		j += 1
	var d_new := (new_path[j] as Vector3) - global_position
	d_old.y = 0.0
	d_new.y = 0.0
	if d_old.length() < 0.05 or d_new.length() < 0.05 or d_old.normalized().dot(d_new.normalized()) >= 0.0:
		return true
	return new_len < old_rem - 2.0


var _spin_streak := 0
var _dbg_trace: Array = []
static var _dbg_printed := 0


func _measure_spin(p: Vector3, delta: float) -> void:
	_spin_turn += absf(angle_difference(_spin_prev_f, _facing))
	_spin_prev_f = _facing
	_spin_t += delta
	if _spin_t < 1.0:
		return
	var moved := Vector2(global_position.x - _spin_pos.x, global_position.z - _spin_pos.z).length()
	var turned := _spin_turn
	var win := _spin_t
	_spin_t = 0.0
	_spin_turn = 0.0
	_spin_pos = global_position
	var flat := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	if flat < 1.5:
		return
	# Pyöriminen = jatkuva kääntely paikallaan (vähintään kaksi peräkkäistä sekuntia): yksittäinen 180 asteen käännös uuden kohteen suuntaan on normaalia ja jää laskematta.
	var raw_spin := turned > 2.5 and moved < 0.6
	_spin_streak = _spin_streak + 1 if raw_spin else 0
	var spinning := _spin_streak >= 2
	var cause := ""
	if spinning:
		var m := nav.get_navigation_map()
		var path := NavigationServer3D.map_get_path(m, global_position, p, true)
		var steep := false
		for i in get_slide_collision_count():
			if get_slide_collision(i).get_normal().y < 0.7:
				steep = true
		if path.size() <= 1:
			cause = "ei reittiä"
		elif path[path.size() - 1].distance_to(p) > 1.5:
			cause = "kohde ei saavutettavissa verkolla"
		elif _follow_path(_nav_path) == Vector3.ZERO:
			cause = "agentti valmis mutta kohde kaukana"
		elif steep:
			cause = "kaltevuus/seinä (törmäys)"
		else:
			var nxt := Vector3.ZERO
			var fp := _follow_path(_nav_path)
			if fp != Vector3.ZERO:
				nxt = global_position + fp
			if nxt == Vector3.ZERO:
				cause = "reitin pisteet omassa kohdassa"
			elif absf(angle_difference(_facing, atan2(-(nxt.x - global_position.x), -(nxt.z - global_position.z)))) > 0.8:
				cause = "kääntyminen (katse ei seuraa liikesuuntaa)"
			else:
				cause = "muu"
	HuntLog.spin_tick(str(S.keys()[state]), win, spinning, cause)
	if spinning:
		HuntLog.spin_enemy(self, cause)
		if _dbg_printed < 8 and OS.get_environment("SPIN_TRACE") != "":
			_dbg_printed += 1
			print("SPINTRACE %s %s syy=%s pos=%s kohde=%s" % [monster_id, str(S.keys()[state]), cause, global_position.snapped(Vector3.ONE * 0.1), p.snapped(Vector3.ONE * 0.1)])
			for e in _dbg_trace.slice(maxi(0, _dbg_trace.size() - 16)):
				print("   ", e)


## Metsätiellä ei ole navigointiverkkoa (vain kylän aukiolla): siellä kuljetaan suoraan, eikä verkon puuttumista tulkita jumiksi tai saavuttamattomuudeksi.
## Avoimella pinnalla verkko on vain kohtaamispaikkojen ympärillä (OpenNav): jos kohde `to` on sen ulkopuolella, kuljetaan suoraan.
func _open_ground(to := Vector3.INF) -> bool:
	var strip := Region.open_strip
	var open := OpenSurface.active
	var on_strip := strip != null and is_instance_valid(strip) and strip.owns_world(global_position.x, global_position.z)
	if not on_strip and not (open != null and is_instance_valid(open) and open.owns_world(global_position.x, global_position.z)):
		return false
	var nmap := nav.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(nmap) == 0:
		return true
	var cp := NavigationServer3D.map_get_closest_point(nmap, global_position)
	if Vector2(cp.x - global_position.x, cp.z - global_position.z).length() > 2.0:
		return true
	if to == Vector3.INF or on_strip:
		return false
	var goal := NavigationServer3D.map_get_closest_point(nmap, to)
	return Vector2(goal.x - to.x, goal.z - to.z).length() > 2.5


func _move_to(p: Vector3, speed: float, delta: float) -> void:
	if HuntLog.enabled:
		_measure_spin(p, delta)
		if state == S.CHASE:
			_measure_chase(p, speed, delta)
	# Reitin vaihto vaatii perusteen (reittipysyvyys): jaksottainen uudelleenreititys vaihtoi silmukoissa kahden yhtä pitkän reitin välillä edestakaisin
	# (mittaus: kulkusuunta kääntyi vuoroin eteen ja taakse, ja olento pyöri paikallaan). Uusi reitti hyväksytään vain, jos se kulkee suunnilleen samaan suuntaan
	# kuin nykyinen tai on selvästi lyhyempi.
	_repath_t -= delta
	var nmap0 := nav.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(nmap0) > 0:
		if _nav_goal.distance_to(p) > 0.5:
			_nav_path = NavigationServer3D.map_get_path(nmap0, global_position, p, true)   # uusi kohde: uusi reitti heti
			_nav_goal = p
			_repath_t = 0.25
		elif _repath_t <= 0.0:
			_repath_t = 0.25
			var np := NavigationServer3D.map_get_path(nmap0, global_position, p, true)
			if _accept_path(np):
				_nav_path = np
	# Kuljetaan vain navigointiverkon reittiä. Suoraan kohti saa ohjata vain aivan lähellä (alle 1,2 m): muuten seinää vasten ajaminen jäisi jumiin.
	# Jos reittiä ei ole tai se päättyy kauas kohteesta (kohde on verkon ulkopuolella, esim. jyrkällä rinteellä), kuljetaan reitin loppupisteeseen ja jäädään siihen.
	var flat := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	var d := Vector3.ZERO
	var branch := "none"
	var nmap := nmap0
	var has_mesh := NavigationServer3D.map_get_iteration_id(nmap) > 0 and not NavigationServer3D.map_get_regions(nmap).is_empty() and not _open_ground(p)
	if flat < 1.2 or not has_mesh:   # lähellä tai ei verkkoa lainkaan (testimaailma, ensimmäinen kuva): suoraan
		d = p - global_position
		branch = "direct"
	else:
		branch = "path"
		# Oma reitti ja reitinseuranta (ei agentin reittiä): edetty matka lasketaan projisoimalla olennon paikka reittiin ja tähdätään reitillä 1 m eteenpäin,
		# joten kulkusuunta ei voi kääntyä taaksepäin jääneisiin pisteisiin; yksi reittikysely 0,25 s välein (agentin oma reititys poistettu).
		d = _follow_path(_nav_path)
		if d == Vector3.ZERO:
			branch = "finished"
			if _nav_path.size() >= 2 and float(_path_progress(_nav_path)["dist"]) > 3.0:
				_repath_t = 0.0   # vanhentunut reitti: haetaan uusi heti
	if d == Vector3.ZERO and has_mesh:
		# ei reittiä: jos olento on verkon ulkopuolella (pesäalusta, huoneen reuna), astutaan takaisin verkolle; muuten kohde on saavuttamaton ja jäädään paikalleen
		var cp := NavigationServer3D.map_get_closest_point(nmap, global_position)
		if Vector2(cp.x - global_position.x, cp.z - global_position.z).length() > 0.6:
			d = cp - global_position
			branch = "closest"
	if _climb_step(p, speed, delta):
		return
	var drop := _drop_direction(p, delta)
	if drop != Vector3.ZERO:
		d = drop
		branch = "drop"
	d.y = 0.0
	if HuntLog.enabled:
		_dbg_trace.append({"b": branch, "da": snappedf(atan2(-d.x, -d.z), 0.01) if d.length() > 0.05 else 99.0, "f": snappedf(_facing, 0.01), "v": snappedf(Vector2(velocity.x, velocity.z).length(), 0.01), "flat": snappedf(flat, 0.1), "fin": d == Vector3.ZERO, "st": str(S.keys()[state])})
		if _dbg_trace.size() > 40:
			_dbg_trace.pop_front()
	if d.length() >= 0.05:
		_blocked_t = 0.0
	if d.length() < 0.05:
		_blocked_t += delta
		_stop(delta)
		var to := p - global_position   # reitti ei vie eteenpäin (perillä tai kohde verkon ulkopuolella): katse pysyy kohteessa
		_facing = lerp_angle(_facing, atan2(-to.x, -to.z), minf(1.0, _turn * delta))
		return
	d = d.normalized()
	var around := _near_enemies(delta)   # kierretään edessä olevat toiset viholliset
	var ahead := Separation.queue(global_position, d, body_radius, speed, around)
	speed = ahead["speed"]
	d = _pass_by(d, ahead["others"], delta)
	if _side_t > 0.0:
		_side_t -= delta
		d = _side_dir
	_want = d
	velocity.x = move_toward(velocity.x, d.x * speed, _accel * delta)
	velocity.z = move_toward(velocity.z, d.z * speed, _accel * delta)
	_shy_of_lava()
	_facing = lerp_angle(_facing, atan2(-d.x, -d.z), minf(1.0, _turn * delta))


var _pass_side := 0.0             # which side neighbours are passed on (0 = not chosen)
var _pass_t := 0.0                # the side is kept this long after the way is clear again
var _steer_off := Vector3.ZERO    # the sideways bend, eased in and out so the heading never snaps


func _pass_by(d: Vector3, others: Array, delta: float) -> Vector3:
	var bent := Separation.steer(global_position, d, body_radius, others, 1.6, 1.2, _pass_side)
	if bent != d:
		if _pass_side == 0.0:
			_pass_side = Separation.side_for(global_position, d, body_radius, others)
			bent = Separation.steer(global_position, d, body_radius, others, 1.6, 1.2, _pass_side)
		_pass_t = 1.0
	else:
		_pass_t -= delta
		if _pass_t <= 0.0:
			_pass_side = 0.0
	_steer_off = _steer_off.move_toward(bent - d, 5.0 * delta)
	return (d + _steer_off).normalized()


## Hämähäkit kiipeävät seiniä (`balance.json` `world.climb`), mutta vain kun reitti sitä vaatii: kohde on selvästi ylempänä eikä navigointireitti vie sinne.
## Silloin olento etenee suoraan kohdetta kohti, nousee vastaan tulevaa seinää ylös ja astuu reunan yli.
var _climb_t := 0.0       # >0: kiipeäminen käynnissä (ulkoasu ja jumivalvonta)
var _climb_dir := Vector3.ZERO
var _climb_from_y := 0.0
var _climb_best_y := 0.0
var _climb_stall := 0.0
var _climb_cd := 0.0
var _climb_need := false
var _climb_check_t := 0.0


func can_climb() -> bool:
	return str(cfg.get("family", "")) == "spider"


func _climb_step(p: Vector3, speed: float, delta: float) -> bool:
	if not can_climb():
		return false
	var c: Dictionary = DataDB.balance["world"]["climb"]
	_climb_cd = maxf(0.0, _climb_cd - delta)
	var to := Vector3(p.x - global_position.x, 0.0, p.z - global_position.z)
	if _climb_dir != Vector3.ZERO:
		_climb_t = 0.3
		if global_position.y > _climb_best_y + 0.05:
			_climb_best_y = global_position.y
			_climb_stall = 0.0
		else:
			_climb_stall += delta
		if _climb_stall > 1.2 or is_on_ceiling() or global_position.y - _climb_from_y > float(c["max_rise"]):
			_climb_dir = Vector3.ZERO   # ylitsepääsemätön (katto tai liian korkea): luovutetaan hetkeksi
			_climb_t = 0.0
			_climb_cd = float(c["give_up_s"])
			return false
		if _wall_ahead(_climb_dir, 0.1, float(c["probe"]) + 0.2):
			velocity = _climb_dir * 1.2 + Vector3.UP * float(c["speed"])
		else:
			velocity = _climb_dir * speed + Vector3.UP * 3.0   # reunan yli
			_climb_dir = Vector3.ZERO
			_repath_t = 0.0
		_facing = lerp_angle(_facing, atan2(-velocity.x, -velocity.z), minf(1.0, _turn * delta))
		return true
	_climb_check_t -= delta
	if _climb_check_t <= 0.0:
		_climb_check_t = 0.25
		_climb_need = p.y - global_position.y > float(c["min_rise"]) and to.length() < float(c["max_dist"])
		if _climb_need and _nav_path.size() >= 2:
			var end := _nav_path[_nav_path.size() - 1]
			if Vector2(end.x - p.x, end.z - p.z).length() < float(c["path_gap"]) and absf(end.y - p.y) < 1.2:
				_climb_need = false   # tavallinen reitti vie perille: ei kiivetä huvikseen
	if not _climb_need or _climb_cd > 0.0 or to.length() < 0.3:
		return false
	var dir := to.normalized()
	if _wall_ahead(dir, 0.35, float(c["probe"])):
		_climb_dir = dir
		_climbed = true
		_climb_from_y = global_position.y
		_climb_best_y = global_position.y
		_climb_stall = 0.0
		_climb_t = 0.3
		velocity = dir * 1.2 + Vector3.UP * float(c["speed"])
		return true
	velocity.x = move_toward(velocity.x, dir.x * speed, _accel * delta)   # suoraan seinän juurelle
	velocity.z = move_toward(velocity.z, dir.z * speed, _accel * delta)
	_facing = lerp_angle(_facing, atan2(-dir.x, -dir.z), minf(1.0, _turn * delta))
	return true


## Kiivennyt olento ei saa jäädä kiven päälle: jos se ei pääse sieltä kävellen kotiin eikä saalis ole samalla tasolla, se loikkaa alas.
var _climbed := false
var _stranded_t := 0.0
var _stranded_check_t := 0.0
var _stranded_y := 0.0
var _leap_t := 0.0
var _leap_len := 0.0
var _leap_from := Vector3.ZERO
var _leap_to := Vector3.ZERO


func _check_stranded(delta: float) -> void:
	if not _climbed or _climb_t > 0.0 or _drop_t > 0.0:
		return
	_stranded_check_t += delta
	if _stranded_check_t < 0.5:
		return
	var waited := _stranded_check_t
	_stranded_check_t = 0.0
	var c: Dictionary = DataDB.balance["world"]["climb"]
	var fighting := state in [S.CHASE, S.TELEGRAPH, S.STRIKE, S.RECOVER] and _player_alive() 		and absf(_player.global_position.y - global_position.y) < 0.9 and global_position.distance_to(_player.global_position) < 4.0
	var falling := not is_on_floor() and absf(global_position.y - _stranded_y) > 0.3   # kiilassa kiven kyljessä ei putoa eikä ole lattialla
	_stranded_y = global_position.y
	if fighting or falling:
		_stranded_t = 0.0
		return
	if _walks_home(global_position):
		_climbed = false   # yhtenäisellä maalla: ei jumissa
		_stranded_t = 0.0
		return
	_stranded_t += waited
	if _stranded_t < float(c["stranded_s"]):
		return
	var land: Variant = _landing_spot()
	if land == null:
		return
	_stranded_t = 0.0
	_climbed = false
	_leap_from = global_position
	_leap_to = land
	_leap_len = clampf(0.35 + _leap_from.distance_to(_leap_to) * 0.07, 0.45, 1.0)
	_leap_t = _leap_len
	var to := _leap_to - _leap_from
	_facing = atan2(-to.x, -to.z)
	velocity = Vector3.ZERO


## Onko paikasta kävelyreitti kotiin: paikan on oltava navigointiverkolla (kiven laki ei ole) ja reitin päätyttävä kodin luo.
func _walks_home(at: Vector3) -> bool:
	var nmap := nav.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(nmap) == 0 or NavigationServer3D.map_get_regions(nmap).is_empty() or _open_ground():
		return true
	var cp := NavigationServer3D.map_get_closest_point(nmap, at)
	if absf(at.y - cp.y) > 0.6 or Vector2(at.x - cp.x, at.z - cp.z).length() > 0.8:
		return false
	var path := NavigationServer3D.map_get_path(nmap, cp, _home, true)
	if path.is_empty():
		return false
	var end := path[path.size() - 1]
	return Vector2(end.x - _home.x, end.z - _home.z).length() < 2.5 and absf(end.y - _home.y) < 2.0


## Lähin alempi lattian kohta, josta pääsee kävellen kotiin (null, jos ei löydy).
func _landing_spot() -> Variant:
	var space := get_world_3d().direct_space_state
	var other: Variant = null
	for r in [0.8, 1.4, 2.0, 3.0, 4.5, 6.5]:
		for i in 12:
			var at := global_position + Vector3(body_radius + r, 0, 0).rotated(Vector3.UP, TAU * i / 12.0)
			var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.8, 0), at + Vector3(0, -float(DataDB.balance["world"]["climb"]["max_rise"]), 0), 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or (hit["normal"] as Vector3).y < 0.6:
				continue
			var p: Vector3 = hit["position"]
			if p.y > global_position.y - 0.3:
				continue
			if _walks_home(p):
				return p + Vector3(0, 0.05, 0)
			var cp := NavigationServer3D.map_get_closest_point(nav.get_navigation_map(), p)
			if other == null and cp.distance_to(p) < 0.6:
				other = p + Vector3(0, 0.05, 0)   # varalla: mikä tahansa kuljettava alempi kohta
	return other


func _tick_leap(delta: float) -> void:
	_leap_t = maxf(0.0, _leap_t - delta)
	var k := 1.0 - _leap_t / _leap_len
	global_position = _leap_from.lerp(_leap_to, k) + Vector3.UP * sin(PI * k) * 1.2
	velocity = Vector3.ZERO
	if _leap_t <= 0.0:
		global_position = _leap_to
		_repath_t = 0.0
		_nav_goal = Vector3.INF
	_update_visuals(delta)


## Suurimpien kokoluokkien karkeassa verkossa ei ole aina lattiaa olennon omalla asuinpaikalla (lähin kuljettava kohta oli kymmenen metrin päässä
## kivien päällä, jonne olento sitten jäi): silloin käytetään pienempää luokkaa, jonka verkko kattaa kodin, ja kapeampaa törmäyskapselia.
func _fit_nav_class(delta: float) -> void:
	_nav_fit_t -= delta
	if _nav_fit_t > 0.0:
		return
	_nav_fit_t = 1.0
	var own := nav.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(own) == 0 or NavigationServer3D.map_get_regions(own).is_empty():
		return   # verkko ei ole vielä valmis
	if _open_ground():
		_nav_fitted = true
		return
	if _nav_class == 0 or NavigationServer3D.map_get_closest_point(own, _home).distance_to(_home) <= 2.0:
		_nav_fitted = true
		return
	_nav_fit_tries += 1
	_nav_fitted = _nav_fit_tries >= 20   # muiden luokkien verkot voivat valmistua myöhemmin: yritetään hetken uudelleen
	for c in range(_nav_class - 1, -1, -1):
		var m := Region.nav_map_for(self, c)
		if NavigationServer3D.map_get_iteration_id(m) > 0 and NavigationServer3D.map_get_closest_point(m, _home).distance_to(_home) <= 1.2:
			_nav_fitted = true
			_nav_class = c
			nav.set_navigation_map(m)
			if _body_cap != null:
				_body_cap.radius = minf(body_radius, float(Region.NAV_CLASSES[c]["r"]))
			_nav_path = PackedVector3Array()
			_nav_goal = Vector3.INF
			return


func _wall_ahead(dir: Vector3, height: float, reach: float) -> bool:
	var from := global_position + Vector3(0, height, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + dir * (body_radius + reach), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and (hit["normal"] as Vector3).y < 0.65


## Pudottautuminen reunalta jahdatessa (`balance.json` `world.drop_down`): kun kohde on selvästi alempana eikä navigointireitti vie sinne
## (koroke, hylly, jyrkkä porras), olento astuu turvallisen korkuiselta reunalta alas kohdetta kohti. Ylös ei pääse tällä tavalla.
var _drop_t := 0.0      # käynnissä olevan pudottautumisen jäljellä oleva aika
var _drop_dir := Vector3.ZERO
var _drop_from_y := 0.0
var _drop_check_t := 0.0


func _drop_direction(p: Vector3, delta: float) -> Vector3:
	var c: Dictionary = DataDB.balance["world"]["drop_down"]
	if _drop_t > 0.0 and not (state == S.CHASE or state == S.HUNT or state == S.SEARCH):
		_drop_t = 0.0   # jahti päättyi kesken pudottautumisen
	if _drop_t > 0.0:
		_drop_t -= delta
		if is_on_floor() and global_position.y < _drop_from_y - float(c["min_height"]):
			_drop_t = 0.0   # alhaalla: takaisin tavalliseen reitinseurantaan
			_repath_t = 0.0
			return Vector3.ZERO
		return _drop_dir
	if not (state == S.CHASE or state == S.HUNT or state == S.SEARCH) or p.y > global_position.y - float(c["min_height"]):
		return Vector3.ZERO
	_drop_check_t -= delta
	if _drop_check_t > 0.0 or not is_on_floor():
		return Vector3.ZERO
	_drop_check_t = float(c["check_s"])
	# reitti vie perille: ei tarvetta hypätä
	if _nav_path.size() >= 2:
		var end := _nav_path[_nav_path.size() - 1]
		if Vector2(end.x - p.x, end.z - p.z).length() < float(c["path_gap"]) and absf(end.y - p.y) < 1.5:
			return Vector3.ZERO
	var to := Vector3(p.x - global_position.x, 0.0, p.z - global_position.z)
	if to.length() < 0.5:
		return Vector3.ZERO
	var space := get_world_3d().direct_space_state
	for a in [0.0, 0.6, -0.6, 1.3, -1.3]:
		var dir := to.normalized().rotated(Vector3.UP, a)
		for reach in c["probe"]:
			var at := global_position + dir * (body_radius + float(reach))
			var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 0.6, 0), at + Vector3(0, -float(c["max_drop"]) - 0.5, 0), 1)
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				continue
			var h := global_position.y - (hit["position"] as Vector3).y
			if h >= float(c["min_height"]) and h <= float(c["max_drop"]) and (hit["normal"] as Vector3).y > 0.5:
				if test_move(global_transform.translated(Vector3.UP * 0.35), dir * float(reach)):
					continue   # reunalle ei pääse tätä suuntaa: seinä välissä
				_drop_dir = dir
				_drop_from_y = global_position.y
				_drop_t = float(c["duration_s"])
				return dir
	return Vector3.ZERO


var _nbr_t := 0.0
var _nbrs: Array = []


## Lähellä olevat toiset viholliset väistämistä varten (päivitys 0,3 s välein, ei jokaisessa ruudussa).
func _near_enemies(delta: float) -> Array:
	_nbr_t -= delta
	if _nbr_t <= 0.0:
		_nbr_t = 0.3
		_nbrs.clear()
		for o in get_tree().get_nodes_in_group("enemies"):
			var en := o as Enemy
			if en == null or en == self or en.is_dead:
				continue
			if en.global_position.distance_squared_to(global_position) < 36.0:
				_nbrs.append(en)
	var out: Array = []
	for en in _nbrs:
		if is_instance_valid(en) and not (en as Enemy).is_dead:
			out.append({"pos": (en as Enemy).global_position, "r": (en as Enemy).body_radius, "v": (en as Enemy).velocity})
	return out


func _face_player(delta: float, rate := -1.0) -> void:
	if rate < 0.0:
		rate = _turn * 1.2
	var to := _player.global_position - global_position
	_facing = lerp_angle(_facing, atan2(-to.x, -to.z), minf(1.0, rate * delta))


var _voice_cd := 0.0
var _stagger_immune_until := 0.0   # keskeytyksen jälkeinen immuniteetti (sekunteja kellonajassa)
var _hit_times: Array[float] = []   # viimeaikaiset osumat (jatkuvan hakkaamisen tunnistus)
var _flurry_cd_until := 0.0


func voice_id() -> String:
	var v: Dictionary = DataDB.audio["voices"]
	return str(v["giant"]) if is_giant else str(v["species"].get(monster_id, (v.get("families", {}) as Dictionary).get(str(cfg.get("family", "")), v["default"])))


## Havaitessaan ääntelee lajin mukaan (data/audio.json -> voices); vaimenee etäisyyden mukaan.
func _voice() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < _voice_cd:
		return
	if GameState.world == null or GameState.world.current_region != region_id:
		return
	var v: Dictionary = DataDB.audio["voices"]
	_voice_cd = now + float(v["cooldown_s"])
	Sfx.play_at(voice_id(), global_position, 0.0, 0.5, float(v.get("pitch", {}).get(monster_id, 1.0)), float(v.get("max_len_s", -1.0)) if not is_giant else 3.0)
	_bark(now)


static var _bark_next := 0.0   ## yhteinen tauko: huudahduksia ei tule jonona usealta olennolta


## Huudahdus tekstityksenä (data: monsters.json `barks`, `bark_chance`): harvoin, vain lähellä pelaajaa.
func _bark(now: float) -> void:
	var lines: Array = cfg.get("barks", [])
	if lines.is_empty() or now < _bark_next or randf() > float(cfg.get("bark_chance", 0.3)):
		return
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null or pl.global_position.distance_to(global_position) > 16.0:
		return
	_bark_next = now + 20.0
	Events.message.emit(str(lines[randi() % lines.size()]), "quiet")


func _notice() -> void:
	HuntLog.on_notice(self)
	if is_giant or has_meta("tribe_leader"):
		roar()
	if _react() == "flee" and not is_giant and not is_hungry():   # nälkäinen ottaa riskin
		_begin_flee(_player, 4.0, false)
		return
	sleeping = false
	_search_trip = false
	var mind := _mind()
	if mind != null:
		mind.saw(_player)
		mind.glimpse = Vector3.INF
	madness_kind = ""
	if not _madness.is_empty():
		_hesitate_t = Madness.hesitation(_madness, _hesitated, _mrng)   # tunnistaa värin: epäröi kerran yksilöä kohden
		_hesitated = true
	if _errand and _stand_at == Vector3.INF:
		_stand_at = global_position
	_voice()
	if not is_giant:
		Sfx.play_at("notice", global_position, 0.0, 0.5)   # huomaamisen terävä ääni (lajiääni on erikseen)
	_raise_alarm()
	state = S.CHASE
	_lost_t = 0.0
	_chase_t = 0.0
	_flash(Color(1, 0.9, 0.3), 0.2)


## Huomio leviää: pesän asukkaalla pesän hälytysportaiden kautta (Nest.resident_alert: muutama tulee katsomaan, koko pesä vain ytimestä,
## linnakkeen vartijalta tai valppaana), reviirivartijoilla vartioketjua pitkin.
func _raise_alarm() -> void:
	_alarm_group()
	if den_node != null and is_instance_valid(den_node) and den_node.has_method("resident_alert"):
		den_node.resident_alert(self)
		return
	# Territorial guards pass the word on: kin of the same faction nearby (a guard line, not one lone guard) set off together when one notices an intruder
	if temper_of() == "territorial" and not is_giant and faction_id() != "":
		var rad := float(DataDB.survival["territory"]["kin_alarm_radius"])
		for o in get_tree().get_nodes_in_group("enemies"):
			var kin := o as Enemy
			if kin != null and kin != self and not kin.is_dead and kin.region_id == region_id and kin.faction_id() == faction_id() and kin.global_position.distance_to(global_position) < rad:
				kin.alarmed()


var _pass_cd := 0.0


## Huomaamatta ohittaminen hiipien kasvattaa hiiviskelytaitojen osaamista. Ei kokemusta (käyttäjän linja 3.12.): ohittaminen ei ole teko, josta taso nousee.
func _check_stealth_pass(delta: float) -> void:
	_pass_cd = maxf(0.0, _pass_cd - delta)
	if _pass_cd > 0.0 or is_giant or _player == null or not (_player is Player) or not _player_alive() or not (_player as Player).sneaking:
		return
	var a: Dictionary = DataDB.survival["avoidance"]
	if global_position.distance_to(_player.global_position) > float(a["sneak_range"]) or _can_notice_player():
		return
	_pass_cd = float(a["pass_cooldown_s"])
	Events.counter.emit("unnoticed_passes", 1.0)
	Events.activity.emit("stealth_pass", 1.0)


## Valppausmittari (0..1): havainto ei muuta vihollista heti jahtaajaksi. Kaukana avoimessa valppaus nousee hitaasti ja vihollinen muuttuu epäileväksi (seisahtuu, katsoo kohti, ei hyökkää);
## lähellä valppaus nousee lähes heti. Kun havaintoa ei ole, valppaus laskee. Luvut: balance.json world.alert.
var _cover_t := 0.0
var _cover_frac := 1.0


## Kolmen säteen suoja: pää, vartalo ja jalat; hiipivän pää on matalammalla, joten matala kivi peittää hänet kokonaan. Välimuisti 0,15 s.
func _cover_fraction() -> float:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _cover_t < 0.15:
		return _cover_frac
	_cover_t = now
	var cc: Dictionary = DataDB.balance["world"]["cover"]
	var hs := [float(cc["sneak_head_h"]) if _player.sneaking else float(cc["head_h"]), float(cc["sneak_body_h"]) if _player.sneaking else float(cc["body_h"]), float(cc["feet_h"])]
	var from := _eye_pos()
	var space := get_world_3d().direct_space_state
	var clear: Array = []
	for h in hs:
		var q := PhysicsRayQueryParameters3D.create(from, _player.global_position + Vector3(0, h, 0), 1)
		clear.append(space.intersect_ray(q).is_empty())
	_cover_frac = Detection.visible_fraction(clear)
	return _cover_frac


var _alert := 0.0
var _suspicious := false
var _suspect_t := 0.0


func saw_player_recently() -> bool:
	return Time.get_ticks_msec() - _saw_player_msec < 4000 or is_aware_of_player()


## Heimon hälytysääni ja katse epäilyttävään suuntaan.
func relocate(at: Vector3) -> void:
	_home = at
	nest_pos = at
	presence_anchor = at
	_nav_path = PackedVector3Array()
	_nav_goal = Vector3.INF


func tribe_call(at: Vector3) -> void:
	if is_dead:
		return
	sleeping = false
	var to := at - global_position
	if Vector2(to.x, to.z).length() > 0.5:
		_facing = atan2(-to.x, -to.z)
	_voice()
	Sfx.play_at("telegraph", global_position, 2.0, 0.3, 0.7)


## Heimo etsii syytä: kuljetaan epäilyttävään paikkaan. Tekijää ei tiedetä, joten tämä ei ole jahti.
func tribe_search(at: Vector3) -> void:
	if is_dead or ambusher or dormant or is_giant or state not in [S.IDLE, S.WANDER, S.SEARCH]:
		return
	patrol = []
	_errand = true
	_search_trip = true
	_search_arrived = false
	_search_pos = at + Vector3(GameState.rng.randf_range(-3, 3), 0, GameState.rng.randf_range(-3, 3))
	state = S.SEARCH
	_t = 0.0


func alertness() -> float:
	return _alert


## Päivittää valppauden; palauttaa true, kun se ylittää rajan ja vihollinen aloittaa jahdin (_notice kutsuttu).
func _update_alert(delta: float) -> bool:
	if GameState.ghost_mode or _awaiting_territory_reentry():
		_alert = 0.0
		return false
	var ac: Dictionary = DataDB.balance["world"]["alert"]
	var perceived := false
	if provoked or _aggro_t > 0.0:
		_alert = 1.0
	elif _can_notice_player():
		perceived = true
		_saw_player_msec = Time.get_ticks_msec()
		var to := _player.global_position - global_position
		to.y = 0.0
		var close := float(cfg["close_range"])
		var sight := maxf(float(cfg["sight_range"]), close + 1.0)
		var near_f := 1.0 - clampf((to.length() - close) / (sight - close), 0.0, 1.0)   # 1 = lähellä, 0 = näkökantaman reunalla
		var react := lerpf(float(ac["react_far_s"]), float(ac["react_near_s"]), near_f)
		var cap := 1.0 if near_f >= float(ac["near_frac"]) else float(ac["far_cap"])   # kaukana avoimessa valppaus ei yksin riitä jahtiin
		if temper_of() == "territorial" and not is_giant and to.length() < _territory_trigger():
			react = float(ac["react_near_s"])   # inside a guard's own zone (grows with a runner's speed) it reacts at once: the zone is the point of a territory
			cap = 1.0
		if pursuit != null and pursuit.wary():
			react *= float(Pursuit.cfg()["wary_react_mult"])   # it knows you are about
			cap = 1.0
		var seen_k := lerpf(float(DataDB.balance["world"]["cover"]["alert_min"]), 1.0, _cover_frac)   # osittain suojassa valppaus nousee hitaammin
		seen_k *= maxf(float(DataDB.balance["world"]["senses"]["alert_min"]), _sense_k)   # out of the corner of its eye it takes longer to be sure
		_alert = clampf(_alert + delta * seen_k / maxf(react, 0.05), 0.0, maxf(cap, _alert))
		if _alert > cap:
			_alert = maxf(cap, _alert - delta * 0.1)
	else:
		_alert = maxf(0.0, _alert - float(ac["decay_per_s"]) * delta)
	if _alert >= 1.0:
		_alert = 0.0
		_suspicious = false
		_notice()
		return true
	var sus := _alert >= float(ac["suspicious_at"])
	if sus and not _suspicious:
		_suspicious = true   # epäilevä: huomaa jotain, mutta ei hyökkää
		_suspect_t = _commit_s()
		_warn_noticed()
	elif not sus:
		_suspicious = false
	elif perceived:
		_suspect_t -= delta   # pitkään näkyvissä epäilyksen alla: vihollinen tutkii asian (huomaa)
		if _suspect_t <= 0.0:
			_alert = 0.0
			_suspicious = false
			_notice()
			return true
	var mind := _mind()
	if mind != null and mind.follow_glimpse(perceived, _suspicious, delta):
		_alert = 0.0
		_suspicious = false
		return true
	return false


## How long it stares, once it has noticed something, before it comes (balance.json world.alert; species in commit_s).
func _commit_s() -> float:
	var ac: Dictionary = DataDB.balance["world"]["alert"]
	return float((ac.get("commit_s", {}) as Dictionary).get(monster_id, ac["suspicious_hold_s"]))


## "It has seen you": the moment to hide.
func _warn_noticed() -> void:
	_flash(Color(1.0, 0.85, 0.3), 0.25)
	DamageNumber.spawn(get_parent(), _head(), "!", "sneak")
	Sfx.play_at("notice", global_position, -4.0, 0.5)


## Reviirin varoitusvyöhyke: reviiriään puolustava laji (temper territorial) ei hyökkää heti, vaan varoittaa: kun pelaaja tulee vyöhykkeelle (trigger_range x zone_mult),
## se seisahtuu, katsoo pelaajaa ja murisee. Hyökkäys alkaa vasta trigger_range-etäisyydellä; pelaaja ehtii vetäytyä.
var _warn_growl_t := 0.0
var _warn_t := 0.0


func _territorial_warning(delta: float) -> bool:
	if _awaiting_territory_reentry() or provoked or temper_of() != "territorial" or attitude() == "hostile" or not _player_alive() or is_giant:
		return false
	var tw: Dictionary = DataDB.balance["world"]["territory_warning"]
	var trig := _territory_trigger()
	var to := _player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	if d >= trig * float(tw["zone_mult"]) or d < trig or not _territory_sees_player(to, trig * float(tw["zone_mult"])):
		_warn_growl_t = 0.0
		_warn_t = 0.0
		return false
	if _may_start_on_player():
		if _warn_t == 0.0:
			_warn_noticed()
		_warn_t += delta
		if _warn_t >= maxf(float(tw["hold_s"]), _commit_s()):
			_warn_t = 0.0
			_notice()   # you stayed in sight: it comes
			return true
	else:
		_warn_t = 0.0
	_stop(delta)
	_facing = lerp_angle(_facing, atan2(-to.x, -to.z), minf(1.0, _turn * delta))
	_warn_growl_t -= delta
	if _warn_growl_t <= 0.0:
		_warn_growl_t = float(tw["growl_every_s"])
		_voice()   # muristen: pelaaja kuulee varoituksen
		_flash(Color(1.0, 0.6, 0.3), 0.2)
	return true


## Epäilevä vihollinen seisahtuu ja katsoo pelaajan suuntaan.
func _suspicious_look(delta: float) -> void:
	_stop(delta)
	var to := _player.global_position - global_position
	_facing = lerp_angle(_facing, atan2(-to.x, -to.z), minf(1.0, _turn * delta))


func _tick_idle(delta: float) -> void:
	_check_stealth_pass(delta)
	_stop(delta)
	_t -= delta
	if _update_alert(delta):
		return
	if _mind() != null and pursuit.find_body(delta):
		return
	if _territorial_warning(delta):
		_t = maxf(_t, 1.0)
		return
	if _suspicious:
		_suspicious_look(delta)
		_t = maxf(_t, 1.0)
	elif pursuit != null and pursuit.tick_idle(delta):
		_t = maxf(_t, 1.0)
	elif _t <= 0.0:
		_gaze_t = -1.0
		_pick_wander_target()
	elif _gaze_t >= 0.0:
		_look_about(delta)


## During a long stop on its route a creature looks this way and that.
func _look_about(delta: float) -> void:
	_gaze_t = maxf(_gaze_t - delta, 0.0)   # stays at 0: looking around until the stop ends
	if _gaze_t == 0.0:
		_look_step(delta)


func _look_step(delta: float) -> void:
	if _look == null:
		_look = LookAround.attach(_model)
		if _look.get_parent() == null:
			add_child(_look)
	_facing = _look.step(_facing, delta, GameState.rng)


static func _rand_in(range_v: Array) -> float:
	return GameState.rng.randf_range(float(range_v[0]), float(range_v[1]))


func _tick_wander(delta: float) -> void:
	_check_stealth_pass(delta)
	_t -= delta
	if _update_alert(delta):
		return
	if _mind() != null and pursuit.find_body(delta):
		return
	if _territorial_warning(delta):
		return
	if _suspicious:
		_suspicious_look(delta)   # seisahtuu katsomaan
		return
	var spd: float = cfg["chase_speed"] * 0.7 if patrol_urgent else cfg["walk_speed"]
	var follows := _follows_group()
	if _leg_route and not patrol_urgent and not follows:
		spd *= _leg_speed
	if follows:
		_wander_target = _group_slot_pos()   # seuraaja pitää paikkansa johtajan vierellä
		if global_position.distance_to(_wander_target) > 3.0:
			spd = float(cfg["chase_speed"]) * 0.7
	_move_to(_wander_target, spd, delta)
	if follows and (global_position.distance_to(_wander_target) < 0.6 or _blocked_t > 0.6):
		state = S.IDLE
		_blocked_t = 0.0
		_t = 0.3
	elif _t <= 0.0 or global_position.distance_to(_wander_target) < 0.9 or _blocked_t > 0.6:   # perillä, aika loppui tai verkon reitti päättyi (kohde saavuttamaton): levätään ja valitaan uusi
		state = S.IDLE
		_blocked_t = 0.0
		if _leg_route:
			_pause_on_route()
		else:
			_t = GameState.rng.randf_range(1.5, 4.0)


func _pause_on_route() -> void:
	var w: Dictionary = DataDB.survival["wander"]
	_gaze_t = -1.0
	if _via_to != Vector3.INF:
		_t = GameState.rng.randf_range(0.1, 0.5)   # only passing by
	elif _loiter_left > 0:
		_t = _rand_in(w["loiter_pause_s"])
		_gaze_t = 0.3
	elif GameState.rng.randf() < float(w["long_pause_chance"]):
		_t = _rand_in(w["long_pause_s"])
		_gaze_t = 0.5
	else:
		_t = _rand_in(w["pause_s"])


## Next walk on the route [home, point, ...]. Sometimes only part of the leg (and then maybe back), sometimes a step off the line.
func _route_goal(seq: Array) -> Vector3:
	var w: Dictionary = DataDB.survival["wander"]
	if _loiter_left > 0:
		_loiter_left -= 1
		var spot := _floor_near(_loiter_at + Vector3.FORWARD.rotated(Vector3.UP, GameState.rng.randf() * TAU) * _rand_in(w["loiter_m"]), _loiter_at.y)
		if spot != Vector3.INF:
			return spot
		_loiter_left = 0
	if _via_to != Vector3.INF:
		var rest := _via_to
		_via_to = Vector3.INF
		return rest
	var next := _route_idx + _route_dir
	if next >= seq.size():
		_route_dir = -1
		next = maxi(seq.size() - 2, 0)
	elif next < 0:
		_route_dir = 1
		next = mini(1, seq.size() - 1)
	var to: Vector3 = seq[next]
	var from := global_position
	var goal := to
	if GameState.rng.randf() < float(w["part_leg_chance"]) and Vector2(to.x - from.x, to.z - from.z).length() > 4.0:
		goal = from.lerp(to, _rand_in(w["part_leg"]))   # not there yet: the index stays
		if GameState.rng.randf() < float(w["turn_back_chance"]):
			_route_dir = -_route_dir
	else:
		_route_idx = next
		if GameState.rng.randf() < float(w["loiter_chance"]):
			_loiter_left = GameState.rng.randi_range(int(w["loiter_legs"][0]), int(w["loiter_legs"][1]))
			_loiter_at = to
		# Loop instead of a line: out through a point beside the leg (the side flips with the direction, so the way back is another one)
		var leg := Vector3(to.x - from.x, 0.0, to.z - from.z)
		if leg.length() > float(w["loop_min_leg_m"]) and GameState.rng.randf() < float(w["loop_chance"]):
			var mid := from.lerp(to, 0.5) + Vector3(-leg.z, 0.0, leg.x).normalized() * _rand_in(w["loop_side_m"])
			var via := _floor_near(mid, from.lerp(to, 0.5).y)
			if via != Vector3.INF:
				_via_to = to
				return via
	var along := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if GameState.rng.randf() < float(w["side_chance"]) and along.length() > 0.5:
		var side := Vector3(-along.z, 0.0, along.x).normalized() * (1.0 if GameState.rng.randf() < 0.5 else -1.0)
		var on_floor := _floor_near(goal + side * _rand_in(w["side_m"]), goal.y)
		return on_floor if on_floor != Vector3.INF else goal
	return goal + Vector3(GameState.rng.randf_range(-1.0, 1.0), 0.0, GameState.rng.randf_range(-1.0, 1.0))


## The walkable point at `at`, or INF when there is none close (a wall, a drop, no navigation).
func _floor_near(at: Vector3, height: float) -> Vector3:
	if not is_inside_tree():
		return Vector3.INF
	var on := NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, at)
	if on != Vector3.ZERO and absf(on.y - height) < 2.0 and Vector2(on.x - at.x, on.z - at.z).length() < 1.5:
		return on
	return Vector3.INF


var _clear_t := 0.0
var _clear_cached := 99.0


## Mahtuuko tämä olento sinne, missä pelaaja on (katon korkeus pelaajan päällä)? Raot ja matalat käytävät ovat pakokeino isoja vastaan.
func _fits_where_player_is() -> bool:
	_clear_t -= get_physics_process_delta_time()
	if _clear_t <= 0.0:
		_clear_t = 0.3
		var from := _player.global_position + Vector3(0, 0.2, 0)
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, float(DataDB.survival["chase"]["ceiling_probe"]), 0), 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		_clear_cached = (hit["position"] as Vector3).y - _player.global_position.y if not hit.is_empty() else 99.0
	return _clear_cached >= float(cfg["height"]) * float(cfg.get("scale", 1.0)) * float(DataDB.survival["chase"]["low_ceiling_margin"])


# --- Lajin edut: lyhyt ponnahdus ja kaukohyökkäys (data/survival.json -> advantages) --------------------------------------
# Harvinaisia, ennakkoon varoitettuja, lyhytkantoisia ja hitaasti latautuvia; jokaisella on vastakeino (suoja, matala katto, pimeys).

var _adv_cd := -1.0
var _adv_t := 0.0
var _adv_dir := Vector3.ZERO
var _adv_hit := false
var _blink_to := Vector3.INF      ## teleportin kohde (lukitaan ennakkovaroituksen alussa ja näkyy maassa)
var _blink_mark: AttackZone
var _dread_t := 3.0
var _dread_told := false


var _adv_kind := ""   ## the ability being used or last used, when the species has several
var _adv_turn := 0
var _art: EnemyArt
var buried := false    ## underground: cannot be struck or held


func advantage_list() -> Array:
	var v: Variant = DataDB.survival["species_advantages"].get(monster_id, "")
	if v is Array:
		return v
	return [] if str(v) == "" else [str(v)]


func advantage() -> String:
	if _adv_kind != "":
		return _adv_kind
	var list := advantage_list()
	return "" if list.is_empty() else str(list[0])


func _adv_cfg() -> Dictionary:
	return DataDB.survival["advantages"][advantage()]


func _has_los_to_player() -> bool:
	var from := global_position + Vector3(0, 0.8 * float(cfg.get("scale", 1.0)), 0)
	var to := _player.global_position + Vector3(0, 0.8, 0)
	var q := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## A species with several abilities takes them in turn, skipping one that does not fit the moment.
func _try_advantage(dist: float) -> bool:
	var list := advantage_list()
	if list.is_empty() or is_giant:
		return false
	for i in list.size():
		_adv_kind = str(list[(_adv_turn + i) % list.size()])
		if _try_one_advantage(dist):
			_adv_turn += i + 1
			return true
	_adv_kind = ""
	return false


func _try_one_advantage(dist: float) -> bool:
	var a := _adv_cfg()
	if _adv_cd < 0.0:
		_adv_cd = float(a["initial_s"]) * GameState.rng.randf_range(0.7, 1.3)
	if _adv_cd > 0.0 or dist < float(a["range_min"]) or dist > float(a["range_max"]):
		return false
	if not _has_los_to_player() or not _can_notice_player():   # suoja ja pimeys estävät
		return false
	if advantage() == "leap" and _clear_cached < float(a["min_clearance"]):   # matala katto estää ponnahduksen
		return false
	if advantage() == "blink" and not _plan_blink(a):
		return false
	if advantage() == "reknit":
		return false   # not something it chooses: it happens when it falls
	if advantage() in ["spikes", "burrow", "web", "embers"] and absf(_player.global_position.y - global_position.y) > 1.2:
		return false
	if advantage() == "charge" and (absf(_player.global_position.y - global_position.y) > 1.0 or not _strike_clear()):
		return false
	if advantage() == "call" and _kin_to_call(float(a["radius"])).is_empty():
		return false
	state = S.ADV
	_adv_t = 0.0
	_adv_hit = false
	_adv_dir = Vector3.ZERO
	_set_glow(Color(1.0, 0.3, 0.05), 0.7)
	_em.play("telegraph", _em.strike_at() / float(a["telegraph_s"]), 0.1, true)
	if advantage() == "charge" or advantage() == "call":
		_adv_cd = float(a["cooldown_s"])   # an interrupted one still has to recover
		_begin_ability(a)
	if advantage() in EnemyArt.KINDS:
		_adv_cd = float(a["cooldown_s"])
		if _art == null:
			_art = EnemyArt.new(self)
		_art.begin(advantage(), a)
	return true


# --- Charge, call for help and guard: visible on the creature itself (ability_fx.gd) -----------------------------------

var _ability_node: Node3D        ## trail or light pillar that lives with the move
var _wave_t := 0.0
var _lane_locked := false
var _shield: Node3D
var _guard_broken_until := 0.0


func _head(extra := 0.45) -> Vector3:
	return global_position + Vector3(0, body_height + extra, 0)


func _begin_ability(a: Dictionary) -> void:
	_clear_ability()
	if advantage() == "charge":
		DamageNumber.spawn(get_parent(), _head(), "CHARGE", "heavy")
		_set_glow(AbilityFx.CHARGE_COLOR, 0.45)
		var length := float(a["speed"]) * float(a["duration_s"])
		_blink_mark = AttackZone.create(length, atan(0.6 / length))
		get_parent().add_child(_blink_mark)
		_blink_mark.top_level = true
		_blink_mark.global_position = global_position + Vector3(0, 0.06, 0)
		_blink_mark.set_strength(0.35)
		_blink_mark.rotation.y = _facing
		_blink_mark.drape(atan(0.6 / length), length)
		_lane_locked = false
		Sfx.play_at("roar", global_position, 0.0, 0.2, 1.4)
	else:
		DamageNumber.spawn(get_parent(), _head(), "CALLS FOR HELP", "heavy")
		_set_glow(AbilityFx.CALL_COLOR, 0.45)
		_ability_node = AbilityFx.pillar()
		add_child(_ability_node)
		_wave_t = 0.0
		Sfx.play_at("roar", global_position, 4.0, 0.4)


func _clear_ability() -> void:
	if _art != null:
		_art.clear()
	if _ability_node != null and is_instance_valid(_ability_node):
		_ability_node.queue_free()
	_ability_node = null


## Windup of a charge or a call: the body leans, the marker follows until the direction locks, the shout pulses outward.
func _tick_ability_windup(a: Dictionary, delta: float) -> void:
	_model.rotation.x = lerp_angle(_model.rotation.x, deg_to_rad(float(a["lean_deg"])), minf(1.0, 8.0 * delta))
	if advantage() == "charge":
		if _blink_mark != null and _adv_dir == Vector3.ZERO:
			_blink_mark.rotation.y = _facing
		if _blink_mark != null and _adv_dir != Vector3.ZERO and not _lane_locked:
			_lane_locked = true   # direction fixed: the lane is laid onto the floor where the rush will go
			_blink_mark.rotation.y = atan2(-_adv_dir.x, -_adv_dir.z)
			var length := float(a["speed"]) * float(a["duration_s"])
			_blink_mark.drape(atan(0.6 / length), length)
		if _blink_mark != null:
			_blink_mark.set_progress(_adv_t / float(a["telegraph_s"]))
		return
	_wave_t -= delta
	if _wave_t <= 0.0:
		_wave_t = 0.4
		AbilityFx.wave(get_parent(), _head(-0.2), 4.0, 0.6)


func _tick_charge(a: Dictionary, delta: float) -> void:
	var tele := float(a["telegraph_s"])
	if _ability_node == null:
		_ability_node = AbilityFx.trail()
		add_child(_ability_node)
		_set_glow(AbilityFx.CHARGE_COLOR, 0.45)
		_facing = atan2(-_adv_dir.x, -_adv_dir.z)
		_em.play("sprint", 1.8, 0.08, true)
	var want := _player.global_position - global_position
	want.y = 0.0
	if want.length() > 0.5 and _adv_dir.dot(want.normalized()) > 0.5:   # bends a little after a target still ahead, never turns back
		var turn := deg_to_rad(float(a["steer_deg_s"])) * delta
		_adv_dir = _adv_dir.rotated(Vector3.UP, clampf(_adv_dir.signed_angle_to(want.normalized(), Vector3.UP), -turn, turn))
		_facing = atan2(-_adv_dir.x, -_adv_dir.z)
	velocity.x = _adv_dir.x * float(a["speed"])
	velocity.z = _adv_dir.z * float(a["speed"])
	var gap := Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z).length()
	if gap <= body_radius + _player.body_radius() + 0.35 and _strike_clear():
		AbilityFx.burst(get_parent(), _player.global_position + Vector3(0, 0.8, 0), AbilityFx.CHARGE_COLOR, 24, 5.0, 0.1)
		_player.take_hit(damage_value() * float(a["damage_mult"]), global_position, float(cfg["knockback"]) * 1.6, cfg["name"])
		landed_blow()
		_end_charge()
		return
	if _adv_t > tele + 0.1 and _hits_wall(_adv_dir):
		AbilityFx.burst(get_parent(), global_position + _adv_dir * 0.5 + Vector3(0, 0.8, 0), Color(0.7, 0.65, 0.55), 30, 6.0, 0.12)
		DamageNumber.spawn(get_parent(), _head(), "STUNNED", "sneak")
		_stun(float(a["stun_s"]))
		Fx.shake.emit(0.2, 0.3)
		return
	var ahead := global_position + _adv_dir * 1.0
	var q := PhysicsRayQueryParameters3D.create(ahead + Vector3(0, 0.5, 0), ahead + Vector3(0, -1.5, 0), 1)
	if _adv_t >= tele + float(a["duration_s"]) or get_world_3d().direct_space_state.intersect_ray(q).is_empty():   # run out, or a drop ahead
		_end_charge()


func _end_charge() -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	_set_glow(Color.BLACK)
	_clear_ability()
	_model.rotation.x = 0.0
	state = S.RECOVER
	_t = 0.0


func _hits_wall(dir: Vector3) -> bool:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if not (c.get_collider() is CharacterBody3D) and absf(c.get_normal().y) < 0.5 and c.get_normal().dot(dir) < -0.5:
			return true
	return false


func _stun(secs: float) -> void:
	_set_glow(Color.BLACK)
	_clear_ability()
	_model.rotation.x = 0.0
	velocity.x = 0.0
	velocity.z = 0.0
	state = S.STAGGER
	_stagger_t = 0.0
	_stagger_len = secs
	AbilityFx.stunned(get_parent(), _head(0.15), secs)


## Idle members of the same family close enough to hear the shout.
func _kin_to_call(radius: float) -> Array:
	var out: Array = []
	for o in get_tree().get_nodes_in_group("enemies"):
		var en := o as Enemy
		if en == null or en == self or en.is_dead or en.is_giant or en.dormant or en.ambusher or en.region_id != region_id or en.family() != family():
			continue
		if en.state in [S.CHASE, S.TELEGRAPH, S.STRIKE, S.RECOVER] or en.global_position.distance_to(global_position) > radius:
			continue
		out.append(en)
	return out


func _do_call(a: Dictionary) -> void:
	_model.rotation.x = 0.0
	AbilityFx.wave(get_parent(), global_position + Vector3(0, 0.3, 0), float(a["radius"]), 0.9)
	Fx.shake.emit(0.15, 0.4)
	for en: Enemy in _kin_to_call(float(a["radius"])):
		AbilityFx.link(get_parent(), _head(-0.2), en._head(0.0))
		DamageNumber.spawn(get_parent(), en._head(), "!", "taken")
		en.alarmed()


## Is the guard up right now? Only while fighting, never during or after its own swing, and not while broken.
func guard_up() -> bool:
	var g: Dictionary = DataDB.survival["guard"]
	return not is_dead and monster_id in (g["species"] as Array) and (state == S.CHASE or state == S.TELEGRAPH) and Time.get_ticks_msec() / 1000.0 >= _guard_broken_until


func _guard_faces(from_pos: Vector3) -> bool:
	var to := from_pos - global_position
	to.y = 0.0
	return to.length() < 0.01 or forward().dot(to.normalized()) >= cos(deg_to_rad(float(DataDB.survival["guard"]["half_angle_deg"])))


func _update_shield() -> void:
	var up := guard_up()
	if up and _shield == null:
		_shield = AbilityFx.shield(body_radius, body_height)
		add_child(_shield)
	if _shield != null:
		_shield.visible = up
		_shield.rotation.y = _facing


func _tick_adv(delta: float) -> void:
	if not _player_alive():
		state = S.IDLE
		return
	var a := _adv_cfg()
	_adv_t += delta
	if advantage() in EnemyArt.KINDS:
		_art.tick(delta, a)
		return
	var tele := float(a["telegraph_s"])
	if _adv_t < tele:
		_stop(delta)
		if advantage() == "charge" or advantage() == "call":
			_tick_ability_windup(a, delta)
		if _adv_t < tele * float(a.get("aim_lock", 0.7)):
			_face_player(delta, 8.0)   # suunta lukitaan aim_lock-kohdassa (oletus 70 %): liikkumalla ehtii väistää
		else:
			if _adv_dir == Vector3.ZERO:
				_adv_dir = _player.global_position + _player.velocity * float(a.get("lead_s", 0.0)) - global_position
				_adv_dir.y = 0.0
				_adv_dir = _adv_dir.normalized()
		return
	if _adv_dir == Vector3.ZERO:
		_adv_dir = -Vector3(sin(_facing), 0, cos(_facing))
	if advantage() == "charge":
		_tick_charge(a, delta)
		return
	_set_glow(Color.BLACK)
	if advantage() == "call":
		_do_call(a)
		_clear_ability()
		state = S.RECOVER
		_t = 0.0
		return
	if advantage() == "blink":
		EnemyArt.lesson("blink", true)
		_do_blink()
		return
	if advantage() == "leap":
		var dur := float(a["duration_s"])
		velocity.x = _adv_dir.x * float(a["speed"])
		velocity.z = _adv_dir.z * float(a["speed"])
		if not _adv_hit and global_position.distance_to(_player.global_position) < 1.3:
			_adv_hit = true
			_player.take_hit(damage_value() * float(a["damage_mult"]), global_position, cfg["knockback"], cfg["name"])
			landed_blow()
		if _adv_t >= tele + dur:
			_end_adv()
	else:
		var shot := EnemyProjectile.launch(get_parent(), global_position + Vector3(0, 0.9 * float(cfg.get("scale", 1.0)), 0), _adv_dir, float(a["projectile_speed"]), damage_value() * float(a["damage_mult"]), str(cfg["name"]), _player)
		shot.shooter = self
		if family() == "spider":
			shot.lob(8.0)
		_end_adv()


## Teleportti (survival.json advantages.blink): kohde pelaajan toisella puolella, kävelyverkolla ja samalla tasolla; kohta hohtaa maassa koko varoituksen ajan.
func _plan_blink(a: Dictionary) -> bool:
	var away := _player.global_position - global_position
	away.y = 0.0
	if away.length() < 0.1:
		return false
	var want := _player.global_position + away.normalized() * float(a["behind_m"])
	var map := get_world_3d().navigation_map
	var p := NavigationServer3D.map_get_closest_point(map, want)
	if Vector2(p.x - want.x, p.z - want.z).length() > 1.2 or absf(p.y - _player.global_position.y) > 1.5:
		return false
	_blink_to = p
	_clear_blink_mark()
	_blink_mark = AttackZone.create(float(a["marker_r"]), PI)
	get_parent().add_child(_blink_mark)
	_blink_mark.top_level = true
	_blink_mark.global_position = p
	_blink_mark.drape(PI, float(a["marker_r"]))
	_blink_mark.set_strength(0.6)
	_set_glow(Color(0.65, 0.35, 1.0), 0.9)
	Sfx.play_at("telegraph", p, 0.0, 0.2)   # kohta kuuluu sieltä, minne olento ilmestyy
	return true


func _clear_blink_mark() -> void:
	if _blink_mark != null and is_instance_valid(_blink_mark):
		_blink_mark.queue_free()
	_blink_mark = null


func _do_blink() -> void:
	_clear_blink_mark()
	if _blink_to != Vector3.INF:
		var puff := body_height * 2.2
		Flipbook.once(get_parent(), "shadow_puff", puff, global_position + Vector3(0, body_height * 0.5, 0))
		global_position = _blink_to + Vector3(0, 0.05, 0)
		Flipbook.once(get_parent(), "shadow_puff", puff, global_position + Vector3(0, body_height * 0.5, 0))
		velocity = Vector3.ZERO
		Sfx.play_at("voice_chitter", _blink_to, 2.0, 0.2)
	_blink_to = Vector3.INF
	_adv_cd = float(_adv_cfg()["cooldown_s"]) * GameState.rng.randf_range(0.9, 1.2)
	var to := _player.global_position - global_position
	_facing = atan2(-to.x, -to.z)
	_begin_telegraph()   # saapumisen jälkeen tavallinen iskun ennakko


## Kauhu (survival.json dread): jahdatessaan olento saa pelaajan kuulemaan ääniä suunnista, joissa ei ole mitään.
func _tick_dread(delta: float) -> void:
	if not _player_alive() or not is_aware_of_player():
		return
	var d: Dictionary = DataDB.survival["dread"]
	if global_position.distance_to(_player.global_position) > float(d["radius"]):
		return
	_dread_t -= delta
	if _dread_t > 0.0:
		return
	var ev: Array = d["every_s"]
	_dread_t = GameState.rng.randf_range(float(ev[0]), float(ev[1]))
	var pm: Array = d["phantom_m"]
	var ang := GameState.rng.randf() * TAU
	var at := _player.global_position + Vector3(cos(ang), 0.3, sin(ang)) * GameState.rng.randf_range(float(pm[0]), float(pm[1]))
	Sfx.play_at(str(d["sound"]), at, float(d["db"]), 0.0)
	if not _dread_told:
		_dread_told = true
		Events.message.emit(str(d["message"]), "info")


func _end_adv() -> void:
	_adv_cd = float(_adv_cfg()["cooldown_s"]) * GameState.rng.randf_range(0.9, 1.2)
	state = S.RECOVER
	_t = 0.0


func _tick_chase(delta: float) -> void:
	if not _player_alive():
		state = S.IDLE
		_t = 2.0
		return
	if _hesitate_t > 0.0:
		_hesitate_t -= delta
		_face_player(delta)
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var dist := global_position.distance_to(_player.global_position)
	_chase_t += delta
	var near_sense := dist < 4.0   # aivan lähellä pelaaja tuntuu kuulolla ja hajulla, vaikka väliin tulisi este
	var mind := _mind()
	if _can_notice_player() or _aggro_t > 0.0 or near_sense or (mind != null and _disengage_t <= 0.0 and mind.sees(360.0)):
		if mind != null:
			mind.saw(_player)
		_lost_t = 0.0
		_search_pos = _player.global_position
		_seen_now = true
	else:
		_lost_t += delta
		_seen_now = false
	# Takaa-ajon sitkeys määräytyy lajista ja läsnäolon syystä (data/survival.json), ei pelaajan staminasta.
	var cp := Survival.chase_params(monster_id, presence_reason)
	var tenacity := float(cp["tenacity"])
	# Jäljen menetys: liian kaukana tai ei havaintoa pitkään aikaan (näköyhteyden katkaisu, pimeys, hiipiminen) -> etsintä viimeisestä paikasta.
	var lose_r := maxf(float(cfg["lose_range"]) * tenacity, float(cfg["sight_range"]) * 1.3)   # sitkeys ei saa pudottaa jahtia näkökantaman sisälle
	var since_combat := Time.get_ticks_msec() / 1000.0 - Player.last_combat_s
	var esc := Survival.chase_escape(dist, _lost_t, not _player.sprinting, since_combat, lose_r, tenacity)
	if esc != "":   # jahti sitoutuu: lähellä tai taistelun jälkeen ei kadoteta; pako vaatii etäisyyden, pitkän näköyhteyden katkon ja hiljaisuuden
		_end_reason = esc
		_begin_search()
		return
	# Reviirin raja: reviiriä puolustava luovuttaa kaukana ankkuristaan; nälkäinen tai ryöstävä ei.
	var leash := float(cp["leash"])
	var pressed := engaged_with_player() or _now_s() - _face_off_s < float(DataDB.survival["chase"]["engaged_s"])
	var stretch := float(DataDB.survival["chase"]["engaged_extra_m"]) if pressed else 0.0
	if _rush_t > 0.0:
		pass
	elif defend_radius > 0.0:
		if _aggro_t > 0.0 and dist < 4.0:
			pass   # struck at close range: a defender answers even past its line
		elif _past_defence(stretch):
			if mind != null:
				_hold_ground("defend limit")
			else:
				_return_to_post()   # puolustaja palaa paikalleen kasvot uhkaan päin (ei etsintää, joka näytti pakenemiselta)
			return
	elif leash > 0.0 and (has_anchor or nest_id != "") and not is_giant:
		var outdoors := DataDB.has_region(region_id) and DataDB.region_def(region_id).has("outdoor")
		var limit := _leash_limit(leash * OUTDOOR_PURSUIT_ALLOWANCE if outdoors else leash)
		if global_position.distance_to(_leash_center()) > limit + stretch and not _standing_ground():
			if mind != null and not outdoors:
				_hold_ground("territory limit")
				return
			_disengage_t = 4.0
			if outdoors:
				_territory_reentry_radius = limit
				_aggro_t = 0.0
				_alert = 0.0
				_suspicious = false
			_end_reason = "territory limit"
			_begin_search()
			return
	# Raot ja matala katto: liian iso takaa-ajaja ei mahdu perässä.
	if dist > 2.5 and not is_giant and not pressed and not _fits_where_player_is():
		if mind != null:
			_hold_ground("low ceiling")
			return
		_disengage_t = 4.0
		_end_reason = "low ceiling"
		_begin_search()
		return
	# Väsyminen vain, jos takaa-ajaja on pelaajaa hitaampi: samannopeuksisesta ei pääse eroon pelkällä juoksemisella.
	var player_speed := Vector2(_player.velocity.x, _player.velocity.z).length()
	if _chase_speed() < player_speed * float(DataDB.survival["chase"]["give_up_slower_ratio"]) and _chase_t > float(cfg["chase_time"]) * tenacity and dist > 4.0:
		_disengage_t = 4.0
		_end_reason = "sitkeys"
		_begin_search()
		return
	if special != null and _seen_now and _strike_clear() and special.try_start(dist):
		state = S.SPECIAL
		_player.stand_up()
		return
	if dist <= cfg["attack_range"] and _strike_clear():
		_begin_telegraph(true)
		return
	# Syöksyhyökkäys liikkeestä (data/survival.json lunge): lataus alkaa jo syöksyetäisyydellä, jos pelaaja näkyy ja väli on vapaa
	if _seen_now and dist <= float(cfg["attack_range"]) + _lunge_reach() and _strike_clear():
		_begin_telegraph(true)
		return
	if _try_advantage(dist):
		return
	# At the last place it saw you and you are not there: that is the moment it loses you (it used to stand there still "chasing").
	if mind != null and not _seen_now and (Vector2(global_position.x - _search_pos.x, global_position.z - _search_pos.z).length() < float(Pursuit.cfg()["arrive_m"]) \
			or _blocked_t > 0.8 or _lost_t > float(Pursuit.cfg()["blind_max_s"])):
		_end_reason = "lost sight"
		_begin_search()
		return
	if mind != null and _seen_now:
		var way := mind.approach(dist)
		if way["wait"]:
			_stop(delta)
			_face_player(delta)
			return
		_move_to(way["pos"], _chase_speed() * float(way["speed"]), delta)
		return
	_move_to(_player.global_position if _seen_now else _search_pos, _chase_speed(), delta)   # ilman havaintoa kuljetaan viimeiseen tunnettuun paikkaan (ei huijata)


var _lunge := false   # takaa-ajon syöksyhyökkäys käynnissä (ennakoiva tähtäys, liikkeessä lataus, pidempi syöksy)
var _aim_at := Vector3.ZERO   # syöksyn tähtäyspiste; jäätyy, kun suunta lukitaan


## Syöksyhyökkäyksen luvut: data/survival.json lunge (oletus + lajikohtaiset ylitykset).
func _lunge_cfg() -> Dictionary:
	var l: Dictionary = DataDB.survival["lunge"]
	var d: Dictionary = (l["default"] as Dictionary).duplicate()
	d.merge((l.get("species", {}) as Dictionary).get(monster_id, {}), true)
	return d


## Etäisyys, jolla lataus alkaa attack_rangen lisäksi (kasvaa koon mukana, enintään syöksyn ylärajaan).
func _lunge_reach() -> float:
	var lp := _lunge_cfg()
	return float(lp["reach_m"]) * clampf(float(cfg.get("scale", 1.0)), 0.8, 2.0)


## Syöksyn yläraja metreinä: pelaajan juoksunopeus kertaa ennakkovaroitus kertaa turvakerroin.
func _lunge_cap() -> float:
	return float(DataDB.balance["player"]["run_speed"]) * _tele() * float(_lunge_cfg()["cap_frac"])


## Ennakoitu pelaajan paikka iskun hetkellä (liikesuunta kerrottuna jäljellä olevalla ajalla, rajattu).
func _lunge_aim(lp: Dictionary) -> Vector3:
	var left := maxf(_tele() - _t, 0.0) + float(cfg["strike_time"]) * 0.5
	var v := Vector3(_player.velocity.x, 0.0, _player.velocity.z)
	var off := v * left * float(lp["lead"])
	if off.length() > float(lp["lead_max_m"]):
		off = off.normalized() * float(lp["lead_max_m"])
	return _player.global_position + off


func _begin_search() -> void:
	_end_scent_investigation()
	_search_trip = false
	state = S.SEARCH
	_t = 0.0
	if _mind() != null:
		pursuit.start_look()


## Memory and searching for this creature, or null where the region does not use it.
func _mind() -> Pursuit:
	if pursuit == null and not is_giant and Pursuit.active(region_id):
		pursuit = Pursuit.new(self)
	return pursuit


## At the edge of its ground: no blind spell, it stays facing you and threatens.
func _hold_ground(reason: String) -> void:
	_end_scent_investigation()
	_end_reason = reason
	_aggro_t = 0.0
	state = S.SEARCH
	_t = 0.0
	_mind().start_hold()


func _tick_search(delta: float) -> void:
	if pursuit != null and pursuit.mode != "" and pursuit.tick(delta):
		return
	_t += delta
	if _can_notice_player():
		_notice()
		return
	if _scavenge_tick(delta):
		return
	if _learn_fx("search_mult") > 1.0 and _player_alive():
		var tr: Variant = GameState.freshest_drag_scent(global_position, region_id, _investigated_scent_positions)
		if tr != null:
			_search_pos = tr   # oppinut seuraa jälkiä
	var d := _search_pos - global_position
	d.y = 0.0
	# A search sent by the den (tribe_search) is a trip: it walks the whole way to the spot (it used to stop after 3 s, about 6 m, and the roused den
	# looked asleep), and the look-around time counts from arrival. A search for a lost player only goes a few metres.
	var trip := _search_trip and not _search_arrived
	if trip and _t >= TRIP_MAX_S:
		_search_trip = false
		state = S.IDLE
		_t = 2.0
		return
	if d.length() > 1.2 and (_t < 3.0 or (trip and _t < TRIP_MAX_S)):
		_move_to(_search_pos, _chase_speed() * (0.8 if trip else 0.55), delta)
	else:
		if trip:
			_search_arrived = true
			_t = 0.0
		_stop(delta)
		_look_step(delta)
	if (not trip or _search_arrived) and _t >= float(cfg["search_time"]) * _learn_fx("search_mult"):
		_search_trip = false
		state = S.IDLE
		_t = 2.0
		_lost_the_player()


var _face_off_s := -1000.0   ## the player last walked up to it while it held the edge of its ground


func _past_defence(stretch: float) -> bool:
	return _player.global_position.distance_to(defend_center) > defend_radius + stretch or global_position.distance_to(defend_center) > defend_radius + 3.0 + stretch


func landed_blow() -> void:
	_hit_player_s = _now_s()


## It traded a blow with the player moments ago and is still close: not the time to give up, whatever its territory says.
func engaged_with_player() -> bool:
	var c: Dictionary = DataDB.survival["chase"]
	return _player_alive() and _now_s() - maxf(_struck_by_player_s, _hit_player_s) < float(c["engaged_s"]) \
			and global_position.distance_to(_player.global_position) < float(c["engaged_m"])


## Someone else is still on the player: one creature giving up is not an escape.
func _others_still_after_player() -> bool:
	for o in get_tree().get_nodes_in_group("enemies"):
		var other := o as Enemy
		if other != null and other != self and not other.is_dead and not other.provoked_by_war() \
				and other.state in [S.CHASE, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER, S.ADV, S.SPECIAL]:
			return true
	return false


func provoked_by_war() -> bool:
	return _war and _prey != null and _grudge_foe > _grudge_player


func _lost_the_player() -> void:
	if _chase_t >= 3.0 and _player_alive() and not engaged_with_player():
		Events.counter.emit("escapes", 1.0)
		_learn_note("lost_player")
		if not _others_still_after_player():
			Events.message.emit("[The enemy lost your trail. You escaped.]", "info")
	_chase_t = 0.0


func _begin_telegraph(lunge := false) -> void:
	state = S.TELEGRAPH
	if _player != null and is_instance_valid(_player) and not _player.attack_windup_active():
		_player.stand_up()   # hyökkäys pakottaa pelaajan pois kyyrystä, paitsi pelaajan oman iskun latauksen aikana
	_lunge = lunge
	_t = 0.0
	_aim_at = _player.global_position if _player != null and is_instance_valid(_player) else global_position
	Sfx.play_at("telegraph", global_position, 0.0, 0.2)   # iskun ennakko kuuluu ennen iskua
	_set_glow(Color(1.0, 0.45, 0.05), 0.5)
	# Animaation valmistautumisosa venytetään ennakkovaroituksen mittaiseksi
	_em.play("telegraph", _em.strike_at() / _tele(), 0.1, true)
	_show_zone()


## True once the wind-up has passed aim_lock: the strike direction is fixed, so a sidestep or a change of direction gets clear.
func aim_locked() -> bool:
	return _t >= _tele() * float(_lunge_cfg()["aim_lock"])


func _tick_telegraph(delta: float) -> void:
	_t += delta
	var locked := aim_locked()
	if _lunge and _player_alive():
		# Lataus liikkeessä: lähestyy ja kääntyy pelaajan ennakoituun paikkaan lukitukseen asti (suoraan juokseminen ei vie ohi); sen jälkeen suunta ja kohde pysyvät
		var lp := _lunge_cfg()
		if not locked:
			_aim_at = _lunge_aim(lp)
		var facing0 := _facing
		var flat := Vector2(_aim_at.x - global_position.x, _aim_at.z - global_position.z).length()
		if flat > float(cfg["attack_range"]) * 0.6:
			_move_to(_aim_at, _chase_speed() * float(lp["windup_move"]), delta)
		else:
			_stop(delta)
		if locked:
			_facing = facing0   # liikkuminen ei saa kääntää lukittua iskua
		else:
			var to := _aim_at - global_position
			_facing = lerp_angle(_facing, atan2(-to.x, -to.z), minf(1.0, _turn * 0.6 * float(lp["turn_mult"]) * delta))
	else:
		_stop(delta)
		if _player_alive() and not locked:
			_face_player(delta, _turn * 0.6)
	for m in _em.mats:
		m.emission_energy_multiplier = 0.03 + 0.16 * (_t / _tele())   # iskun ennakko näkyy, muodot jäävät
	if _t >= _tele():
		state = S.STRIKE
		_t = 0.0
		_strike_hit_done = false
		_strike_connected = false
		_set_glow(Color.BLACK, 1.0)
		var sh := float(cfg.get("shake_on_strike", 0.0))
		if sh > 0.0 and _player_alive() and global_position.distance_to(_player.global_position) < 14.0:
			Fx.shake.emit(sh, 0.35)
		# Loppuosa animaatiosta iskun + toipumisen ajalle
		var rest_len := _em.attack_len() - _em.strike_at()
		_em.set_speed(rest_len / (float(cfg["strike_time"]) + float(cfg["recover_time"])))


## Isku ei osu kiven läpi: väli lyöjän rinnan ja pelaajan välillä on oltava vapaa (maailman törmäys).
func _strike_clear() -> bool:
	return Reach.can_hit(get_world_3d().direct_space_state, global_position, body_height, _player.global_position, _player.body_height())


func _tick_strike(delta: float) -> void:
	_t += delta
	var fwd := Vector3(-sin(_facing), 0, -cos(_facing))
	var st := float(cfg["strike_time"])
	var ss := float(cfg["strike_speed"])
	if _lunge:
		var lp := _lunge_cfg()
		st *= float(lp["strike_time_mult"])
		ss = minf(ss * float(lp["strike_speed_mult"]), _lunge_cap() / st)   # syöksy ei ylitä pelaajan juoksunopeutta kertaa ennakkovaroitus
	# Syöksy pysähtyy kohteen kohdalle: muuten törmäys liu'uttaa lyöjän ohi ja isku menee paikallaan seisovan vierestä
	if _player_alive():
		var gap := Vector2(_player.global_position.x - global_position.x, _player.global_position.z - global_position.z)
		var ahead := gap.dot(Vector2(fwd.x, fwd.z))
		if ahead > 0.0 and gap.length() <= body_radius + _player.body_radius() + 0.25:
			ss = 0.0
	velocity.x = fwd.x * ss
	velocity.z = fwd.z * ss
	# Syöksyssä osuma tarkistetaan koko iskun ajan (liikkuva pelaaja ei karkaa yhden hetken tarkistuksesta); muuten yksi tarkistus 40 % kohdalla
	if not _strike_hit_done and _t >= st * 0.4 and _player_alive():
		if not _lunge:
			_strike_hit_done = true
		var to := _player.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		var reach := float(cfg["attack_range"]) + 0.5 + (float(_lunge_cfg()["hit_reach_bonus"]) if _lunge else 0.0)
		if dist <= reach and fwd.dot(to / maxf(dist, 0.01)) > float(_lunge_cfg()["hit_arc_dot"]) and _strike_clear():
			var hp0 := _player.vitals.hp
			_player.take_hit(damage_value(), global_position, cfg["knockback"], cfg["name"], "physical", threat_text() != "weaker")   # a weaker enemy's basic attack hurts but cannot stagger or push the player
			_strike_hit_done = true
			_strike_connected = true
			landed_blow()
			if _lunge and _player.vitals.hp < hp0:
				var lp2 := _lunge_cfg()
				_player.apply_slow(float(lp2["hit_slow_mult"]), float(lp2["hit_slow_s"]))
	if _t >= st:
		# iskun väistäminen liikkumalla ansaitsee väistön (data/survival.json -> dodge)
		if not _strike_connected and _player_alive() and global_position.distance_to(_player.global_position) <= float(DataDB.survival["dodge"]["evade_range"]):
			Events.counter.emit(str(DataDB.survival["dodge"]["unlock_counter"]), 1.0)
		if not _strike_connected and _player_alive():
			_learn_note("missed")
		state = S.RECOVER
		_t = 0.0


func _tick_recover(delta: float) -> void:
	_stop(delta)
	_t += delta
	if _t >= float(cfg["recover_time"]) * _learn_fx("recover_mult"):
		state = S.CHASE
		_lost_t = 0.0


func _tick_stagger(delta: float) -> void:
	_stagger_t += delta
	velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	if _stagger_t >= _stagger_len:
		if _after_stagger_flee:
			_after_stagger_flee = false
			_begin_flee(_player, 4.0, false)
			return
		state = S.HUNT if _war and _prey != null and is_instance_valid(_prey) and not _prey.is_dead and _grudge_foe > _grudge_player else S.CHASE
		_lost_t = 0.0


# --- Vahinko ----------------------------------------------------------------

func forward() -> Vector3:
	return Vector3(-sin(_facing), 0, -cos(_facing))


## Vihollinen on huomannut pelaajan tai takaa-ajo on käynnissä (jahti, etsintä, hyökkäysvaiheet): zoom-tila lukitaan.
func is_aware_of_player() -> bool:
	return not is_dead and state in [S.CHASE, S.SEARCH, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER, S.ADV, S.SPECIAL, S.HUNT]


## The player slipped away through nothing: search where they were last.
func lose_track(last_seen: Vector3) -> void:
	_search_pos = last_seen
	_aggro_t = 0.0
	provoked = false
	_clear_ability()
	state = S.SEARCH
	_t = 0.0


## A body on the ground is nothing to fight. Giants and the large are not so easily fooled, nor is anything already at your throat.
func can_be_fooled() -> bool:
	return not is_giant and str(cfg.get("size_class", "")) != "large" and not (state in [S.STRIKE, S.SPECIAL])


func forget_player() -> void:
	_aggro_t = 0.0
	provoked = false
	_clear_ability()
	state = S.IDLE
	_t = 0.0


## A guardian bowing to the city's heir (world/city/heir_trials.gd): lets go of whatever it was after, turns toward `seat` and kneels a while.
var kneel_t := 0.0


func kneel_to(seat: Vector3, secs: float) -> void:
	forget_player()
	calm_t = secs
	kneel_t = secs
	velocity = Vector3.ZERO
	var to := seat - global_position
	if Vector2(to.x, to.z).length() > 0.1:
		_facing = atan2(-to.x, -to.z)


## A sleeping guardian whose word stone was taken (world/city/guardian_heart.gd): it dies where it kneels, cold stone, without a sound
## the others answer. Remembered as fallen like any other kill.
func unmake() -> void:
	if is_dead:
		return
	killed_by_player = true
	dies_silently = true
	hp = 0.0
	_die()


## Turns its back on `from` and stays busy for `secs` seconds (or until disturbed).
func calm(from: Vector3, secs: float) -> void:
	calm_t = secs
	state = S.IDLE
	var away := global_position - from
	if Vector2(away.x, away.z).length() > 0.1:
		_facing = atan2(-away.x, -away.z)


func _tick_calm(delta: float) -> void:
	calm_t -= delta
	var disturbed := provoked or _aggro_t > 0.0 or not (state in [S.IDLE, S.WANDER])
	if not disturbed and _player_alive() and _player is Player:
		var pl := _player as Player
		var c: Dictionary = DataDB.hints["first_encounter"]
		var d := global_position.distance_to(pl.global_position)
		var loud := not pl.sneaking and Vector2(pl.velocity.x, pl.velocity.z).length() > 0.5
		disturbed = d < float(c["touch_range"]) or (loud and d < float(c["loud_range"]))
		_check_stealth_pass(delta)
	if disturbed:
		calm_t = 0.0
		return
	_stop(delta)


## Ei ole huomannut pelaajaa: vaeltaa tai seisoo. Hyökkäys silloin on "huomaamaton".
func is_unaware() -> bool:
	return state == S.IDLE or state == S.WANDER


func take_hit(amount: float, from_pos: Vector3, knockback: float, heavy: bool, sneak: bool = false, side: bool = false, attacker: Node = null) -> void:
	if is_dead or buried or ambusher:   # a hidden ambusher cannot be struck
		return
	calm_t = 0.0
	madness_kind = ""
	killed_by_player = attacker is Player
	if state == S.RECOVER:
		_learn_note("punished_recover")
		amount *= _learn_fx("recover_dmg_mult")
	var blocked := false
	var melee := attacker as Player
	if melee != null and melee.state == Player.State.ATTACK and not sneak and guard_up() and _guard_faces(from_pos):
		var g: Dictionary = DataDB.survival["guard"]
		var front := global_position + forward() * (body_radius + 0.4) + Vector3(0, body_height * 0.55, 0)
		if melee._atk_heavy:
			_guard_broken_until = Time.get_ticks_msec() / 1000.0 + float(g["broken_s"])
			AbilityFx.burst(get_parent(), front, AbilityFx.GUARD_COLOR, 40, 6.0, 0.16)
			DamageNumber.spawn(get_parent(), _head(), "GUARD BROKEN", "sneak")
			Sfx.play_at("step_stone", global_position, 6.0, 0.1, 0.7)
		else:
			blocked = true
			amount *= float(g["block_mult"])
			knockback = 0.0
			AbilityFx.burst(get_parent(), front, Color(0.85, 0.95, 1.0), 12, 3.5, 0.07)
			DamageNumber.spawn(get_parent(), _head(0.1), "BLOCKED", "avoid")
			Sfx.play_at("step_stone", global_position, 4.0, 0.1, 1.8)
			if GameState.run != null and not GameState.run.discovered.has("hint_guard"):
				GameState.run.discovered["hint_guard"] = true
				Events.message.emit(str(g["hint"]), "hint")
	if exposed_t > 0.0:
		amount *= exposed_mult
	hp -= amount
	_territory_reentry_radius = 0.0
	if attacker is Player:
		(attacker as Player).arrival_safe_t = 0.0   # the player started it: no more calm
		(attacker as Player).slipped_t = 0.0
		_struck_by_player_s = _now_s()
		_fade_grudges()
		_grudge_player += amount
		# self-defence: it may fight from where it is struck, but a string of blows cannot walk its territory across the area
		var home := _home_center()
		_engage_at = home + (global_position - home).limit_length(float(DataDB.survival["chase"]["errand_max_m"])) if has_anchor or nest_id != "" else global_position
		_disengage_t = 0.0
		_rush_t = maxf(_rush_t, STRUCK_RUSH_S)
	if is_giant and not enraged and hp > 0.0 and hp / max_hp <= float(cfg["enrage"]["enrage_hp_frac"]):
		_enrage()
	provoked = true
	dormant = false
	sleeping = false
	if is_giant or has_meta("tribe_leader"):
		roar()
	_aggro_t = float(DataDB.ecology["nest"].get("aggro_memory", 6.0))
	GameState.note_noise(global_position)
	if ambusher:
		spring()
	DamageNumber.spawn(get_parent(), global_position + Vector3(0, 1.5 * float(cfg["scale"]), 0), DamageNumber.fmt(amount), "sneak" if sneak else ("heavy" if heavy else "hit"))
	Events.enemy_hit.emit(self)
	_flash(Color(1, 1, 1), 0.1, 0.1)
	var away := global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	if attacker is Player and not blocked:
		CombatImpact.hit(self, from_pos, heavy, hp <= 0.0)
		_jolt(away, heavy)
	var kb_mult := float(cfg.get("knockback_mult", 1.0))
	velocity.x = away.x * knockback * kb_mult
	velocity.z = away.z * knockback * kb_mult
	_model.scale = _base_scale * Vector3(1.06, 0.94, 1.06)
	create_tween().tween_property(_model, "scale", _base_scale, 0.2)
	if hp <= 0.0 and not heavy and not sneak and attacker is Player and _can_reknit():
		_begin_reknit()
		return
	if hp <= 0.0:
		killed_unaware = sneak
		_die()
		return
	# Pako, kun HP laskee rajan alle (kerran).
	var flee_frac := float(cfg["flee_hp_frac"])
	if flee_frac > 0.0 and not _flee_used and hp / max_hp < flee_frac:
		_flee_used = true
		_set_glow(Color.BLACK)
		_begin_flee(_player, 3.5, true)
		_alert_kin()
		return
	# Sitkeys (data/survival.json -> poise): koko ratkaisee, kuka keskeytyy; keskeytyksen jälkeen vihollinen on hetken immuuni uudelle keskeytykselle;
	# sivukohde (raskaan iskun toissijainen osuma) ei horju eikä keskeydy.
	var pz: Dictionary = DataDB.survival["poise"]
	var now := Time.get_ticks_msec() / 1000.0
	var ratio := maxf(float(cfg["scale"]) / maxf(_player.size_scale() if _player != null else 1.0, 0.1), float(pz["min_ratio"]))
	var eff_poise := float(cfg["poise"]) * pow(ratio, float(pz["size_poise_exp"]))
	var attacking := state == S.TELEGRAPH or state == S.STRIKE or state == S.ADV or state == S.SPECIAL
	var immune := now < _stagger_immune_until
	var interrupts := heavy and amount >= eff_poise
	var light_ok := ratio <= float(pz["light_stagger_max_ratio"])   # kevyt isku horjauttaa vain oman kokoista tai pienempää
	var staggers := (interrupts if attacking else (heavy or light_ok))
	if state == S.ADV and advantage() == "drain" and attacker is Player and not side:
		DamageNumber.spawn(get_parent(), _head(), "BROKEN", "sneak")
		_stun(float(_adv_cfg()["stun_s"]))
	elif state == S.ADV and advantage() == "call" and melee != null and melee._atk_heavy and not side:
		DamageNumber.spawn(get_parent(), _head(), "SILENCED", "sneak")
		_stun(float(_adv_cfg()["stun_s"]))
	elif staggers and not immune and not side and not blocked:
		if attacking:
			_set_glow(Color.BLACK)
		state = S.STAGGER
		_stagger_t = 0.0
		_stagger_len = 0.55 if heavy else 0.3
		_stagger_immune_until = now + _stagger_len + float(pz["immunity_s"])
		if not _em.play("hit", 1.0, 0.04, true):
			_flinch(heavy)
	if not side:
		_note_flurry(now, attacking)
	_alert_kin()
	_settle_after_damage()


var _reknit_used := false


func _can_reknit() -> bool:
	return not _reknit_used and "reknit" in advantage_list() and randf() < float(DataDB.survival["advantages"]["reknit"]["chance"])


## Falls apart instead of dying: one more blow ends it, otherwise it stands up again (EnemyArt "reknit").
func _begin_reknit() -> void:
	_reknit_used = true
	hp = 1.0
	_clear_zone()
	_clear_ability()
	_set_glow(Color.BLACK)
	velocity = Vector3.ZERO
	_adv_kind = "reknit"
	_adv_t = 0.0
	state = S.ADV
	if _art == null:
		_art = EnemyArt.new(self)
	_art.begin("reknit", _adv_cfg())


## Jatkuva hakkaaminen: kun osumia tulee tiheään, laji reagoi omalla tavallaan (data/survival.json -> poise.reactions): perääntyy, väistää sivuun tai vastaiskee.
func _note_flurry(now: float, attacking: bool) -> void:
	var pz: Dictionary = DataDB.survival["poise"]
	_hit_times.append(now)
	while not _hit_times.is_empty() and now - _hit_times[0] > float(pz["streak_window_s"]):
		_hit_times.pop_front()
	var reaction := str(pz["reactions"].get(monster_id, ""))
	if reaction == "" or is_giant or is_dead or _hit_times.size() < int(pz["streak_hits"]) or now < _flurry_cd_until or attacking:
		return
	_hit_times.clear()
	_flurry_cd_until = now + float(pz["reaction_cooldown_s"])
	match reaction:
		"retreat":
			_begin_flee(_player, float(pz["retreat_s"]), true)
		"sidestep":
			var away := (global_position - _player.global_position) if _player != null else Vector3.FORWARD
			away.y = 0.0
			var side_dir := Vector3(-away.z, 0.0, away.x).normalized() * (1.0 if randf() < 0.5 else -1.0)
			state = S.STAGGER
			_stagger_t = 0.0
			_stagger_len = float(pz["sidestep_s"])
			velocity.x = side_dir.x * float(pz["sidestep_speed"])
			velocity.z = side_dir.z * float(pz["sidestep_speed"])
			_stagger_immune_until = now + _stagger_len + float(pz["immunity_s"])
		"counter":
			_begin_telegraph()   # vastaisku: vihollinen lataa iskun heti


## Vahingon jälkeen ei koskaan välinpitämättömyyttä: luonne ratkaisee, taistellaanko vai paetaanko.
func _settle_after_damage() -> void:
	if is_dead or state == S.FLEE or state == S.TELEGRAPH or state == S.STRIKE or state == S.ADV or state == S.SPECIAL:
		return
	if state == S.HUNT and _war and _grudge_foe > _grudge_player:
		return   # the creature biting it has hurt it more than the player has
	if _fights_when_hurt():
		_chase_after_damage()
	elif state != S.STAGGER:
		_begin_flee(_player, 4.0, false)
	else:
		_after_stagger_flee = true


func _fights_when_hurt() -> bool:
	return is_giant or not (temper_of() in ["passive", "skittish"]) or _flee_used


## Arka eläin (temper "skittish") lähtee karkuun, kun pelaaja tulee liian lähelle; hiipivä pääsee puolta lähemmäs.
func _tick_skittish() -> void:
	if temper_of() != "skittish" or not (state == S.IDLE or state == S.WANDER) or not _player_alive() or GameState.ghost_mode:
		return
	var reach := float(cfg.get("trigger_range", 8.0)) * (0.5 if _player.sneaking else 1.0)
	if global_position.distance_to(_player.global_position) < reach:
		_begin_flee(_player, 5.0, false)


func _chase_after_damage() -> void:
	if state != S.STAGGER:
		state = S.CHASE
		_lost_t = 0.0
		_chase_t = 0.0


## Taistelun ääni: saman lajin pesättömät yksilöt kuuloetäisyydellä heräävät ja reagoivat luonteensa mukaan. Pesän asukkaiden puolesta päättää
## pesä (rajattu apu, Nest.combat_heard), jottei yksi taistelu pesän laidalla herätä koko pesää.
func _alert_kin() -> void:
	_alarm_group()
	var own := den_node != null and is_instance_valid(den_node) and den_node.has_method("combat_heard")
	if own:
		den_node.combat_heard(self)
	var r := float(DataDB.ecology["nest"].get("combat_alert_radius", 14.0))
	for o in get_tree().get_nodes_in_group("enemies"):
		var en := o as Enemy
		if en == null or en == self or en.is_dead or en.region_id != region_id:
			continue
		if en.monster_id != monster_id and not _is_ally_of(en):
			continue   # own species, or a faction allied with ours (magma lizards and stone folk answer each other)
		if en.den_node != null and is_instance_valid(en.den_node) and en.den_node.has_method("combat_heard"):
			continue   # toisen (tai saman) pesän asukas: pesä päättää
		if en.global_position.distance_to(global_position) <= r:
			en.heard_combat()


func _is_ally_of(o: Enemy) -> bool:
	var a := faction_id()
	var b := o.faction_id()
	return a != "" and b != "" and Factions.relation(a, b) >= float(Factions.cfg()["thresholds"]["allied"])


## Kuuli lajitoverin taistelun: herää ja taistelee tai pakenee luonteensa mukaan.
func heard_combat() -> void:
	if is_dead or (giant != null and not provoked):
		return   # noise alone does not anger a giant
	_find_player()
	if _no_hearsay():
		return
	dormant = false
	sleeping = false
	_aggro_t = float(DataDB.ecology["nest"].get("aggro_memory", 6.0))
	if ambusher:
		spring()
		return
	if state in [S.CHASE, S.FLEE, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER]:
		return
	if not _player_alive():
		return
	if _fights_when_hurt() or temper_of() == "territorial":
		_chase_after_damage()
	else:
		_begin_flee(_player, 4.0, false)


func _tick_flee(delta: float) -> void:
	_t += delta
	if _threat == null or not is_instance_valid(_threat) or (_threat is Enemy and (_threat as Enemy).is_dead) or (_threat is Player and not _player_alive()):
		state = S.IDLE
		_t = 1.0
		return
	# Pako kulkee navigointireittiä päämäärään (oma pesä tai suojaisa verkon piste, joka on reittiä pitkin kauempana uhkasta), ei suoraan poispäin seinää päin.
	_flee_goal_t -= delta
	if _flee_goal == Vector3.INF or _flee_goal_t <= 0.0 or global_position.distance_to(_flee_goal) < 1.5:
		_flee_goal = _pick_flee_goal()
		_flee_goal_t = 1.2
	var spd := _chase_speed() * 0.9
	# A wounded retreat (hp trigger) in a region with the smarter chase does not end on a timer: it lasts until contact is broken, then the creature
	# hides and slowly recovers; if the player comes close again it runs again, and it only turns on the player when truly cornered.
	var hurt_retreat := _flee_to_chase and _threat is Player and Pursuit.active(region_id)
	var thr_d := global_position.distance_to(_threat.global_position)
	if hurt_retreat:
		var rc: Dictionary = DataDB.survival["pursuit"].get("retreat", {})
		var seen := thr_d < float(rc.get("watch_m", 12.0)) and _has_los_to_player()
		_flee_clear_t = 0.0 if (seen or thr_d < float(rc.get("near_m", 6.0))) else _flee_clear_t + delta
		if not _hurt_hidden and (_flee_clear_t > float(rc.get("clear_s", 2.5)) or thr_d > float(rc.get("gone_m", 18.0))):
			_hurt_hidden = true
		elif _hurt_hidden and thr_d < float(rc.get("near_m", 6.0)) and _has_los_to_player():
			_hurt_hidden = false
			_flee_goal = Vector3.INF
			_flee_goal_t = 0.0
		if _hurt_hidden:
			hp = minf(max_hp, hp + max_hp * float(rc.get("regen_per_s", 0.012)) * delta)
			_stop(delta)
			if hp >= max_hp * float(rc.get("recover_frac", 0.6)) or _t > float(rc.get("max_hide_s", 120.0)):
				_hurt_hidden = false
				_flee_used = false   # recovered: may retreat again when hurt later
				_flee_goal = Vector3.INF
				state = S.IDLE
				_t = 2.0
			return
	if _flee_goal == Vector3.INF:
		# nurkkaan ajettu: ei reittiä poispäin, joten kääntyy ja taistelee (pelaajaa vastaan) tai jää paikalleen uhkaa kohti
		_flee_cornered_t += delta
		var to := _threat.global_position - global_position
		_facing = lerp_angle(_facing, atan2(-to.x, -to.z), minf(1.0, 10.0 * delta))
		_stop(delta)
		if _flee_cornered_t > 0.4 and _threat is Player and (not hurt_retreat or thr_d < 4.5):
			_flee_cornered_t = 0.0
			state = S.CHASE
			_lost_t = 0.0
			return
	else:
		_flee_cornered_t = 0.0
		if _threat is Player and global_position.distance_to(_threat.global_position) > 6.0 and not _has_los_to_player():
			spd *= 0.6   # näköyhteys katkesi: hidastaa, täysi juoksu vain jos uhka seuraa
		_move_to(_flee_goal, spd, delta)
	if _t >= _flee_len and not hurt_retreat:
		if _flee_to_chase:
			state = S.CHASE
			_lost_t = 0.0
		else:
			state = S.IDLE
			_t = 2.0
		_flee_goal = Vector3.INF


## Pakenemisen päämäärä: oma pesä (pelokkaat lajit, `flee_home`) tai verkon piste, jonne reitti ei kulje uhkan läpi ja joka on uhkasta kauempana kuin nykyinen paikka. Vector3.INF = ei reittiä (nurkassa).
func _pick_flee_goal() -> Vector3:
	var nmap := nav.get_navigation_map()
	if NavigationServer3D.map_get_iteration_id(nmap) <= 0 or NavigationServer3D.map_get_regions(nmap).is_empty() or _open_ground():
		return global_position + (global_position - _threat.global_position).normalized() * 8.0   # ei verkkoa (testimaailma, metsätie): suoraan poispäin
	var tp := _threat.global_position
	var cands: Array = []
	var homeward := nest_id != "" and bool(Ecology.species(monster_id).get("flee_home", false))
	if homeward:
		cands.append(nest_pos)
	var a0 := randf() * TAU
	for k in 12:
		var a := a0 + TAU * float(k) / 12.0
		var r := 7.0 + float(k % 3) * 4.0
		cands.append(NavigationServer3D.map_get_closest_point(nmap, global_position + Vector3(cos(a), 0, sin(a)) * r))
	var best := Vector3.INF
	var best_score := -INF
	var here := Vector2(global_position.x - tp.x, global_position.z - tp.z).length()
	for i in cands.size():
		var c: Vector3 = cands[i]
		var path := NavigationServer3D.map_get_path(nmap, global_position, c, true)
		if path.size() < 2 or Vector2(path[path.size() - 1].x - c.x, path[path.size() - 1].z - c.z).length() > 1.5:
			continue
		var plen := 0.0
		var safe_route := true
		for j in range(1, path.size()):
			var from := Vector2(path[j - 1].x - tp.x, path[j - 1].z - tp.z)
			var to := Vector2(path[j].x - tp.x, path[j].z - tp.z)
			var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, from, to)
			# A route starting inside the danger radius must be allowed to move out.
			if closest.length() + 0.05 < minf(from.length(), 2.5):
				safe_route = false
				break
			plen += path[j].distance_to(path[j - 1])
		var dist := Vector2(c.x - tp.x, c.z - tp.z).length()
		if not safe_route or dist < here + 2.0:
			continue   # reitti kulkee uhkan ohi tai päämäärä ei ole kauempana
		var score := dist - 0.3 * plen + (8.0 if (homeward and i == 0) else 0.0)
		if score > best_score:
			best_score = score
			best = c
	return best


## Arviointitaso määrää, kuinka paljon kohteesta paljastuu.
func appraise_lines(level: int) -> Array:
	var lines: Array = [str(cfg["name"]) + ("  (rare individual)" if rare else "")]
	if level < 2:
		var impression := str(DataDB.survival["threat"]["impressions"].get(threat_text(), ""))
		if impression != "":
			lines.append(impression)
	if level >= 2:
		lines.append("HP  %d / %d" % [maxf(hp, 0.0), max_hp])
		lines.append("Threat level: %s" % threat_text())
	if level >= 3:
		lines.append("Damage %d   ·   Speed %.1f" % [damage_value(), _chase_speed()])
	if level >= 3 and is_hungry():
		lines.append("Hungry")
	if level >= 4 and monster_id in (DataDB.survival["guard"]["species"] as Array):
		lines.append("Edge: guard")
	if level >= 4 and advantage() != "":
		lines.append("Edge: %s" % ", ".join(advantage_list().map(func(k: String) -> String: return str({"leap": "short leap", "ranged": "ranged attack", "charge": "charge", "call": "calls for help", "blink": "vanishing step", "spikes": "ground spikes", "burrow": "burrowing", "drain": "life drain", "web": "snaring web", "embers": "burning ground", "volley": "shard volley", "reknit": "rebuilds itself"}.get(k, "?")))))
	if level >= 4:
		lines.append(str(cfg["appraise_weakness"]))
	if level >= 5:
		lines.append(str(cfg["appraise_secret"]))
	return lines


## Uhka suhteessa pelaajaan: montako osumaa kummallakin kestää toisen kaatamiseen (Arviointi kertoo, onko vastus ylivoimainen).
## The rating is fixed for the whole fight (7.12.2026, user): the enemy's full HP against the player's full HP, so wearing an enemy down
## neither lowers its label nor does a low-HP player inflate it. The kill XP booster and the appraisal use the same value.
func threat_text() -> String:
	return threat_text_at(maxf(max_hp, 1.0))


func threat_text_at(hp_for_ratio: float) -> String:
	_find_player()
	if _player == null or not (_player is Player):
		return "?"
	var pl := _player as Player
	var r := pl.run   # permanent stats only: temporary boosts do not relabel a fight
	var ratio := CombatMath.threat_ratio(pl.vitals.max_hp, r.stat("attack"), CombatMath.defense(r.stat("defense"), r.mod("defense_add")), r.mod("damage_mult"), hp_for_ratio, damage_value())
	var speed := Survival.attack_speed_factor(Survival.attack_cycle(cfg, _tele_mult))
	return Survival.threat_label(ratio * speed)


func _die() -> void:
	if killed_by_enemy and _now_s() - _struck_by_player_s < float(DataDB.survival["assist"]["window_s"]):
		GameState.award_assist(self)
	_clear_zone()
	_clear_blink_mark()
	_clear_ability()
	if _shield != null:
		_shield.visible = false
	if special != null:
		special.clear()
	is_dead = true
	state = S.DEAD
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3.ZERO
	if not killed_by_enemy:
		GameState.kills += 1
		Events.enemy_killed.emit(self)
		if killed_by_player:
			EnemyArt.lesson_from_kill(monster_id)
	Events.enemy_died.emit(self)
	if killed_by_player and nest_id == "" and not dies_silently:
		_alert_kin()   # a lone roamer's kill is heard by its partners (a gecko's mate did not notice the player; 11.12.2026 F8)
	if not dies_silently and not killed_by_enemy:
		Awareness.broadcast(get_tree(), "death", global_position, self, nest_id)   # toverin kuolema kuuluu ja näkyy lähellä oleville
	_drop_items()
	_em.set_posture({})   # lajin asento (polvet, lantio, kädet) pois: ruumis makaa kuolema-animaation mukaan
	if not _em.play("death", 1.4, 0.08, true):
		_em.set_speed(0.0)   # ei kuolema-animaatiota: kävely-/juoksusilmukka ei jatku ruumiilla
		var dt := create_tween()
		dt.tween_property(_model, "rotation_degrees", _em.death_rotation(), 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	if _em.dies_on_back:   # a dead spider ends up belly up
		var roll := create_tween().set_parallel()
		roll.tween_property(_model, "rotation:z", PI, 0.6).set_delay(0.25)
		roll.tween_property(_model, "rotation:x", 0.0, 0.3)
	# The body is kept on the floor all through the fall, so it is at the right height as it lands (a death clip's hip height does not fit
	# every model, and the roll turns a spider's back down through the floor)
	_corpse_floor = _floor_below_corpse()
	_corpse_fall = 0.0
	create_tween().tween_method(_settle_corpse, 0.0, 1.0, CORPSE_SETTLE_S)
	get_tree().create_timer(CORPSE_SETTLE_S + 0.8).timeout.connect(_ground_corpse)
	if cfg.has("corpse") and get_parent() != null:
		Pickup.spawn_corpse(get_parent(), self, str(cfg["corpse"]))
		GameState.note_corpse_scent(global_position, region_id)
		_corpse_tween = create_tween()
		_corpse_tween.tween_interval(CORPSE_TIME * (6.0 if tribe_watch != null else 1.0))   # heimon ruumis säilyy, kunnes ehditään löytää
		_corpse_tween.tween_callback(queue_free)
	else:
		var tw := create_tween()
		tw.tween_interval(3.0)
		tw.tween_callback(queue_free)


func _flash(color: Color, time: float, energy := 0.28) -> void:
	for m in _em.mats:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = energy   # välähdys sävyttää, muodot jäävät näkyviin
		var tw := create_tween()
		tw.tween_property(m, "emission", Color.BLACK, time)


var _stone_still := false   ## currently drawn as a motionless statue (meta "statue" and still dormant)


## A dormant guardian looks like part of the stonework: dull and motionless. Waking shakes the dust off.
func _set_still(still: bool) -> void:
	if still == _stone_still:   # a second call would remember the grey stone as the waking look
		return
	_stone_still = still
	# plain cold stone while asleep; the colour and the glow in the seams come back on waking
	for m in _em.mats:
		if still:
			m.set_meta("awake_look", [m.albedo_color, m.albedo_texture, m.emission_enabled])
			m.albedo_color = Color(0.27, 0.25, 0.23)
			m.albedo_texture = null
			m.emission_enabled = false
		elif m.has_meta("awake_look"):
			var look: Array = m.get_meta("awake_look")
			m.albedo_color = look[0]
			m.albedo_texture = look[1]
			m.emission_enabled = look[2]
	# a guardian that has a resting pose sleeps in it (kneeling, hunched over its fists), so it reads as switched off, not as a stuck animation
	if still and _em.play("dormant", 1.0, 0.0, true):
		_em.ap.seek(1.2, true)
	elif still and _em.play("idle", 1.0, 0.0, true):
		_em.ap.seek(0.0, true)
	for a in _model.find_children("*", "AnimationPlayer", true, false):
		(a as AnimationPlayer).speed_scale = 0.0 if still else 1.0
	for a in _model.find_children("*", "AnimationTree", true, false):
		(a as AnimationTree).active = not still
	if not still:
		Feel.dust(get_parent(), global_position, 26, 2.6)
		Sfx.play_at("hit_stone", global_position, 4.0, 0.1, 0.55)


func _update_visuals(delta: float) -> void:
	if is_dead:
		return
	# an unawakened golem never moves, however it was laid asleep (nest, sentinel, door guard or statue)
	var still := dormant and (has_meta("statue") or family() == "golem")
	if still != _stone_still:
		_set_still(still)
	if _stone_still:
		return
	_tick_steps()
	_model.rotation.y = lerp_angle(_model.rotation.y, _facing, minf(1.0, _turn * 1.6 * delta))
	if special != null:
		_model.rotation.x = lerp_angle(_model.rotation.x, deg_to_rad(special_pitch), minf(1.0, 10.0 * delta))
		if state == S.SPECIAL:
			return
	if can_climb() and special == null:
		_model.rotation.x = lerp_angle(_model.rotation.x, deg_to_rad(75.0) if _climb_t > 0.0 else 0.0, minf(1.0, 8.0 * delta))   # seinällä keho pystyyn
		if _climb_t > 0.0:
			_em.play("walk", 1.4, 0.15)
			return
	_update_shield()
	if kneel_t > 0.0:
		kneel_t -= delta
		if state == S.IDLE and _em.play("dormant", 1.0, 0.35):
			return
		kneel_t = 0.0
	var hs := Vector2(velocity.x, velocity.z).length()
	var ref := float(_em.def.get("move_ref", 1.0)) * float(cfg["scale"])
	match state:
		S.IDLE:
			_em.play("idle", 1.0, 0.2)
		S.WANDER, S.SEARCH:
			if hs > 0.3:
				_em.play("walk", clampf(hs / (ref * 0.45), 0.5, 2.0), 0.2)
			else:
				_em.play("idle", 1.0, 0.2)
		S.CHASE, S.FLEE, S.HUNT:
			if hs > 3.4:
				_em.play("sprint", clampf(hs / (ref * 1.6), 0.6, 1.8), 0.15)
			elif hs > 0.3:
				_em.play("jog", clampf(hs / ref, 0.6, 1.8), 0.15)
			else:
				_em.play("idle", 1.0, 0.2)


var _step_half := -1


## Askeliskut: kun mallin määrittelyssä on "step" (ääni, taso, korkeus, tärinä, kantama), jokainen askel (kävely-, hölkkä- ja juoksuanimaation puolikas) kuuluu ja tuntuu kameran tärinänä.
func _tick_steps() -> void:
	var st: Dictionary = _em.style.get("step", _em.def.get("step", {}))
	if st.is_empty() or _em.ap == null or not _em.ap.is_playing():
		return
	var cur := _em.ap.current_animation
	if cur == "" or not (cur == _em._resolve("walk") or cur == _em._resolve("jog") or cur == _em._resolve("sprint")):
		_step_half = -1
		return
	var length := _em.ap.current_animation_length
	if length <= 0.0:
		return
	var half := int(fposmod(_em.ap.current_animation_position / length, 1.0) * 2.0)
	if half == _step_half:
		return
	_step_half = half
	var reach := float(st.get("range", 16.0))
	var dist := global_position.distance_to(_player.global_position) if _player_alive() else reach
	Sfx.play_at(str(st.get("sound", "step_dirt")), global_position, float(st.get("db", 0.0)), 0.15, float(st.get("pitch", 0.6)))
	var sh := float(st.get("shake", 0.0))
	if sh > 0.0 and dist < reach:
		Fx.shake.emit(sh * (1.0 - dist / reach), 0.15)


var _jolt_tw: Tween


## Every blow shoves the body for an instant, whether or not it interrupts; the bigger the creature, the less.
func _jolt(away: Vector3, heavy: bool) -> void:
	if _model == null or is_giant:
		return
	if _jolt_tw != null:
		_jolt_tw.kill()
	var d := (0.15 if heavy else 0.07) / maxf(float(cfg.get("scale", 1.0)), 1.0)
	_model.position.x = away.x * d
	_model.position.z = away.z * d
	_jolt_tw = create_tween().set_parallel()
	_jolt_tw.tween_property(_model, "position:x", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_jolt_tw.tween_property(_model, "position:z", 0.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Osuma-animaation puuttuessa: lyhyt horjahdus taaksepäin.
func _flinch(heavy: bool) -> void:
	var lean := -12.0 if heavy else -5.0
	var tw := create_tween()
	tw.tween_property(_model, "rotation_degrees:x", lean, 0.08)
	tw.tween_property(_model, "rotation_degrees:x", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Kuollut vihollinen pudottaa syötävää datan mukaan (siemenluvusta, toistettavasti).
func _drop_items() -> void:
	var parent := get_parent()
	if parent == null:
		return
	for d in cfg.get("drops", []):
		if GameState.rng.randf() <= float(d["chance"]):
			for i in int(d.get("count", 1)):
				var off := Vector3(GameState.rng.randf_range(-0.8, 0.8), 0.0, GameState.rng.randf_range(-0.8, 0.8))
				Pickup.spawn_persistent(parent, region_id, str(d["item"]), global_position + off)


# --- Voimakerroin, harvinaiset ja pomo -------------------------------------------

func damage_value() -> float:
	return CombatMath.enemy_damage(cfg) * (1.15 if rare else 1.0)


func family() -> String:
	return str(cfg.get("family", ""))


## Jatkuva vahinko (myrkytys): dps sekunnissa dur sekunnin ajan; uusi myrkytys korvaa vain jos se on voimakkaampi tai pidempi.
var _poison_dps := 0.0
var _poison_left := 0.0


## Keskeytys sitkeydestä riippumatta (pelaajan taito); jättiläisiin ei tehoa.
func force_stagger() -> void:
	if is_dead or is_giant:
		return
	_clear_zone()
	state = S.STAGGER
	_stagger_t = 0.0


var rooted_t := 0.0   ## held by roots: cannot move, can still strike what is in reach


## Giants tear free, large creatures are held half as long.
func root(seconds: float) -> void:
	if is_dead or is_giant or buried:
		return
	var held := seconds * (0.5 if str(cfg.get("size", "")) == "large" else 1.0)
	rooted_t = maxf(rooted_t, held)
	RootFx.hold(self, body_radius, held)


func apply_poison(dps: float, dur: float) -> void:
	if is_dead:
		return
	if dps >= _poison_dps or dur > _poison_left:
		_poison_dps = maxf(dps, _poison_dps if _poison_left > 0.0 else 0.0)
		_poison_left = maxf(dur, _poison_left)
	_flash(Color(0.4, 1.0, 0.4), 0.3)


## Pelotus: pakenee hetken annetusta lähteestä (ei nurkassa taistelevaa jättiläistä).
func scare_from(src: Node3D, secs: float) -> void:
	if is_dead or is_giant:
		return
	_begin_flee(src, secs, false)


func is_poisoned() -> bool:
	return _poison_left > 0.0


func _tick_poison(delta: float) -> void:
	if _poison_left <= 0.0:
		return
	_poison_left = maxf(0.0, _poison_left - delta)
	hp -= _poison_dps * delta
	if hp <= 0.0 and not is_dead:
		hp = 0.0
		_die()
	if _poison_left <= 0.0:
		_poison_dps = 0.0


## Short straight steps leave the walkable ground (close chasing): never from safe rock into lava.
func _shy_of_lava() -> void:
	if faction == "magma" or velocity.x * velocity.x + velocity.z * velocity.z < 0.01:
		return
	var field := get_tree().get_first_node_in_group("lava_fields") as LavaField
	if field == null or field.covers(global_position):
		return
	if field.covers(global_position + Vector3(velocity.x, 0.0, velocity.z).normalized() * (body_radius + 0.25)):
		velocity.x = 0.0
		velocity.z = 0.0
		_want = Vector3.ZERO


## Lava underfoot (world/lava_field.gd).
func burn(amount: float) -> void:
	hp -= amount
	_flash(Color(1.0, 0.4, 0.1), 0.25)
	if hp <= 0.0 and not is_dead:
		hp = 0.0
		_die()


func xp_value() -> float:
	# Harvinaisen yksilön XP-kerroin: pienillä 5x, isoilla ja jättiläisillä pienempi (rare_xp_mult_big), ettei yksi kaato ylitä kokonaista evoluutiotasoa.
	var w: Dictionary = DataDB.balance["world"]
	var big := str(cfg.get("size", "")) in ["large", "giant"]
	var mult := float(w.get("rare_xp_mult_big", 1.5)) if big else float(w.get("rare_xp_mult", 5.0))
	var rare_mult := mult if rare else 1.0
	return Survival.additive_kill_xp(float(cfg["xp"]), rare_mult, threat_text()) * 1.2


func _chase_speed() -> float:
	var v := float(cfg["chase_speed"]) * _speed_mult * (float(DataDB.survival["hunt"]["hungry_speed_mult"]) if is_hungry() else 1.0)
	if _is_heavy() and _player != null and is_instance_valid(_player) and _player.exposure > float(DataDB.survival["heavy"]["open_exposure"]):
		v *= float(DataDB.survival["heavy"]["open_rush_mult"])   # raskas olento rynnistää avoimella maalla
	return v


# --- Raskaiden olentojen yksilökohtainen oppiminen (data/survival.json `heavy`) ---------------------------------
var learned := {}         # yksilön oppimat vastakeinot: tunnus -> true
var _learn_prog := {}
var _learn_loaded := false
var _scav_t := 0.0


func _is_heavy() -> bool:
	return str(cfg.get("size", "")) in (DataDB.survival["heavy"]["sizes"] as Array)


func _load_learned() -> void:
	_learn_loaded = true
	if wander_id != "" and GameState.world != null and region_id != "":
		var st: Dictionary = GameState.world.region(region_id).get("learned", {})
		learned = (st.get(wander_id, {}) as Dictionary).duplicate()


## Kirjaa laukaisijan (esim. ohi mennyt isku); riittävän monen kerran jälkeen yksilö oppii vastakeinon (vain tämä yksilö, ei koko laji).
func _learn_note(trigger: String) -> void:
	if not _is_heavy():
		return
	if not _learn_loaded:
		_load_learned()
	var hc: Dictionary = DataDB.survival["heavy"]["counters"]
	if not hc.has(trigger):
		return
	var lid := str(hc[trigger]["learn"])
	if learned.has(lid):
		return
	_learn_prog[trigger] = int(_learn_prog.get(trigger, 0)) + 1
	if int(_learn_prog[trigger]) >= int(hc[trigger]["count"]):
		learned[lid] = true
		if wander_id != "" and GameState.world != null and region_id != "":
			var rs: Dictionary = GameState.world.region(region_id)
			if not rs.has("learned"):
				rs["learned"] = {}
			rs["learned"][wander_id] = learned.duplicate()


func _learn_fx(key: String) -> float:
	if not _is_heavy():
		return 1.0
	if not _learn_loaded:
		_load_learned()
	for lid in learned:
		var e: Dictionary = DataDB.survival["heavy"]["effects"].get(lid, {})
		if e.has(key):
			return float(e[key])
	return 1.0


## Raadonsyöjä syö lähellä olevan ruhon (myös pelaajan kaatamat; kannettua ei varasteta).
func _scavenge_tick(delta: float) -> bool:
	var diet: Array = Ecology.species(monster_id).get("diet", [])
	if is_giant or not (diet.has("corpse") or diet.has("raw_meat")):
		return false
	var sc: Dictionary = DataDB.survival["scavenge"]
	for n in get_tree().get_nodes_in_group("pickups"):
		var pk := n as Pickup
		if pk == null or pk.source == null or not is_instance_valid(pk.source) or pk.source == self:
			continue
		if _player != null and _player.is_carrying() and _player._carry == pk:
			continue
		if global_position.distance_to(pk.global_position) < float(sc["radius"]):
			_stop(delta)
			_scav_t += delta
			if _scav_t >= float(sc["eat_s"]):
				_scav_t = 0.0
				satiety = minf(1.0, satiety + float(sc["satiety_gain"]))
				pk.consume()
			return true
	_scav_t = 0.0
	return false


## Nälkäinen ottaa riskejä: ei väistä vahvempaa pelaajaa, liikkuu nopeammin.
func is_hungry() -> bool:
	return satiety < float(DataDB.survival["hunt"]["hungry_below"]) and not is_giant


func _tele() -> float:
	return float(cfg["telegraph_time"]) * _tele_mult


func wake() -> void:
	dormant = false
	sleeping = false
	if _stone_still:
		_set_still(false)


## Jättiläisen karjaisu (herääminen tai pelaajan huomaaminen): kuuluu koko heimopesään, ja sen kansalaiset hälytetään jahtaamaan. Kerran per herätys.
var _roared := false

func roar() -> void:
	var is_head := (is_giant and has_meta("giant_id")) or has_meta("tribe_leader")
	if _roared or not is_head:
		return
	_roared = true
	_voice()
	var gid := str(get_meta("tribe_leader")) if has_meta("tribe_leader") else str(get_meta("giant_id"))
	var rad := float(DataDB.tribes.get("alarm_radius", 70.0))
	for o in get_tree().get_nodes_in_group("enemies"):
		var kin := o as Enemy
		if kin != null and not kin.is_dead and kin.region_id == region_id and str(kin.get_meta("tribe_of", "")) == gid and kin.global_position.distance_to(global_position) < rad:
			kin.alarmed()


## Food taken from under a feeding giant angers it.
func _on_player_ate() -> void:
	if giant == null or provoked or is_dead or giant.phase != "feed" or not _player_alive():
		return
	if global_position.distance_to(_player.global_position) < float(cfg["attention"]["food_guard_m"]):
		giant.anger()


## Väijyjä piiloon (kutsutaan pesän määrityksessä).
func hide_for_ambush() -> void:
	ambusher = true
	dormant = true
	visible = false
	collision_layer = 0


## Väijytys laukeaa: väijyjä ilmestyy ja hyökkää.
func spring() -> void:
	if not ambusher:
		return
	ambusher = false
	dormant = false
	visible = true
	collision_layer = 4
	_flash(Color(1, 0.4, 0.2), 0.3)
	if _player_alive():
		state = S.CHASE
		_lost_t = 0.0
		_chase_t = 0.0


## An alarm would give away a player this creature has no way to find (a giant or a large one is not fooled by a feigned death).
func _no_hearsay() -> bool:
	return _player_alive() and _player.hidden_from_alarms() and (_player.arrival_safe_t > 0.0 or _player.slipped_t > 0.0 or can_be_fooled())


## Pesän hälytys: kaikki saman pesän asukkaat heräävät ja lähtevät jahtaamaan.
func alarmed() -> void:
	if is_dead or ambusher or dormant or (giant != null and not provoked):
		return
	_find_player()
	if _awaiting_territory_reentry() or _no_hearsay():
		return
	sleeping = false
	if state == S.HUNT and not provoked and _prey != null and is_instance_valid(_prey) and not _prey.is_dead and not _investigating_scent:
		return   # busy fighting another creature: a nest alarm about the player does not pull it away
	if _player_alive():
		_search_pos = _player.global_position   # hälytys kertoo, missä tunkeutuja on: ilman tätä herätetyt jahtasivat vanhaa etsintäpistettä ja kävelivät muualle
		_aggro_t = maxf(_aggro_t, float(DataDB.ecology["nest"].get("aggro_memory", 6.0)))
	if state not in [S.CHASE, S.FLEE, S.STRIKE, S.TELEGRAPH, S.ADV, S.SPECIAL]:
		state = S.CHASE
		_lost_t = 0.0
		_chase_t = 0.0


var _rush_t := 0.0   ## struck or roused by a blast: comes for the player, no territory or defence line holds it meanwhile


func rush(secs: float) -> void:
	alarmed()
	if state == S.CHASE or state == S.STAGGER:
		_rush_t = maxf(_rush_t, secs)
		_aggro_t = maxf(_aggro_t, secs)


## Pesän partio (DenBarrow): käy tutkimassa paikan, josta toveri huomasi jotain. Ei vielä jahtaa: huomaa pelaajan matkalla tavalliseen tapaan.
func investigate(pos: Vector3) -> void:
	if is_dead or dormant:
		return
	sleeping = false
	if state in [S.CHASE, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER, S.SPECIAL]:
		return
	_search_trip = false
	_search_pos = pos
	state = S.SEARCH
	_t = 0.0


## Puolustaja palaa paikalleen (vartiopaikka tai pesä), kun pelaaja poistuu puolustettavalta alueelta.
func _return_to_post() -> void:
	_disengage_t = 3.0
	_end_reason = "defend limit"
	_wander_target = _spawn_pos if is_guard else nest_pos
	state = S.WANDER
	_t = 15.0


## Toinen jättiläinen kaatui (alueen `giants` `avenges`): herää, raivostuu ja lähtee pelaajan perään; karjaisu hälyttää heimon.
func avenge() -> void:
	if is_dead:
		return
	provoked = true
	dormant = false
	sleeping = false
	if not enraged:
		_enrage()
	roar()
	hunt_player()


## Rajavartio (data/tribes.json `watch_against`): vartioitavan ryhmän olento jahtaa pelaajaa vartion säteellä. Ei sotaa ryhmien välillä, vain jännite.
func _border_breach(intruder: Enemy) -> bool:
	var watched := str(get_meta("watch_against", ""))
	if watched == "" or intruder.faction_id() != watched:
		return false
	var centre: Vector3 = get_meta("watch_center", global_position)
	return intruder.global_position.distance_to(centre) < float(get_meta("watch_radius", 16.0))


## Pelaaja toi vartioitavia vartion luo: koko vartio suuttuu. Ensin hämähäkit (kohteena tunkeutuja), sitten pelaaja (provoked).
func _border_anger(intruder: Enemy) -> void:
	var gid := str(get_meta("tribe_of", ""))
	for o in get_tree().get_nodes_in_group("enemies"):
		var kin := o as Enemy
		if kin == null or kin.is_dead or kin.region_id != region_id or (kin != self and (gid == "" or str(kin.get_meta("tribe_of", "")) != gid)):
			continue
		kin.provoked = true
		if kin != self and kin.state in [S.IDLE, S.WANDER]:
			kin._prey = intruder
			kin._war = false
			kin.state = S.HUNT
			kin._t = 0.0
			kin._bite_t = 0.0


func _enrage() -> void:
	enraged = true
	var b: Dictionary = cfg["enrage"]
	_speed_mult = float(b["enrage_speed"])
	_tele_mult = float(b["enrage_telegraph"])
	Events.message.emit("[%s flies into a rage!]" % str(cfg["name"]), "warn")
	Fx.shake.emit(0.35, 0.5)
	_flash(Color(1.0, 0.2, 0.1), 0.8)


# --- Iskun vaara-alue ---------------------------------------------------------

var _zone: AttackZone


func _show_zone() -> void:
	_clear_zone()
	_find_player()
	var sense: float = _player.mod("danger_sense") if _player != null and _player.has_method("mod") else 0.0
	if sense <= 0.0:
		return  # Iskun alueen näkeminen on opittava taito (Iskunlukija)
	if _player != null and _player.has_method("expected_damage") and _player.expected_damage(damage_value()) < float(DataDB.survival["appraise"].get("zone_min_hp_frac", 0.05)) * _player.vitals.max_hp:
		return  # pieni isku (alle 5 % enimmäis-HP:stä): ei vaara-aluetta
	var reach := float(cfg["attack_range"]) + 0.5
	_zone = AttackZone.create(reach, acos(float(_lunge_cfg()["hit_arc_dot"])))
	get_parent().add_child(_zone)
	_zone.top_level = true
	_zone.global_position = global_position + Vector3(0, 0.06, 0)
	_zone.rotation.y = _facing
	_zone.set_strength(clampf(0.35 + 0.13 * sense, 0.0, 1.0))


func _clear_zone() -> void:
	if _zone != null and is_instance_valid(_zone):
		_zone.queue_free()
	_zone = null


# --- Ruumis ----------------------------------------------------------------------

const CORPSE_TIME := 150.0
var _corpse_tween: Tween


## Ruumis syötiin: se hupenee pois.
func eaten() -> void:
	if _corpse_tween != null:
		_corpse_tween.kill()
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.6)
	tw.tween_callback(queue_free)


# --- Ekologia: pesä, reviiri, rutiinit, ravintoketju ----------------------------------------

## Käytössä oleva reitti: yöreitti yöllä (jos pesällä on), muuten päivän reitti.
func active_route() -> Array:
	if not night_route.is_empty() and Ecology.is_night(_hour()):
		return night_route
	return route


func _hour() -> float:
	return Ecology.hour_of(GameState.world.play_seconds) if GameState.world != null else 12.0


## Lepoaika: laji nukkuu pesällään aktiivisuusikkunansa ulkopuolella.
func _is_resting() -> bool:
	if sleeping:
		return true
	if satiety > float(DataDB.survival["hunt"]["sated_above"]) and nest_id != "" and not provoked and not is_giant and not (Ecology.species(monster_id).get("prey", []) as Array).is_empty():
		return true   # kylläinen saalistaja makaa pesällään
	return nest_id != "" and not is_giant and not Ecology.is_active(monster_id, _hour())


func _react() -> String:
	if is_giant or GameState.run == null or bool(Ecology.species(monster_id).get("fearless", false)):
		_caution = 0.0
		return "normal"   # mielettömät (epäkuolleet) eivät pelkää eivätkä väistä vahvempaa
	_react_t -= get_physics_process_delta_time()
	if _react_t <= 0.0:
		_react_t = 1.0
		_caution = Ecology.caution(Ecology.strength_ratio(GameState.run, monster_id))   # jatkuva: pelaajan tilastojen ja lajin kiinteän vahvuuden suhde
		_react_cache = Ecology.reaction_of(_caution)
		if _react_cache == "flee" and _leader_near() != null:
			_react_cache = "normal"   # johtajan lähellä seuraaja pitää pintansa (hierarkia: vahvempi antaa heikommalle rohkeutta)
	return _react_cache


# --- Kohtaamisryhmät (docs/plans/ecology/suunnitelma_ekosysteemi.md V3) ------------------------------------------
# Ryhmä liikkuu yhdessä (seuraajat johtajan vierellä, kun kaikki on rauhallista) ja hälyttää yhdessä: kun yksi huomaa tai joutuu
# taisteluun, muut tulevat lajin tavalla (partio heti, metsästyspari hetken päästä). Johtajan kaatuminen hajottaa seuraajat (alla).

func _follows_group() -> bool:
	return group_leader != null and is_instance_valid(group_leader) and not group_leader.is_dead 		and group_leader.state in [S.IDLE, S.WANDER] and group_leader.global_position.distance_to(global_position) < 30.0


## Seuraajan paikka maailmassa: johtajan suunnan mukaan käännetty `group_slot`, navigointiverkolla.
func _group_slot_pos() -> Vector3:
	var f := group_leader._facing
	var fwd := Vector3(-sin(f), 0.0, -cos(f))
	var right := fwd.cross(Vector3.UP)
	var p := group_leader.global_position + right * group_slot.x - fwd * group_slot.z
	var nav := get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav) == 0:
		return p   # verkko ei vielä valmis (alueen latauksen alku): paikka sellaisenaan
	return NavigationServer3D.map_get_closest_point(nav, p)


var _group_alarmed := false


## Ryhmän muut jäsenet mukaan (kerran rauhoittumiseen asti): viive lajin käytöksen mukaan, jotta kaikki eivät saavu samalla hetkellä.
func _alarm_group() -> void:
	if group_id == "" or _group_alarmed:
		return
	var delay: Array = Organization.behavior(group_kind).get("alarm_delay", [0.0, 0.3])
	for o in get_tree().get_nodes_in_group("enemies"):
		var m := o as Enemy
		if m == null or m == self or m.is_dead or m.group_id != group_id or m.region_id != region_id:
			continue
		m._group_alarmed = true
		var d := GameState.rng.randf_range(float(delay[0]), float(delay[1]))
		get_tree().create_timer(d).timeout.connect(func() -> void:
			if is_instance_valid(m) and not m.is_dead:
				m.alarmed())
	_group_alarmed = true
	get_tree().create_timer(Organization.calm_s()).timeout.connect(func() -> void:
		if is_instance_valid(self):
			_reset_group_alarm())


func _reset_group_alarm() -> void:
	for o in get_tree().get_nodes_in_group("enemies"):
		var m := o as Enemy
		if m != null and m.group_id == group_id and m.region_id == region_id:
			m._group_alarmed = false


# --- Johtaja ja seuraajat (6.12.2026, decisions.md) -------------------------------------------------
# Pesän johtaja (is_leader) tai heimon johtaja (tribe_leader) ja saman pesän/heimon heikommat jäsenet: johtajan lähellä seuraajat eivät pakene,
# ja johtajan kaatuessa lähellä olevat seuraajat hajoavat hetkeksi pakoon. Mielettömät (fearless) eivät pelkää kumpaakaan.

func _same_band(o: Enemy) -> bool:
	if o == null or o == self:
		return false
	if group_id != "" and o.group_id == group_id:
		return true
	if nest_id != "" and o.nest_id == nest_id and o.region_id == region_id:
		return true
	return has_meta("tribe_of") and o.has_meta("tribe_of") and str(get_meta("tribe_of")) == str(o.get_meta("tribe_of"))


func _is_band_leader(o: Enemy) -> bool:
	return o != null and (o.is_leader or o.has_meta("tribe_leader") or o.group_head)


## Elävä oman joukon johtaja lähellä (data/ecology.json awareness.leader_radius), tai null.
func _leader_near() -> Enemy:
	if is_leader or has_meta("tribe_leader") or group_head or (nest_id == "" and not has_meta("tribe_of") and group_id == ""):
		return null
	var r := float(Awareness.cfg().get("leader_radius", 14.0))
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e != null and not e.is_dead and _is_band_leader(e) and _same_band(e) and e.global_position.distance_to(global_position) < r:
			return e
	return null


## Kuoliko oman joukon johtaja: seuraaja pakenee hetken (ei johtaja itse, ei mieletön). Palauttaa true, jos reagoi.
func _leader_fell(dead: Enemy) -> bool:
	if dead == null or not _is_band_leader(dead) or not _same_band(dead) or is_leader or has_meta("tribe_leader") or group_head:
		return false
	if bool(Ecology.species(monster_id).get("fearless", false)):
		return false
	if dead.global_position.distance_to(global_position) > float(Awareness.cfg().get("leader_radius", 14.0)) * 1.5:
		return false
	sleeping = false
	_find_player()
	_begin_flee(_player if _player_alive() else dead, float(Awareness.cfg().get("leader_rout_s", 5.0)), false)
	return true


## Varovainen laji ei aloita hyökkäystä: mitä enemmän pelaaja ylittää lajin, sitä useampi yksilö (yksilön oma rohkeus `_nerve`) jättää hyökkäämättä.
func _holds_back() -> bool:
	_react()
	return _caution > 0.0 and _caution < float(DataDB.ecology["reaction"]["flee_at"]) and _caution > _nerve


func _territory_radius() -> float:
	var n: Dictionary = DataDB.ecology["nest"]
	if is_guard or is_leader:
		return float(n["guard_radius"]) * (1.4 if is_leader else 1.0)
	return float(n["territory"])


## Vieras (esim. lepääjän luo): suuntaa suoraan pelaajaa kohti.
func hunt_player() -> void:
	_find_player()
	if _player_alive():
		_aggro_t = float(DataDB.ecology["nest"].get("aggro_memory", 6.0))
		state = S.CHASE
		_lost_t = 0.0
		_chase_t = 0.0


func set_presence(reason: String, anchor: Vector3) -> void:
	presence_reason = reason
	presence_anchor = anchor
	has_anchor = true
	_arrived = false


## Kulkijan tehtävä: matka ankkurille, oleilu siellä; poistuja katoaa perille päästyään.
func _mission_target() -> bool:
	if roamer_id == "" or not has_anchor or not patrol.is_empty() or post != Vector3.INF:
		return false   # an errand (a den round, a gathering, a moult) comes before the roamer's own goal
	var arrive := float(DataDB.presence["arrive_radius"])
	if not _arrived and global_position.distance_to(presence_anchor) <= arrive + 1.0:
		_arrived = true
		if Presence.behavior(presence_reason) == "leave":
			presence_done.emit(self)
			return true
	if not _arrived:
		_wander_target = presence_anchor
		state = S.WANDER
		_t = 60.0
		return true
	var ang := GameState.rng.randf() * TAU
	var r := GameState.rng.randf_range(1.5, float(DataDB.presence["loiter_radius"]))
	_wander_target = presence_anchor + Vector3(cos(ang), 0, sin(ang)) * r
	state = S.WANDER
	_t = 6.0
	return true


## Onko valveilla oleva saalistaja (laji, jonka saalis olen) lähellä pistettä tai reittiä pesältä pisteelle?
func _predator_near(goal: Vector3) -> bool:
	var r := float(DataDB.survival["fear"]["radius"])
	for o in get_tree().get_nodes_in_group("enemies"):
		var other := o as Enemy
		if other == null or other == self or other.is_dead or other._is_resting():
			continue
		if not Ecology.is_prey_of(monster_id, other.monster_id):
			continue
		var p := other.global_position
		if p.distance_to(goal) < r or p.distance_to(nest_pos) < r * 0.6 or p.distance_to((goal + nest_pos) * 0.5) < r:
			return true
	return false


func _pick_wander_target() -> void:
	_leg_route = false
	if _mission_target():
		return
	if _follows_group():
		if global_position.distance_to(_group_slot_pos()) > 0.8:
			_wander_target = _group_slot_pos()
			state = S.WANDER
			_t = 3.0
		else:
			_facing = group_leader._facing   # seisoo johtajansa suuntaan
			state = S.IDLE
			_t = 0.4
		return
	if patrol.is_empty() and not patrol_loop.is_empty():
		patrol = patrol_loop.duplicate()
	if not patrol.is_empty():
		_errand = _errand or tribe_watch != null
		_wander_target = patrol.pop_front()
		state = S.WANDER
		_t = 30.0
		return
	if post != Vector3.INF:
		_errand = _errand or tribe_watch != null
		if Vector2(global_position.x - post.x, global_position.z - post.z).length() > 1.2:
			_wander_target = post
			state = S.WANDER
			_t = 20.0
		else:
			var look := post_look - global_position
			_facing = atan2(-look.x, -look.z)
			state = S.IDLE
			_t = 2.0
		return
	var center := _home
	var rad := 5.0
	if nest_id != "":
		center = nest_pos
		rad = _territory_radius()
	# Lepo: palataan pesälle ja pysytään siellä
	if _is_resting():
		if global_position.distance_to(nest_pos) > 3.0:
			_wander_target = nest_pos + Vector3(GameState.rng.randf_range(-1.5, 1.5), 0, GameState.rng.randf_range(-1.5, 1.5))
			state = S.WANDER
			_t = 12.0
		else:
			_t = 3.0
		return
	# Vahvempi pelaaja lähellä: väistetään
	if _react() == "wary" and _holds_back() and not provoked and _player_alive():
		var away := global_position - _player.global_position
		away.y = 0.0
		if away.length() < Ecology.wary_distance(_caution):
			_wander_target = global_position + away.normalized() * 4.0
			state = S.WANDER
			_t = 3.0
			return
	if not route.is_empty() and not is_guard and not is_leader and (nest_id != "" or is_wanderer):
		# partio/ruokailureitti: pesältä reitin päähän ja takaisin (ei satunnaista vaeltelua käytävillä)
		var seq: Array = [nest_pos] + active_route()   # koti ja reittipisteet; monipisteinen reitti kulkee pisteet järjestyksessä ja takaisin
		var goal := _route_goal(seq)
		if _route_idx > 0 and _predator_near(seq[_route_idx]):
			_via_to = Vector3.INF
			_loiter_left = 0
			_route_idx = 0   # pelon maisema: saalislaji vaihtaa reittiä (pysyy kotona), kun saalistaja on lähellä päämäärää tai reittiä
			_route_dir = 1
			_wander_target = nest_pos + Vector3(GameState.rng.randf_range(-1.5, 1.5), 0, GameState.rng.randf_range(-1.5, 1.5))
			state = S.WANDER
			_t = float(DataDB.survival["fear"]["stay_s"])
			return
		_wander_target = goal
		_leg_route = true
		_leg_speed = _rand_in(DataDB.survival["wander"]["speed_mult"])
		state = S.WANDER
		_t = 40.0
		return
	var ang := GameState.rng.randf() * TAU
	var r := GameState.rng.randf_range(2.0, rad)
	_wander_target = center + Vector3(cos(ang), 0, sin(ang)) * r
	state = S.WANDER
	_t = 6.0


func _begin_flee(threat: Node3D, secs: float, to_chase: bool) -> void:
	_threat = threat
	_flee_goal = Vector3.INF
	_flee_cornered_t = 0.0
	_flee_len = secs
	_flee_to_chase = to_chase
	_hurt_hidden = false
	_flee_clear_t = 0.0
	state = S.FLEE
	_t = 0.0


## Ärsyke (Awareness): toverin kuolema tai pesän tuho. Reaktio riippuu sukulaisuudesta, havaitusta tekijästä ja voimasuhteesta. Palauttaa true, jos yksilö reagoi.
var _aware_cd_until := 0.0

func on_event(kind: String, pos: Vector3, source: Node, ev_nest: String) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if kind == "death" and not is_dead and not is_giant and not dormant and _leader_fell(source as Enemy):
		return true   # johtajan kaatuminen hajottaa joukon (myös kesken taistelun)
	if kind == "death" and not is_dead and pursuit != null and source is Enemy and (source as Enemy).family() == family() \
			and state in [S.CHASE, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER]:
		pursuit.ally_fell()   # seen in the middle of a fight too
	if is_giant or dormant or now < _aware_cd_until or state in [S.TELEGRAPH, S.STRIKE, S.SPECIAL, S.RECOVER, S.STAGGER, S.FLEE, S.CHASE, S.DEAD]:
		return false
	var info := Ecology.species(monster_id)
	var dead_enemy := source as Enemy
	var same_tribe := dead_enemy != null and has_meta("tribe_of") and dead_enemy.has_meta("tribe_of") and str(get_meta("tribe_of")) == str(dead_enemy.get_meta("tribe_of"))
	var kin := (ev_nest != "" and nest_id == ev_nest) or (dead_enemy != null and (dead_enemy.monster_id == monster_id or same_tribe))
	var timid := bool(info.get("flee_home", false))
	var scavenger := (info.get("diet", []) as Array).has("corpse") or (info.get("diet", []) as Array).has("raw_meat")
	_find_player()
	var pl_near := _player != null and _player_alive() and global_position.distance_to(_player.global_position) < float(Awareness.cfg()["enrage_player_radius"])
	var attacker_known := dead_enemy != null and dead_enemy.killed_by_player and pl_near and (saw_player_recently() or _can_notice_player())
	var reacted := true
	if kind == "nest_destroyed":
		if not kin:
			return false
		sleeping = false
		if pl_near and timid:
			_begin_flee(_player, 5.0, false)   # pelokas hylkää pesän
		elif pl_near:
			_notice()                          # asukkaat raivoihinsa: hyökkäävät pelaajaa kohti
		else:
			_search_pos = pos
			state = S.SEARCH
			_t = 0.0
	elif kind == "death":
		if kin:
			sleeping = false
			var reaction := _react()
			if attacker_known and reaction == "flee" and not is_hungry():
				_begin_flee(_player, 3.5, false)   # pelokas pakenee toverin kuoltua
			elif attacker_known and reaction == "normal" and (_fights_when_hurt() or is_leader or has_meta("tribe_leader")):
				_notice()                          # itsevarma tai johtaja lähtee syyllisen perään
			else:
				_search_pos = pos                  # muut tutkivat paikan varoen
				state = S.SEARCH
				_t = 0.0
		elif scavenger and (state == S.IDLE or state == S.WANDER):
			_search_pos = pos                      # raadonsyöjä hakeutuu raadolle
			state = S.SEARCH
			_t = 0.0
		else:
			reacted = false
	elif kind == "noise" and tribe_watch != null and is_instance_valid(tribe_watch) and tribe_watch.heard(pos, self):
		return true
	elif kind == "noise":
		# heitetyn kiven ääni: valpas tai etsivä menee tutkimaan paikan (ei jahdissa olevia)
		if state in [S.IDLE, S.WANDER, S.SEARCH, S.HUNT] and not _is_resting():
			_search_pos = pos if _mind() == null else pursuit.noise_target(pos)
			state = S.SEARCH
			_t = 0.0
		else:
			reacted = false
	else:
		reacted = false
	if reacted:
		_aware_cd_until = now + float(Awareness.cfg()["cooldown_s"])
		_voice()
	return reacted


## Ekologinen tarkkailu 2 kertaa sekunnissa: väistä saalistajia, metsästä saalista.
## Huomaako olento muita lajeja: pesän asukkaat, simulaation kulkijat, yksin kulkevat ja paikallaan vartioivat (ei jättiläiset).
func _senses_others() -> bool:
	return (nest_id != "" or roamer_id != "" or is_wanderer or has_meta("sentinel_id")) and not is_giant and not dormant and calm_t <= 0.0


func _now_s() -> float:
	return Time.get_ticks_msec() / 1000.0


## Lähin sodassa olevan ryhmän olento samalta tasolta näköyhteyden päästä tai null.
func _war_neighbour(enemies: Array, reach := -1.0) -> Enemy:
	var w: Dictionary = DataDB.survival["war"]
	var best: Enemy = null
	var best_d := reach if reach > 0.0 else float(w["range"])
	for o in enemies:
		var other := o as Enemy
		if other == null or other == self or other.is_dead or other.is_giant or other.dormant or other.calm_t > 0.0 or not _is_foe(other):
			continue
		var d := global_position.distance_to(other.global_position)
		if d >= best_d or absf(other.global_position.y - global_position.y) > float(w["max_dy"]):
			continue
		var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, body_height * 0.7, 0), other.global_position + Vector3(0, other.body_height * 0.7, 0), 1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		best = other
		best_d = d
	return best


## Running after a player who has not hurt it, a creature that runs into an enemy of its kind fights that one instead (F8 13.12.).
func _clash_on_the_way() -> bool:
	if not (state in [S.CHASE, S.SEARCH, S.RECOVER]) or guard_mode or faction_id() == "" or _now_s() < _war_ready_t:
		return false
	var w: Dictionary = DataDB.survival["war"]
	_fade_grudges()
	if _grudge_player >= float(w["clash_grudge_max"]):
		return false
	var foe := _war_neighbour(get_tree().get_nodes_in_group("enemies"), float(w["clash_m"]))
	if foe == null or _outmatched_by(foe) or temper_of() in ["passive", "skittish"]:
		return false
	provoked = false
	_aggro_t = 0.0
	_start_war(foe, true)
	return true


## Fights on sight: factions at war, or one of the two is a guard left on watch and the other is not.
func _is_foe(other: Enemy) -> bool:
	if guard_mode or other.guard_mode:
		return guard_mode != other.guard_mode
	return other.faction_id() != "" and Factions.at_war(faction_id(), other.faction_id())


## Karkea voima: kestävyys x isku. Selvästi heikompi ei jää tappelemaan.
func _outmatched_by(other: Enemy) -> bool:
	var mine := max_hp * float(cfg["damage"])
	var theirs := other.max_hp * float(other.cfg["damage"])
	return mine < theirs * float(DataDB.survival["war"]["flee_ratio"])


## `cornered`: it is already in a fight, so a stronger attacker does not send it running.
func _start_war(other: Enemy, cornered := false) -> void:
	if not guard_mode and ((_outmatched_by(other) and not cornered) or temper_of() in ["passive", "skittish"]):
		_war_ready_t = _now_s() + 4.0
		_begin_flee(other, 3.0, false)
		return
	_prey = other
	_war = true
	_war_from = global_position
	state = S.HUNT
	_t = 0.0
	_bite_t = 0.0


func _end_war() -> void:
	_war = false
	_prey = null
	_war_ready_t = _now_s() + float(DataDB.survival["war"]["cooldown_s"])


func _eco_scan() -> void:
	if not _senses_others():
		return
	if _clash_on_the_way():
		return
	if state in [S.TELEGRAPH, S.STRIKE, S.SPECIAL, S.RECOVER, S.STAGGER, S.FLEE, S.CHASE]:
		return
	var enemies := get_tree().get_nodes_in_group("enemies")
	var my_info := Ecology.species(monster_id)
	# 1) saalistaja lähellä: pakene
	for o in enemies:
		var other := o as Enemy
		if other == null or other == self or other.is_dead or other.ambusher:
			continue
		if Ecology.is_prey_of(monster_id, other.monster_id) and global_position.distance_to(other.global_position) < 8.0 and not other._is_resting():
			_begin_flee(other, 3.0, false)
			return
	# 1a) sotivan ryhmittymän jahtaaja omalla reviirillä: paikallinen puolustaa (lajien yllyttäminen toisiaan vastaan)
	if state in [S.IDLE, S.WANDER] and not _is_resting() and faction_id() != "":
		for o in enemies:
			var intruder := o as Enemy
			if intruder == null or intruder == self or intruder.is_dead or intruder.state != S.CHASE or intruder.faction_id() == faction_id():
				continue
			var border := _border_breach(intruder)
			if border or (_is_foe(intruder) and global_position.distance_to(intruder.global_position) < 9.0):
				if border:
					_border_anger(intruder)
				_prey = intruder
				_war = false
				state = S.HUNT
				_t = 0.0
				_bite_t = 0.0
				return
	# 1c) sodassa oleva naapuri näkyvissä: taistellaan tai väistetään
	if state in [S.IDLE, S.WANDER] and not _is_resting() and faction_id() != "" and _now_s() >= _war_ready_t:
		var foe := _war_neighbour(enemies)
		if foe != null:
			_start_war(foe)
			return
	# 1b) nälkäinen laji tutkii lähellä olevan ruhon tai raahausjäljen
	_hunt_scan_t -= 0.5
	if _try_investigate_scent():
		return
	# 2) saalistaja etsii saalista
	if (my_info.get("prey", []) as Array).is_empty() or _is_resting() or not (state == S.IDLE or state == S.WANDER):
		return
	var best: Enemy = null
	var best_d: float = float(cfg["sight_range"]) * 0.9
	for o in enemies:
		var other := o as Enemy
		if other == null or other == self or other.is_dead or other.ambusher:
			continue
		if not Ecology.is_prey_of(other.monster_id, monster_id):
			continue
		var d := global_position.distance_to(other.global_position)
		if d < best_d:
			best_d = d
			best = other
	if best != null:
		_prey = best
		_war = false
		state = S.HUNT
		_t = 0.0
		_bite_t = 0.0


func _scent_target() -> Variant:
	var corpse: Variant = GameState.nearest_corpse_scent(global_position, region_id, _investigated_scent_positions)
	if corpse != null:
		return corpse
	return GameState.freshest_drag_scent(global_position, region_id, _investigated_scent_positions)


func _try_investigate_scent() -> bool:
	if _investigating_scent or _is_resting() or not (state == S.IDLE or state == S.WANDER) or not _player_alive() or (_react() != "normal" and not is_hungry()) or is_friendly_to_player():
		return false
	var h: Dictionary = DataDB.survival["hunt"]
	var predator := not (Ecology.species(monster_id).get("prey", []) as Array).is_empty()
	if satiety >= float(h["hunt_below"] if predator else h["starving_below"]):
		return false
	var goal: Variant = _scent_target()
	if goal == null:
		return false
	_investigating_scent = true
	_hunt_goal = goal
	_prey = null
	state = S.HUNT
	_t = 0.0
	return true


func _remember_scent_goal() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_investigated_scent_positions = _investigated_scent_positions.filter(func(mark: Dictionary) -> bool: return float(mark["until"]) > now)
	for mark in _investigated_scent_positions:
		if (mark["pos"] as Vector3).distance_to(_hunt_goal) < 1.0:
			return
	var ignore_s := float(DataDB.survival["hunt"]["scent_ignore_s"])
	_investigated_scent_positions.append({"pos": _hunt_goal, "until": now + ignore_s})
	while _investigated_scent_positions.size() > int(DataDB.survival["hunt"]["drag_scent_max"]):
		_investigated_scent_positions.pop_front()


func _end_scent_investigation(search_last_signal := false) -> void:
	if not _investigating_scent:
		return
	_investigating_scent = false
	if search_last_signal:
		_search_pos = _hunt_goal
		state = S.SEARCH
	else:
		state = S.IDLE
	_t = 0.0 if search_last_signal else 2.0


func _tick_scent_investigation(delta: float) -> void:
	var h: Dictionary = DataDB.survival["hunt"]
	_hunt_scan_t -= delta
	if _hunt_scan_t <= 0.0:
		_hunt_scan_t = float(h["scent_scan_s"])
		var g: Variant = _scent_target()
		if g == null:
			_end_scent_investigation(true)
			return
		_hunt_goal = g
	if _t > float(h["scent_investigate_s"]) or _is_resting():
		_remember_scent_goal()
		_end_scent_investigation(true)
		return
	if global_position.distance_to(_hunt_goal) < 1.5:
		_remember_scent_goal()
		_end_scent_investigation(true)
		return
	_move_to(_hunt_goal, _chase_speed() * float(h["scent_move_mult"]), delta)


func _tick_hunt(delta: float) -> void:
	_t += delta
	var on_summon := _prey != null and is_instance_valid(_prey) and _prey.is_in_group("summons")   # drawn off by the player's summon
	if provoked and not on_summon and _grudge_player >= _grudge_foe and _can_notice_player():   # only being struck by the player breaks off a fight: alarms and aggro memory do not (7.12.2026)
		_notice()
		return
	if _investigating_scent:
		_tick_scent_investigation(delta)
		return
	var w: Dictionary = DataDB.survival["war"]
	var tired := _war and not on_summon and (_t > float(w["giveup_s"]) or global_position.distance_to(_war_from) > float(w["leash"]))
	if _prey == null or not is_instance_valid(_prey) or _prey.is_dead or (_t > 14.0 and not on_summon) or _is_resting() or tired:
		if _war:
			_end_war()
		state = S.IDLE
		_t = 2.0
		return
	var dist := global_position.distance_to(_prey.global_position)
	if dist > float(cfg["sight_range"]) * 1.6:
		state = S.IDLE
		_t = 2.0
		return
	# a bite already winding up survives a shove: the other side's knockback would otherwise reset the shorter-armed one every
	# time, and it would never land a bite (reported 10.12.2026). It keeps closing in while it winds up.
	var reach := float(cfg["attack_range"])
	var close := dist <= reach * 0.9
	if close or (_bite_t > 0.0 and dist <= reach + 0.5):
		if close:
			_stop(delta)
		else:
			_move_to(_prey.global_position, _chase_speed() * 0.85, delta)
		_facing = lerp_angle(_facing, atan2(-(_prey.global_position.x - global_position.x), -(_prey.global_position.z - global_position.z)), minf(1.0, 10.0 * delta))
		if _bite_t == 0.0:
			_em.play("telegraph", _em.strike_at() / 0.6, 0.1, true)
		_bite_t += delta
		if _bite_t >= (float(w["bite_s"]) if _war else 0.6):
			_bite_t = 0.0
			_prey.take_hit_by_enemy(damage_value() * (float(w["damage_frac"]) if _war else 0.7), global_position, 3.0, self)
			if _prey.is_dead:
				satiety = 1.0   # saalis syöty: kylläinen
	else:
		_bite_t = 0.0
		_move_to(_prey.global_position, _chase_speed() * 0.85, delta)


## Toinen vihollinen iski: ei kokemusta pelaajalle, kuolema kirjataan silti pesälle. Ei herätä olentoa pelaajaa vastaan (ei `provoked`,
## ei melua eikä lajitovereiden hälytystä pelaajasta): kohde puolustautuu hyökkääjää vastaan tai pakenee siltä.
func take_hit_by_enemy(amount: float, from_pos: Vector3, knockback: float, attacker: Enemy = null) -> void:
	if is_dead or ambusher:   # a hidden ambusher cannot be bitten
		return
	calm_t = 0.0
	killed_by_player = false
	dormant = false
	sleeping = false
	hp -= amount
	_fade_grudges()
	_grudge_foe += amount
	_flash(Color(1, 1, 1), 0.15)
	var away := global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	var kb := knockback * float(cfg.get("knockback_mult", 1.0))
	velocity.x = away.x * kb
	velocity.z = away.z * kb
	if hp <= 0.0:
		killed_by_enemy = true
		_die()
		return
	# the one who has hurt it more gets its attention: a chaser the player has barely touched turns on whatever is biting it (luring works)
	if attacker == null or not is_instance_valid(attacker) or is_giant or _investigating_scent:
		return
	var lured := state in [S.CHASE, S.SEARCH, S.TELEGRAPH, S.STRIKE, S.RECOVER, S.STAGGER] and not guard_mode and _grudge_foe > _grudge_player
	if not (state in [S.IDLE, S.WANDER, S.HUNT]) and not lured:
		return
	if lured or (state == S.HUNT and _grudge_foe > _grudge_player):
		provoked = false
		_aggro_t = 0.0
		_set_glow(Color.BLACK)
	# among several biters it stays with the one it is on unless the new one is clearly closer (a restart would reset its bite)
	if state == S.HUNT and _war and _prey != null and is_instance_valid(_prey) and not _prey.is_dead \
			and global_position.distance_to(_prey.global_position) <= global_position.distance_to(attacker.global_position) + 1.0:
		return
	if _prey != attacker or state != S.HUNT:
		_start_war(attacker, lured)


func _fade_grudges() -> void:
	var now := _now_s()
	var keep := pow(0.5, (now - _grudge_at) / float(DataDB.survival["war"]["grudge_halflife_s"]))
	_grudge_player *= keep
	_grudge_foe *= keep
	_grudge_at = now


# --- Ryhmittymät: asenne pelaajaan, seuraajat ----------------------------------------------------

var faction := ""
var _gift_flash_t := 0.0


func faction_id() -> String:
	if faction == "":
		faction = Factions.of(monster_id)
	return faction


## Pelaajan asenne tälle ryhmittymälle: allied | friendly | neutral | hostile.
func attitude() -> String:
	if guard_mode:
		return "allied" if HeirTrials.is_heir() else "hostile"   # the city's heir is let through (r4, world/city/heir_trials.gd)
	if is_giant or GameState.world == null or GameState.run == null:
		return "neutral"
	return Factions.attitude(Factions.reputation(GameState.world, faction_id(), GameState.run.form_id))


func is_friendly_to_player() -> bool:
	var a := attitude()
	return (a == "friendly" or a == "allied") and not provoked




## Aggressiivisuus: "aggressive" (hyökkää heti havaittuaan), "territorial" (vain jos tulet liian lähelle) tai "passive" (vain provosoituna).
# --- Hulluus (core/madness.gd, docs/plans/world/suunnitelma_torni.md kohta 6) ----------------------------------

var _madness: Dictionary = {}
var _mrng := RandomNumberGenerator.new()
var madness_kind := ""          ## käynnissä oleva kohtaus: frenzy | freeze | wail | ""
var _mad_t := 0.0
var _mad_wait := 0.0
var _mad_dir := Vector3.ZERO
var _mad_hit_cd := 0.0
var _hesitate_t := 0.0
var _hesitated := false


func _mad_mult() -> float:
	return float(get_meta("madness", 1.0))


## Kohtaukset vain levossa ja kulkiessa (ei kesken taistelun). Palauttaa true, kun kohtaus ohjaa liikettä tällä ruudulla.
func _tick_madness(delta: float) -> bool:
	if madness_kind == "":
		if (state != S.IDLE and state != S.WANDER) or sleeping or dormant:
			return false
		_mad_wait -= delta
		if _mad_wait > 0.0:
			return false
		_mad_wait = Madness.next_wait(_madness, _mrng)
		var k := Madness.pick(_madness, _mrng, _mad_mult())
		if k == "":
			return false
		start_fit(k)
	_mad_t -= delta
	if _mad_t <= 0.0:
		madness_kind = ""
		velocity.x = 0.0
		velocity.z = 0.0
		return false
	if madness_kind == "frenzy":
		_tick_frenzy(delta)
	else:
		velocity.x = 0.0
		velocity.z = 0.0
		if madness_kind == "freeze" and _can_notice_player():   # mutiseva huomaa vain aivan läheltä (aistit heikkoina)
			madness_kind = ""
			_notice()
			return false
	return true


## Kohtauksen aloitus (myös testeistä): frenzy ryntää satunnaiseen suuntaan, freeze pysähtyy mutisemaan, wail herättää lähellä olevat omat.
func start_fit(kind: String) -> void:
	madness_kind = kind
	_mad_t = Madness.duration(_madness, kind, _mrng)
	var a := _mrng.randf() * TAU
	_mad_dir = Vector3(cos(a), 0.0, sin(a))
	_mad_hit_cd = 0.4
	if kind == "wail":
		_voice()
		var r := float(_madness.get("wail_radius", 14.0))
		for o in get_tree().get_nodes_in_group("enemies"):
			var e := o as Enemy
			if e != null and e != self and not e.is_dead and e.faction_id() == faction_id() and e.global_position.distance_to(global_position) < r:
				e.wake()   # valppaaksi, ei vielä hyökkää
		_find_player()
		var lines: Array = _madness.get("wail_lines", [])
		if _player_alive() and not lines.is_empty() and _player.global_position.distance_to(global_position) < 18.0 \
				and _mrng.randf() < float(_madness.get("wail_line_chance", 0.25)):
			Events.message.emit(str(lines[_mrng.randi() % lines.size()]), "quiet")


func _tick_frenzy(delta: float) -> void:
	if _wall_ahead(_mad_dir, 0.6, 1.2):
		var a := _mrng.randf() * TAU
		_mad_dir = Vector3(cos(a), 0.0, sin(a))
	_facing = lerp_angle(_facing, atan2(-_mad_dir.x, -_mad_dir.z), minf(1.0, _turn * delta))
	var sp := float(cfg["chase_speed"]) * 0.8
	velocity.x = _mad_dir.x * sp
	velocity.z = _mad_dir.z * sp
	_mad_hit_cd -= delta
	if _mad_hit_cd > 0.0:
		return
	_mad_hit_cd = 0.8
	var reach := float(_madness.get("frenzy_hit_r", 1.7))
	if _player_alive() and _player.global_position.distance_to(global_position) < reach and not is_friendly_to_player():
		madness_kind = ""   # pelaaja tielle: raivo kääntyy pelaajaan
		_notice()
		return
	var best: Enemy = null
	var bd := reach
	for o in get_tree().get_nodes_in_group("enemies"):
		var e := o as Enemy
		if e == null or e == self or e.is_dead:
			continue
		var d := e.global_position.distance_to(global_position)
		if d < bd:
			bd = d
			best = e
	if best != null:
		var to := best.global_position - global_position
		_facing = atan2(-to.x, -to.z)
		_em.play("telegraph", 1.4, 0.05, true)
		best.madness_hurt(damage_value() * float(_madness.get("frenzy_damage_mult", 0.6)), global_position)


## Raivoavan toverin isku (oma vahinko sallittu vain raivokohtauksessa): ei provosoi pelaajaa vastaan eikä hälytä pesää.
func madness_hurt(amount: float, from_pos: Vector3) -> void:
	if is_dead or ambusher:
		return
	hp -= amount
	DamageNumber.spawn(get_parent(), global_position + Vector3(0, 1.5 * float(cfg["scale"]), 0), DamageNumber.fmt(amount), "hit")
	_flash(Color(1, 0.6, 0.6), 0.15)
	var away := global_position - from_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	velocity.x = away.x * 3.0
	velocity.z = away.z * 3.0
	if hp <= 0.0:
		killed_by_player = false
		killed_by_enemy = true   # ei pelaajan tappo: ei kokemusta, laskureita eikä ryhmittymän vihaa
		_die()


func temper_of() -> String:
	if has_meta("temper"):
		return str(get_meta("temper"))
	if cfg.has("temper"):
		return str(cfg["temper"])
	return "aggressive" if bool(cfg.get("aggressive", true)) else "passive"


# --- Ruumis maahan --------------------------------------------------------------------------------

const CORPSE_SETTLE_S := 2.4
var _corpse_floor := 0.0
var _corpse_fall := 0.0   # current sinking speed of a body that died above the floor


## Lattia mitataan säteellä ruumiin alta (ruumis voi olla ilmassa, rinteellä tai kannettu): ei oleteta, että juuri on lattialla.
func _floor_below_corpse() -> float:
	var rq := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.6, 0), global_position + Vector3(0, -10.0, 0), 1)
	var rh := get_world_3d().direct_space_state.intersect_ray(rq)
	return global_position.y if rh.is_empty() else (rh["position"] as Vector3).y


## Height the model has to move for its lowest bone to rest on the floor (a little above it, for the thickness of the mesh).
func _corpse_adjust(floor_y: float) -> float:
	if _model == null or not is_instance_valid(_model) or not is_inside_tree():
		return 0.0   # alue on voitu poistaa puusta ajastimen aikana
	var sk := _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk == null:
		return 0.0
	var low := INF
	for i in sk.get_bone_count():
		low = minf(low, (sk.global_transform * sk.get_bone_global_pose(i).origin).y)
	return floor_y + 0.06 * float(cfg.get("scale", 1.0)) - low


## Every frame of the death: out of the floor at once, down to it as a fall.
func _settle_corpse(_t: float) -> void:
	var adjust := _corpse_adjust(_corpse_floor)
	if adjust >= 0.0:
		_corpse_fall = 0.0
	else:
		var delta := get_process_delta_time()
		_corpse_fall += 20.0 * delta
		adjust = maxf(adjust, -_corpse_fall * delta)
	if adjust != 0.0:
		_model.position.y += adjust


## Alin luu lasketaan lattian tasolle, ettei ruumis leiju.
func _ground_corpse() -> void:
	if not is_dead or not is_inside_tree():
		return
	var adjust := _corpse_adjust(_floor_below_corpse())
	if absf(adjust) > 0.02:
		create_tween().tween_property(_model, "position:y", _model.position.y + adjust, 0.35)

