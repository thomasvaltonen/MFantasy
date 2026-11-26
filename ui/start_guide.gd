class_name StartGuide
extends Node
## Uuden pelaajan alkuohjaus (vain vauvagoblinina aloitettu peli): maihin -> hengähdys -> tutki sienet -> syö sieni (taso 2) -> ensimmäinen kätkö ->
## vapaata kuljeskelua -> hiivi nukkuvan ohi -> ensimmäinen evoluutio. Yksi asia kerrallaan; mitään ei estetä, ja ohitettu vaihe hypätään yli.

enum Step { SWIM, BREATHE, INSPECT, EAT, STASH, SNEAK, EVOLVE, BECOMING, AFTER, DONE }

const BREATHE_S := 5.0
const ROAM_S := 30.0          # kätkön jälkeen näin kauan ilman ohjetta ennen hiivintäoppia
const SNEAK_GIVE_UP_S := 150.0

var player: Player
var hud: Hud
var step: int = Step.SWIM
var _plate: BandLabel
var _t := 0.0
var _ate := false
var _sleeper: Enemy
var _sleeper_fled_t := -1.0
var _near_t := 0.0


func _ready() -> void:
	GameState.hold_evolution_prompt = true
	Events.ate.connect(_on_ate)
	_plate = BandLabel.new(30, Color("ffe0a0"), 0.8)
	_plate.name = "GuideHint"
	_plate.hide_when_empty = false
	_plate.label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_plate.label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_plate.label.add_theme_constant_override("outline_size", 6)
	_plate.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate.offset_top = -230.0
	_plate.offset_bottom = -230.0
	_plate.visible = false
	hud._root.add_child(_plate)


func _exit_tree() -> void:
	GameState.hold_evolution_prompt = false


func _on_ate() -> void:
	_ate = true


func _key(action: String) -> String:
	return KeyBindings.key_name(action)


func _say(text: String) -> void:
	_plate.visible = text != ""
	if _plate.text != text:
		_plate.text = text


func _go(next: int) -> void:
	step = next
	_t = 0.0
	_say("")


func _process(delta: float) -> void:
	var run: RunState = GameState.run
	if player == null or run == null or not is_instance_valid(player):
		return
	_t += delta
	_tick_sleeper(delta)
	var evolved := run.form_id != "goblin_baby"
	if evolved and step < Step.AFTER:
		_go(Step.AFTER)
	elif player.evolving != "" and step < Step.BECOMING:
		_go(Step.BECOMING)   # pelaaja aloitti evoluution itse ennen ohjetta
	match step:
		Step.SWIM:
			if not player.swimming and player.is_on_floor() and player.global_position.y > 0.5 and _t > 1.0:
				_go(Step.BREATHE)
				_catch_breath()
		Step.BREATHE:
			if Input.get_vector("move_left", "move_right", "move_forward", "move_back") != Vector2.ZERO:
				player._anim_lock = 0.0   # liikkeelle lähtö keskeyttää kyyristymisen
			if _t >= BREATHE_S:
				_go(Step.INSPECT)
		Step.INSPECT:
			if _t > 1.0:
				_say("Glowing mushrooms!  Aim at them and press %s to inspect" % _key("appraise"))
			if run.discovered.has("first_inspect"):
				_top_up(run, 0.5)
				_go(Step.EAT)
		Step.EAT:
			if _ate:
				_top_up(run, 1.0)   # syöminen antaa loput: taso 2
				_go(Step.STASH)
			elif _t > 2.5:
				_say("Hungry?  Eat a mushroom with %s" % _key("interact"))
			if _t > 90.0:
				_top_up(run, 1.0)
				_go(Step.STASH)
		Step.STASH:
			var st := get_tree().get_first_node_in_group("stashes_start") as Stash
			if st == null or st._is_found() or _t > 120.0:
				_go(Step.SNEAK)
			elif _t > 5.0 and player.global_position.distance_to(st.global_position) < 10.0:
				_say("Something is wedged under that flat stone")
		Step.SNEAK:
			if _sleeper == null:
				_spawn_sleeper()
			if _t < ROAM_S:
				_say("")
			elif _sleeper == null or not is_instance_valid(_sleeper) or _sleeper_fled_t >= 0.0 or _t > SNEAK_GIVE_UP_S:
				_go(Step.EVOLVE)
			elif player.global_position.distance_to(_sleeper.global_position) < 15.0:
				_say("Something is asleep over there.  Press %s and creep past" % _key("sneak"))
				if player.global_position.distance_to(_sleeper.global_position) < 6.0:
					_near_t += delta
					if player.sneaking and _near_t > 3.0:
						_go(Step.EVOLVE)   # hiivitty vierestä herättämättä
			else:
				_say("")
		Step.EVOLVE:
			GameState.hold_evolution_prompt = false
			if player.evolving != "":
				_go(Step.BECOMING)
			elif hud._evo_menu.visible:
				_say("Choose your new form")
			elif run.can_evolve() and _t > 2.0:
				_say("Your body wants to change.  Find a quiet spot and press %s" % _key("evolve"))
			else:
				_say("")
		Step.BECOMING:
			_say("Stay still: your body is changing")
			if player.evolving == "" and not evolved:
				_go(Step.EVOLVE)   # keskeytyi: yritä uudelleen
		Step.AFTER:
			GameState.hold_evolution_prompt = false
			if player.evolving != "":
				_say("Stay still: your body is changing")
				_t = 0.0
			elif _t < 10.0:
				_say("You have grown!  Not everything here is friendly")
			else:
				step = Step.DONE
		Step.DONE:
			_plate.queue_free()
			queue_free()


## Nostaa kokemuksen osuuteen `frac` tarvittavasta (ei koskaan vähennä).
func _top_up(run: RunState, frac: float) -> void:
	if run.progression.at_cap():
		return
	var missing := run.progression.xp_needed() * frac - run.progression.xp
	if missing > 0.0:
		run.add_xp(missing + (0.001 if frac >= 1.0 else 0.0))


## Maihin noustessa vauva kyyristyy hetkeksi ja haukkoo henkeä.
func _catch_breath() -> void:
	player._anim_lock = 3.0
	player._play("Crouch_Idle", 1.0, 0.35, true)
	Sfx.play("breath_heavy", 0.0, -2.0)
	get_tree().create_timer(1.6).timeout.connect(func() -> void: Sfx.play("breath_heavy", 0.0, -7.0))


## Pieni nukkuva olento rannan jatkokäytävässä: herää, jos sen ohi kävellään tai juostaan, ja pakenee (ei hyökkää).
func _spawn_sleeper() -> void:
	var world := get_parent()
	var region: Region = world.get("region") if world != null else null
	if region == null or not region.def.has("start_sleeper"):
		return
	var s: Array = region.def["start_sleeper"]
	var p := region.floor_near(float(s[0]), float(s[1]), 8.0)
	if p.y == -INF:
		return
	_sleeper = Enemy.new()
	_sleeper.monster_id = "cellar_spider"
	_sleeper.region_id = region.id
	_sleeper.dormant = true
	_sleeper.position = p   # liike pois päältä: suoraan lattiaan
	region.add_child(_sleeper)
	# nukkuu oikeasti: ei liikettä eikä ajattelua ennen heräämistä; matalaksi käpertynyt ja hengitys hidas
	_sleeper.set_physics_process(false)
	if _sleeper._em != null:
		_sleeper._em.play("idle")
		_sleeper._em.set_speed(0.18)
		_sleeper._em.root.scale.y *= 0.65


func _tick_sleeper(delta: float) -> void:
	if _sleeper == null or not is_instance_valid(_sleeper) or _sleeper.is_dead:
		return
	if _sleeper_fled_t >= 0.0:
		_sleeper_fled_t += delta
		if _sleeper_fled_t > 6.0:
			_sleeper.queue_free()
		return
	var d := player.global_position.distance_to(_sleeper.global_position)
	if _sleeper.dormant and _sleeper.hp < _sleeper.max_hp:
		_sleeper.dormant = false   # lyönti herättää
	var loud := not player.sneaking and Vector2(player.velocity.x, player.velocity.z).length() > 0.6
	if (d < 5.0 and loud) or d < 1.4 or not _sleeper.dormant:
		_sleeper_fled_t = 0.0
		_sleeper.set_physics_process(true)
		if _sleeper._em != null:
			_sleeper._em.set_speed(1.0)
			_sleeper._em.root.scale.y /= 0.65
		_sleeper.dormant = false
		_sleeper.sleeping = false
		_sleeper._begin_flee(player, 6.0, false)
		Events.message.emit("[It stirs and scuttles away]", "info")

