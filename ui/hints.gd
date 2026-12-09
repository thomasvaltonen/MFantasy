class_name Hints
extends Node
## Luontevat vihjeet oikean alakulman järjestelmälokiin (data/hints.json): selittävät mekaniikkaa, kun se ensimmäisen kerran koskee pelaajaa.
## Yksi kerrallaan, väli `gap_s` ja vasta kun ruudulla on ollut `quiet_s` hiljaista (`now`-vihjeet, vaara ja hätä, tulevat heti); ei alkuohjauksen
## aikana (paitsi `in_guide`). Kukin kerran per peli (run.discovered).

var hud: Hud
var _t := 0.0
var _gap := 0.0
var _idle_t := 0.0        ## time without gaining experience and without being hunted
var _progress := Vector2.ZERO   ## level and xp at the last check


func _process(delta: float) -> void:
	_t += delta
	_gap -= delta
	if _t < 0.5:
		return
	var step := _t
	_t = 0.0
	var run: RunState = GameState.run
	var player: Player = hud.player if hud != null else null
	if run != null and player != null and is_instance_valid(player):
		_track_idle(step, run, player)
	if run == null or player == null or not is_instance_valid(player) or GameState.counters_paused or player.evolving != "" or player.swimming:
		return
	if hud.busy() or Instinct.speaking:
		return
	var guide := hud._root.get_node_or_null("GuideHint") as Control
	var guide_visible := guide != null and guide.visible
	var cfg: Dictionary = DataDB.hints
	var ctx := run.ctx()
	for h in cfg.get("hints", []):
		var key := "hint_" + str(h["id"])
		var in_guide := bool(h.get("in_guide", false))
		var urgent := bool(h.get("now", false))
		if run.discovered.has(key) or (GameState.hold_evolution_prompt and not in_guide):
			continue
		if guide_visible and not (urgent and in_guide):
			continue
		if not urgent and (_gap > 0.0 or hud.quiet_for() < float(cfg.get("quiet_s", 20.0))):
			continue
		var ok := Conditions.evaluate(h["when"], ctx) if h.has("when") else _state(str(h["state"]), player, run)
		if not ok:
			continue
		run.discovered[key] = true
		_gap = float(cfg.get("gap_s", 45.0))
		var text := str(h["text"])
		for a in ["throw", "stash", "rest", "menu", "sneak", "interact", "appraise", "hood"]:
			text = text.replace("{%s}" % a, KeyBindings.key_name(a))
		Events.message.emit(text, "hint")
		return


func _track_idle(step: float, run: RunState, player: Player) -> void:
	var now := Vector2(run.progression.level, run.progression.xp)
	_idle_t = 0.0 if now != _progress or player._is_hunted() else _idle_t + step
	_progress = now


## Anything of a group within `dist` metres (what the goblin senses, not what it should do).
func _any_within(player: Player, group: String, dist: float) -> bool:
	for n in player.get_tree().get_nodes_in_group(group):
		var node := n as Node3D
		if node != null and node.global_position.distance_to(player.global_position) < dist and not (node is Enemy and (node as Enemy).is_dead):
			return true
	return false


func _state(state: String, player: Player, run: RunState) -> bool:
	if state.begins_with("pouch:"):
		return int(run.pouch.get(state.substr(6), 0)) > 0
	if state == "sense:remains":
		return _any_within(player, "danger_signs", 3.5)
	if state == "sense:map":
		if GameState.world == null or GameState.world.flags.has("map"):
			return false
		for n in player.get_tree().get_nodes_in_group("stashes"):
			var st := n as Stash
			if st != null and st.global_position.distance_to(player.global_position) < 12.0 and st.holds_map():
				return true
		return false
	if state == "village:near":
		return _any_within(player, "villagers", 30.0)
	if state == "tribe:wary":
		for n in player.get_tree().get_nodes_in_group("tribe_watches"):
			var w := n as TribeWatch
			if w != null and w.mind.is_wary() and w.leader != null and is_instance_valid(w.leader) and w.leader.global_position.distance_to(player.global_position) < 60.0:
				return true
		return false
	if state == "sense:giant":
		return _any_within(player, "giants", 26.0)
	if state.begins_with("near:"):
		var pk := player._nearest_pickup(2.5)
		return pk != null and str(pk.item_id) == state.substr(5)
	match state:
		"wandering":
			return run.form_history.size() == 2 and _idle_t >= float(DataDB.hints["wander_s"])
		"hungry":
			return run.is_hungry()
		"low_hp":
			return (player.vitals.hp > 0.0 and player.vitals.hp < player.vitals.max_hp * 0.35
				and not player._is_hunted() and not player.resting)
		"skill_points":
			return run.progression.skill_points >= 2
		"carrying":
			return is_instance_valid(player._carry)
	return false
