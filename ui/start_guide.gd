class_name StartGuide
extends Node
## Uuden pelaajan alkuohjaus (vain vauvagoblinina aloitettu peli): maihin -> tutki hehkuvat sienet -> tason nousu -> ensimmäinen evoluutio askel askeleelta.
## Näkyy pysyvänä vihjeenä ruudun alaosassa; päättyy, kun ensimmäinen evoluutio on ohi.

enum Step { SWIM, INSPECT, EVOLVE, BECOMING, STASH, AFTER, DONE }

var player: Player
var hud: Hud
var step: int = Step.SWIM
var _plate: BandLabel
var _t := 0.0


func _ready() -> void:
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


func _key(action: String) -> String:
	return KeyBindings.key_name(action)


func _say(text: String) -> void:
	_plate.visible = text != ""
	if _plate.text != text:
		_plate.text = text


func _process(delta: float) -> void:
	var run: RunState = GameState.run
	if player == null or run == null or not is_instance_valid(player):
		return
	_t += delta
	var evolved := run.form_id != "goblin_baby"
	if evolved and step < Step.STASH:
		step = Step.STASH
		_t = 0.0
	match step:
		Step.SWIM:
			_say("")
			if not player.swimming and player.is_on_floor() and player.global_position.y > 0.5 and _t > 1.0:
				step = Step.INSPECT
				_t = 0.0
		Step.INSPECT:
			_say("Glowing mushrooms!  Aim at them and press %s to inspect" % _key("appraise"))
			if run.discovered.has("first_inspect"):   # mikä tahansa ensimmäinen tutkiminen (ryväs tai viereinen sieni)
				var missing := run.progression.xp_needed() - run.progression.xp
				if not run.progression.at_cap() and missing > 0.0:
					run.add_xp(missing)   # ensimmäinen tutkiminen opettaa: taso nousee ja evoluutio avautuu
				step = Step.EVOLVE
				_t = 0.0
			elif run.can_evolve():
				step = Step.EVOLVE
		Step.EVOLVE:
			if player.evolving != "":
				step = Step.BECOMING
			elif hud._evo_menu.visible:
				_say("Choose your new form")
			elif run.can_evolve():
				_say("You are ready to evolve!  Press %s   (the mushrooms can be eaten with %s)" % [_key("evolve"), _key("interact")])
			else:
				_say("")
		Step.BECOMING:
			_say("Stay still: your body is changing")
			if player.evolving == "" and not evolved:
				step = Step.EVOLVE   # keskeytyi: yritä uudelleen
		Step.STASH:
			var st := get_tree().get_first_node_in_group("stashes_start") as Stash
			if player.evolving != "":
				_say("Stay still: your body is changing")
				_t = 0.0
			elif st == null or st._is_found() or _t > 25.0 or player.global_position.distance_to(st.global_position) > 18.0:
				step = Step.AFTER
				_t = 0.0
			else:
				_say("Something is wedged under that flat stone")
		Step.AFTER:
			if player.evolving != "":
				_say("Stay still: your body is changing")
				_t = 0.0
			elif _t < 10.0:
				_say("You have grown!  Move quietly with %s: not everything here is friendly" % _key("sneak"))
			else:
				step = Step.DONE
		Step.DONE:
			_say("")
			queue_free()
			_plate.queue_free()
