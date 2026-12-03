class_name StartGuide
extends Node
## Uuden pelaajan alkuohjaus (vain vauvagoblinina aloitettu peli): maihin -> hengähdys -> pelaaja valitsee suunnan -> taso 2 -> hiiviskely -> ensimmäinen evoluutio.
## Yksi asia kerrallaan: rivien välissä on tauko, ja ohje väistää isot ilmoitukset.
## Rivi näytetään vain siellä, mihin pelaaja on itse mennyt: syötävien luona kehote tutkia ja syödä, vaarallisen vartijan näkyessä varoitus ja kehote
## zoomata ja tutkia kaukaa. Katsetta ei käännetä. Mitään ei estetä, ja ohje päättyy, kun ensimmäinen evoluutio on ohi. Luvut data/hints.json `opening`.


enum Step { SWIM, BREATHE, EXPLORE, SNEAK, EVOLVE, BECOMING, AFTER, DONE }

const BREATHE_S := 1.0   ## näin kauan rantautumisen jälkeen pelaaja haukkoo henkeä

var player: Player
var hud: Hud
var step: int = Step.SWIM
var _plate: BandLabel
var _t := 0.0
var _ate := false
var _eaten := 0           ## syötyjä sieniä ohjeen aikana
var _away_t := 0.0        ## aika poissa syötävien luota syömisen jälkeen
var _food_seen := false   ## syötävää on tutkittu
var _food_t := 0.0        ## aika syötävien luona tutkimisen jälkeen
var _eat_waited := 0.0    ## kauanko syömiskehote on ollut näkyvissä
var _guard: Enemy
var _danger := false      ## vartijan varoitus on voimassa
var _unseen_t := 0.0
var _looked_t := -1.0     ## aika vartijan tutkimisesta (-1 = ei tutkittu)
var _gap_t := 0.0         ## tauko ennen seuraavaa riviä
var _shown_t := 0.0       ## kauanko nykyinen rivi on ollut näkyvissä (luettavissa)
var _sneak_moved := 0.0   ## kauanko on hiivitty liikkeessä
var _sneak_tip := 0.0     ## kauanko viimeinen hiiviskelyneuvo on näkynyt


func _ready() -> void:
	GameState.hold_evolution_prompt = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.ate.connect(_on_ate)
	Events.appraisal_report.connect(_on_report)
	Events.appraised.connect(_on_appraised)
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
	_eaten += 1


func _on_report(_lines: Array) -> void:
	if player != null and player.aimed_enemy() == null:
		var pk := player._aimed_inspectable() as Pickup
		if pk != null and pk.item_id == GlowSpot.ITEM:
			_food_seen = true


func _on_appraised(monster_id: String) -> void:
	if monster_id == str(_cfg()["danger_species"]) and _looked_t < 0.0:
		_looked_t = 0.0


func _key(action: String) -> String:
	return KeyBindings.key_name(action)


func _cfg() -> Dictionary:
	return DataDB.hints["opening"]


func _wait(id: String) -> float:
	return float(_cfg()[id])


## Tasainen rytmi: rivi pysyy näkyvissä vähintään `min_line_s` ennen kuin se vaihtuu tai katoaa (paitsi kiireellinen), ja rivien väliin jää lyhyt tauko.
func _say(text: String, urgent := false) -> void:
	if _plate.text != text:
		if not urgent and _plate.text != "" and _shown_t < _wait("min_line_s"):
			return   # edellinen rivi on vielä kesken lukemisen
		if not urgent and text != "" and _plate.text != "":
			_gap_t = _wait("line_gap_s")   # vanha rivi pois ja hetki hiljaista ennen uutta
			_plate.text = ""
		elif urgent or _gap_t <= 0.0 or text == "":
			_plate.text = text
			_shown_t = 0.0
	_plate.visible = _plate.text != ""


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
	_plate.visible = _plate.text != "" and not Instinct.speaking and not hud.busy()   # one lesson at a time
	_gap_t -= delta
	if hud.busy():
		_gap_t = maxf(_gap_t, _wait("line_gap_s"))
	_t += delta
	if _plate.visible:
		hud.spoke()
		_shown_t += delta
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
				_go(Step.EXPLORE)
		Step.EXPLORE:
			# Syöminen on oma hetkensä: muutama sieni (taito tulee kolmannesta), tai pelaaja lähtee itse muualle.
			_away_t = 0.0 if _near_food() else _away_t + delta
			var fed := _eaten >= int(_wait("eat_count")) or (_ate and _away_t >= _wait("leave_food_s"))
			if fed and run.discovered.has("first_inspect"):
				_go(Step.SNEAK)
			else:
				var warning := _danger_line(delta)
				_say(warning if warning != "" else _food_line(delta, run), warning != "")
				if _eat_waited > _wait("eat_fallback_s") and run.discovered.has("first_inspect"):
					_go(Step.SNEAK)
		Step.SNEAK:
			GameState.hold_evolution_prompt = true
			if player.evolving != "":
				_go(Step.BECOMING)
			else:
				_sneak_lesson(delta)
		Step.EVOLVE:
			GameState.hold_evolution_prompt = true   # ohje kertoo näppäimen itse: ei toista kehotetta päälle
			if player.evolving != "":
				_go(Step.BECOMING)
			elif hud._evo_menu.visible:
				_say("", true)   # valikko puhuu puolestaan
			elif run.can_evolve() and _t >= _wait("before_evolve_s"):
				_say("Your body wants to change.  Find a quiet spot and press %s" % _key("evolve"))
			elif not run.can_evolve() and _t >= _wait("inspect_hint_s"):
				var warning := _danger_line(delta)   # kasvu tulee tutkimisesta: neuvo tutkimaan olentoa kaukaa
				_say(warning if warning != "" else "You learn by looking.  Find a creature, hold %s and press %s to inspect it from afar" % [_key("zoom"), _key("appraise")], warning != "")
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


## Hiiviskelyn opetus rauhassa, askel kerrallaan: ensin hiivintä päälle, sitten liikkuminen hiljaa, lopuksi miksi sillä on väliä. Ei estä mitään:
## jos pelaaja ei halua hiipiä, ohje siirtyy eteenpäin.
func _sneak_lesson(delta: float) -> void:
	var warning := _danger_line(delta)
	if warning != "":
		_say(warning, true)
		return
	if _sneak_moved < _wait("sneak_move_s"):
		if not player.sneaking:
			_say("Most things down here are stronger than you.  Press %s to sneak" % _key("sneak"))
			if _t > _wait("sneak_wait_s"):
				_go(Step.EVOLVE)
			return
		_say("Move slowly.  Running is heard from far away")
		if Vector2(player.velocity.x, player.velocity.z).length() > 0.3:
			_sneak_moved += delta
		return
	_say("Strike only what has not seen you.  Otherwise slip past")
	if _plate.visible:
		_sneak_tip += delta
	if _sneak_tip >= _wait("sneak_tip_s"):
		_go(Step.EVOLVE)


## Vartija näkyvissä ja lähellä: varoitus ja kehote tutkia kaukaa; tutkimisen jälkeen lyhyt neuvo väistyä.
func _danger_line(delta: float) -> String:
	if _looked_t >= 0.0:
		_looked_t += delta
	if not is_instance_valid(_guard) or _guard.is_dead:
		_guard = _find_guard()
		_danger = false
		if _guard == null:
			return ""
	var d := _guard.global_position.distance_to(player.global_position)
	var reach := _wait("danger_range")
	var seen := d <= reach and _sees(_guard)
	_unseen_t = 0.0 if seen else _unseen_t + delta
	if seen:
		_danger = true
	elif d > reach + 6.0 or _unseen_t > 4.0:
		_danger = false
	if not _danger:
		return ""
	if _guard.is_aware_of_player():
		return "It has seen you!  Run!"
	if _looked_t >= 0.0:
		return "Too strong for you.  Slip away quietly" if _looked_t < _wait("after_look_s") else ""
	return "Danger!  Come no closer.  Hold %s to zoom, then press %s to inspect it" % [_key("zoom"), _key("appraise")]


## Syötävien luona: tutki, sitten syö.
func _food_line(delta: float, run: RunState) -> String:
	if _ate:
		if not _near_food():
			return ""
		if not run.discovered.has("first_inspect"):
			return "Glowing mushrooms!  Aim at one and press %s to inspect it" % _key("appraise")
		return "Eat a few more.  Your body learns from what it eats"

	if not _near_food():
		return ""
	if not run.discovered.has("first_inspect"):
		return "Glowing mushrooms!  Aim at one and press %s to inspect it" % _key("appraise")
	_food_t += delta
	if _food_seen and _food_t < _wait("before_eat_s"):
		return ""
	_eat_waited += delta
	return "Now eat one:  walk up to a mushroom and press %s" % _key("interact")


func _near_food() -> bool:
	for n in get_tree().get_nodes_in_group("pickups"):
		var pk := n as Pickup
		if pk != null and pk.item_id == GlowSpot.ITEM and pk.global_position.distance_to(player.global_position) <= _wait("food_range"):
			return true
	return false


func _find_guard() -> Enemy:
	var best: Enemy = null
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and not e.is_dead and e.monster_id == str(_cfg()["danger_species"]) \
				and (best == null or e.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = e
	return best


func _sees(e: Enemy) -> bool:
	var q := PhysicsRayQueryParameters3D.create(player.global_position + Vector3(0, 0.9 * player.scale.y, 0), e.global_position + Vector3(0, float(e.cfg["height"]) * 0.7, 0))
	q.exclude = [player.get_rid(), e.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit["collider"] is Enemy


## Maihin noustessa vauva kyyristyy hetkeksi ja haukkoo henkeä.
func _catch_breath() -> void:
	player._anim_lock = 1.0
	player._play("Crouch_Idle", 1.0, 0.35, true)
	Sfx.play("breath_heavy", 0.0, -2.0)
	get_tree().create_timer(1.6).timeout.connect(func() -> void: Sfx.play("breath_heavy", 0.0, -7.0))
