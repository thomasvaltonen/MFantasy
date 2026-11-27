class_name StartGuide
extends Node
## Uuden pelaajan alkuohjaus (vain vauvagoblinina aloitettu peli): maihin -> hengähdys -> tutki sienet -> syö sieni (taso 2) -> ensimmäinen evoluutio.
## Näkyy pysyvänä vihjeenä ruudun alaosassa; mitään ei estetä, ja ohje päättyy, kun ensimmäinen evoluutio on ohi.


enum Step { SWIM, BREATHE, INSPECT, EAT, EVOLVE, BECOMING, AFTER, DONE }

const BREATHE_S := 5.0

var player: Player
var hud: Hud
var step: int = Step.SWIM
var _plate: BandLabel
var _t := 0.0
var _ate := false


func _ready() -> void:
	GameState.hold_evolution_prompt = true
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	if get_tree().paused:
		_plate.visible = false   # valikko tai tauko: ohje ei jää ikkunan alle
		return
	_plate.visible = _plate.text != ""
	_t += delta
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
			# vihje vasta, kun pelaaja on pois vedestä ja katsoo sieniä
			if _looking_at_mushrooms():
				_seen_mushrooms = true
				_say("Glowing mushrooms!  Aim at them and press %s to inspect" % _key("appraise"))
			elif not _seen_mushrooms or not _mushrooms_near(12.0):
				_say("")
			if run.discovered.has("first_inspect"):
				_top_up(run, 0.5)
				_go(Step.EAT)
		Step.EAT:
			if _ate:
				_top_up(run, 1.0)   # syöminen antaa loput: taso 2
				_go(Step.EVOLVE)
			elif _t > 2.5:
				_say("Hungry?  Eat a mushroom with %s" % _key("interact"))
			if _t > 90.0:
				_top_up(run, 1.0)
				_go(Step.EVOLVE)
		Step.EVOLVE:
			GameState.hold_evolution_prompt = true   # ohje kertoo näppäimen itse: ei toista kehotetta päälle
			if player.evolving != "":
				_go(Step.BECOMING)
			elif hud._evo_menu.visible:
				_say("")   # valikko puhuu puolestaan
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
			elif _t < 6.0 and not player._is_hunted():
				_say("You have grown!  Not everything here is friendly")
			else:
				step = Step.DONE
		Step.DONE:
			_plate.queue_free()
			queue_free()


var _seen_mushrooms := false


## Onko jokin hehkusieni lähellä (m).
func _mushrooms_near(range_m: float) -> bool:
	for n in get_tree().get_nodes_in_group("pickups"):
		var pk := n as Pickup
		if pk != null and pk.item_id == GlowSpot.ITEM and pk.global_position.distance_to(player.global_position) < range_m:
			return true
	return false


## Katsooko kamera sieniä: pelaaja maalla ja jokin hehkusieni 11 m sisällä lähellä ruudun keskustaa.
func _looking_at_mushrooms() -> bool:
	if player.swimming:
		return false
	var cam: Camera3D = player._camera
	var fwd := -cam.global_transform.basis.z
	for n in get_tree().get_nodes_in_group("pickups"):
		var pk := n as Pickup
		if pk == null or pk.item_id != GlowSpot.ITEM or pk.global_position.distance_to(player.global_position) > 11.0:
			continue
		var to := (pk.global_position + Vector3(0, 0.2, 0) - cam.global_position).normalized()
		if fwd.dot(to) > 0.94:   # noin 20 asteen sisällä keskeltä
			return true
	return false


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
