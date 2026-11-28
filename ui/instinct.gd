class_name Instinct
extends Node
## First encounter, taught without a tutorial, in three layers:
## 1) the world: the first ordinary creature the player gets near is busy eating with its back turned, so it can be watched;
## 2) the goblin's body: it breathes hard at the first sight and later near anything that could kill it quickly;
## 3) an instinct line with a key cap, only for what the player has not done (sneak, inspect, strike). Nothing is blocked.
## Numbers and lines: data/hints.json `first_encounter`. Done once per game (run.discovered).

const DONE_KEY := "lesson_encounter"

static var enabled := true
static var speaking := false   ## an instinct line is on screen (the opening guide waits)

var hud: Hud
var creature: Enemy
var line := ""   ## id of the line on screen ("" = none)
var _seen := false
var _t := 0.0          # time since the creature was first seen
var _age := 0.0        # time since it was chosen
var _scan_t := 0.0
var _chew_t := 0.0
var _breath_t := 0.0
var _sneaked := false
var _inspected := false
var _plate: PanelContainer
var _text: Label
var _key: Label


func _ready() -> void:
	Events.appraised.connect(_on_appraised)


func _exit_tree() -> void:
	speaking = false


func _on_appraised(_monster_id: String) -> void:
	_inspected = true


func _cfg() -> Dictionary:
	return DataDB.hints["first_encounter"]


func _process(delta: float) -> void:
	var run: RunState = GameState.run
	var player: Player = hud.player if hud != null else null
	if not enabled or run == null or player == null or not is_instance_valid(player) or not player.is_inside_tree() \
			or get_tree().paused or GameState.counters_paused or hud.busy() or player.swimming or player.resting or player.evolving != "" or player.vitals.hp <= 0.0:
		_show("", null)
		return
	var c := _cfg()
	_breathe(delta, player, c)
	if run.discovered.has(DONE_KEY):
		_show("", null)
		return
	_sneaked = _sneaked or player.sneaking
	if creature != null and (not is_instance_valid(creature) or creature.is_dead):
		_finish(run)
		return
	if creature == null:
		_scan_t -= delta
		if _scan_t <= 0.0:
			_scan_t = 0.2
			_pick(player, c)
		return
	_age += delta
	var d := player.global_position.distance_to(creature.global_position)
	var visible_now := _on_screen(creature) and _clear_view(player, creature)
	if visible_now and not _seen:
		_seen = true
		_startle(player)
	if _seen:
		_t += delta
	if creature.calm_t > 0.0:
		_chew_t -= delta
		if _chew_t <= 0.0:
			_chew_t = float(c["chew_s"])
			Sfx.play_at("eat", creature.global_position, -6.0)
	if creature.is_aware_of_player() or d > float(c["leave_range"]) or _age > float(c["calm_s"]) + 10.0:
		_finish(run)
		return
	var want := ""
	if _seen and creature.is_unaware():
		if d <= float(c["strike_range"]) and float(run.counters.get("attacks_light", 0.0)) < 1.0:
			want = "strike"
		elif not _sneaked and _t >= float(c["sneak_after_s"]):
			want = "sneak"
		elif _sneaked and not _inspected and d <= float(c["inspect_range"]) and visible_now \
				and player.vitals.mp >= run.skills.mp_cost("appraisal", float(DataDB.survival["appraise"]["mp_cost"])):
			want = "inspect"
	_show(want, creature)


## The first ordinary creature in view calms down, with its neighbours.
func _pick(player: Player, c: Dictionary) -> void:
	var best: Enemy = null
	var best_d := float(c["range"])
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or not _ordinary(e, c):
			continue
		var d := e.global_position.distance_to(player.global_position)
		if d < best_d and d > float(c["loud_range"]) and _clear_view(player, e):
			best = e
			best_d = d
	if best == null:
		return
	creature = best
	_age = 0.0
	_t = 0.0
	_seen = false
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e != null and _ordinary(e, c) and e.global_position.distance_to(best.global_position) <= float(c["group_radius"]):
			e.calm(player.global_position, float(c["calm_s"]))


## Guards, sleepers, ambushers, giants and creatures already after the player keep their own behaviour.
func _ordinary(e: Enemy, c: Dictionary) -> bool:
	return not e.is_dead and not e.dormant and not e.sleeping and not e.is_giant and not e.provoked and e.visible and e.is_unaware() \
			and e.monster_id != str(DataDB.hints["opening"]["danger_species"]) \
			and float(Ecology.species(e.monster_id).get("rank", 99.0)) <= float(c["max_rank"])


func _finish(run: RunState) -> void:
	if _seen:
		run.discovered[DONE_KEY] = true
	if is_instance_valid(creature):
		creature.calm_t = 0.0
	creature = null
	_show("", null)


func _clear_view(player: Player, e: Enemy) -> bool:
	var from := player.global_position + Vector3(0, 0.9 * player.scale.y, 0)
	var q := PhysicsRayQueryParameters3D.create(from, e.global_position + Vector3(0, float(e.cfg["height"]) * 0.7, 0))
	q.exclude = [player.get_rid(), e.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or hit["collider"] is Enemy


func _on_screen(e: Enemy) -> bool:
	var cam := e.get_viewport().get_camera_3d()
	return cam != null and cam.is_position_in_frustum(e.global_position + Vector3(0, float(e.cfg["height"]) * 0.6, 0))


## First sight: a sharp breath and, if standing still, a short crouch.
func _startle(player: Player) -> void:
	Sfx.play("breath_heavy", 0.0, -3.0)
	_breath_t = float(_cfg()["breath_s"])
	if player.state == Player.State.MOVE and Vector2(player.velocity.x, player.velocity.z).length() < 0.3 and player._anim_lock <= 0.0:
		player._anim_lock = 0.7
		player._play("Crouch_Idle", 1.0, 0.25, true)


## Quicker breathing while something that would kill the goblin in a few hits is close and in view.
func _breathe(delta: float, player: Player, c: Dictionary) -> void:
	_breath_t -= delta
	if _breath_t > 0.0:
		return
	_breath_t = 0.5
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead or e.dormant or not e.visible or e.global_position.distance_to(player.global_position) > float(c["danger_range"]):
			continue
		if e.damage_value() * float(c["danger_hits"]) >= player.vitals.hp and _clear_view(player, e):
			_breath_t = float(c["breath_s"])
			Sfx.play("breath_heavy", 0.0, -11.0)
			return


## The line sits low in the middle for the body's own moves, and over the creature for things done to it.
func _show(id: String, target: Enemy) -> void:
	line = id
	speaking = id != ""
	if id == "":
		if _plate != null:
			_plate.visible = false
		return
	if _plate == null:
		_build()
	var l: Dictionary = _cfg()["lines"][id]
	_text.text = str(l["text"])
	_key.text = KeyBindings.short_name(str(l["action"]))
	_plate.visible = true
	_plate.reset_size()
	var area: Vector2 = hud._root.size
	var pos := Vector2((area.x - _plate.size.x) * 0.5, area.y - 150.0)
	var cam := hud.get_viewport().get_camera_3d()
	if id != "sneak" and target != null and cam != null:
		var head := target.global_position + Vector3(0, float(target.cfg["height"]) + 0.55, 0)
		if not cam.is_position_behind(head):
			pos = cam.unproject_position(head) - Vector2(_plate.size.x * 0.5, _plate.size.y)
	_plate.position = pos.clamp(Vector2(24, 24), area - _plate.size - Vector2(24, 24))


func _build() -> void:
	_plate = PanelContainer.new()
	_plate.name = "InstinctLine"
	_plate.theme_type_variation = &"Band"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(row)
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 26)
	_text.add_theme_color_override("font_color", Color("e6d8b8"))
	_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_text.add_theme_constant_override("outline_size", 5)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_text)
	var cap := PanelContainer.new()
	cap.theme_type_variation = &"Slot"   # same cut box as the hotbar key
	cap.custom_minimum_size = Vector2(60, 32)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cap)
	_key = Label.new()
	_key.theme_type_variation = &"HudNum"
	_key.add_theme_font_size_override("font_size", 18)
	_key.add_theme_color_override("font_color", Noir.SEL)
	_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_child(_key)
	hud._root.add_child(_plate)
