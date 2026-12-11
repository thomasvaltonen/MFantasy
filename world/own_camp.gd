class_name OwnCamp
extends Node3D
## The player's own camp outside (act II, core/community.gd, data/community.json). Built by Outdoor from the "camp_site" sites and
## rebuilt whenever the community changes (place founded, a resident arrives, a stage opens). Before founding every candidate site is an
## old cold fire ring that can be claimed (talk); afterwards the chosen one burns (light source, rest) and grows by stage, the others stay cold rings.
## Residents stand by the fire in this version: they came on their own and stay (never followers).

var outdoor: Outdoor
var sites := {}     ## id -> Vector2
var fire_light: OmniLight3D
var residents := {}  ## id -> Node3D
var _seen := {}      ## asukkaat, jotka olivat jo leirissä edellisessä rakennuksessa (uusi tulija kävelee sisään)
var _built_once := false
var _entrance := Vector2.INF


func setup(o: Outdoor, site_points: Dictionary) -> void:
	outdoor = o
	sites = site_points
	for sid in sites:
		Community.live_pos[sid] = sites[sid]
	if not Events.community_changed.is_connected(_on_changed):
		Events.community_changed.connect(_on_changed)
	rebuild()


func _on_changed() -> void:
	rebuild.call_deferred()


func rebuild() -> void:
	if outdoor == null:
		return
	for c in get_children():
		c.queue_free()
	fire_light = null
	residents.clear()
	var taken: int = outdoor._ember_taken.size()
	var world: WorldState = GameState.world
	var cur := str(Community.state(world).get("site", "")) if world != null else ""
	for sid in sites:
		var c: Vector2 = sites[sid]
		if sid == cur:
			_build_camp(str(sid), c, int(Community.state(world).get("stage", 0)))
		elif sid != "ember_camp":
			_cold_ring(str(sid), c, cur == "")
	_stranded(world, cur != "")
	outdoor._ember_taken.resize(taken)
	_built_once = true


## Kiinni jäänyt toinen ensiasukas (community.json stranded): näkyy, kun leiri on perustettu eikä hän ole vielä asukas.
func _stranded(world: WorldState, founded: bool) -> void:
	var sd: Dictionary = Community.cfg().get("stranded", {})
	if sd.is_empty() or not founded or Community.has_resident(world, str(sd["resident"])):
		return
	var at := Vector2(float(sd["pos"][0]), float(sd["pos"][1]))
	if sd.has("strip") and outdoor.strip != null:   # metsätiellä: kaistan koordinaatit
		var sw := outdoor.strip.road_world(float(sd["strip"][0]), float(sd["strip"][1]))
		at = Vector2(sw.x, sw.z)
	var rd: Dictionary = (Community.cfg().get("residents", {}) as Dictionary).get(str(sd["resident"]), {})
	var look: Variant = outdoor.ground_at(at.x + 3.0, at.y - 2.0)
	if look == null:
		return
	var fig := _take(outdoor._ember_figure("", at, look, "own_resident", float(rd.get("scale", 0.62)), int(rd.get("tint", 0))))
	if fig != null:
		var t := DialogueTrigger.new()
		t.dialogue_id = str(sd["dialogue"])
		t.speaker = str(sd["name"])
		t.position = Vector3(0, 0.8, 0)
		fig.add_child(t)
		residents["stranded"] = fig


func _take(n: Node3D) -> Node3D:
	if n != null:
		n.reparent(self, false)
	return n


func _cold_ring(sid: String, c: Vector2, claimable: bool) -> void:
	var ring := _take(outdoor._place("orc_campfire", c, 0.3, 0.9, "cold_fire_ring"))
	_take(outdoor._place("firewood_stack", c + Vector2(2.2, -1.1), 1.1, 0.8))
	if ring != null and claimable:
		var t := DialogueTrigger.new()
		t.dialogue_id = "camp_site_" + sid
		t.speaker = "Cold fire ring"
		t.position = Vector3(0, 0.6, 0)
		ring.add_child(t)


func _build_camp(sid: String, c: Vector2, stage: int) -> void:
	if sid == "ember_camp":
		_join_ember(c, stage)
		return
	var fire := _take(outdoor._place("orc_campfire", c, 0.3, 1.0, "own_fire"))
	if fire == null:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.0
	cyl.height = 0.6
	cs.shape = cyl
	cs.position = Vector3(0, 0.3, 0)
	body.add_child(cs)
	fire.add_child(body)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.22)
	light.omni_range = 12.0
	light.light_energy = 2.4
	light.shadow_enabled = false
	light.position = Vector3(0, 1.2, 0)
	light.add_to_group("light_sources")   # nuotio näkyy pimeässä: hiipijä näkyy sen lähellä, ja se houkuttaa
	fire.add_child(light)
	fire_light = light
	var tw := light.create_tween().set_loops()
	tw.tween_property(light, "light_energy", 2.9, 0.23)
	tw.tween_property(light, "light_energy", 2.1, 0.31)
	outdoor._flames(fire)
	outdoor._smoke(fire, Vector3(0, 1.5, 0))
	var talk := DialogueTrigger.new()
	talk.dialogue_id = "own_fire"
	talk.speaker = "Your fire"
	talk.position = Vector3(0, 0.6, 0)
	fire.add_child(talk)
	var away := (c - Vector2(44, 44)).normalized() if c.distance_to(Vector2(44, 44)) > 1.0 else Vector2(1, 0)
	var side := Vector2(away.y, -away.x)
	# vaihe 0: makuualusta ja polttopuut
	_take(outdoor._place("hay_bale", c + away * 3.0 + side * 1.2, 0.4, 0.9, "own_bed"))
	_take(outdoor._place("firewood_stack", c - side * 2.8, 1.4, 0.9))
	if stage >= 1:   # asukkaat: teltat tulen ympärille
		_take(outdoor._ember_piece("common_dwelling_tent_a", c + away * 6.0 - side * 3.5, c, "own_tent"))
		_take(outdoor._ember_piece("common_dwelling_tent_b", c - away * 5.0 - side * 4.5, c, "own_tent"))
		_take(outdoor._place("wooden_bench", c + side * 2.6, PI / 2.0 + away.angle(), 1.0))
	if stage >= 2:   # työpiste
		_take(outdoor._place("wooden_crate", c + side * 5.5 - away * 1.0, 0.5, 1.0, "own_work"))
		_take(outdoor._place("wooden_barrel", c + side * 6.3 + away * 0.6, 0.0, 1.0))
		_take(outdoor._place("clay_pot", c + side * 4.8 + away * 1.4, 0.0, 1.0))
	_residents(fire.global_position, [c - side * 2.4 + away * 1.6, c + side * 2.2 - away * 2.0, c - away * 2.6 + side * 0.4])


## Liittyminen goblinien leiriin: ei omaa tulta, vaan pelaajan paikka leirin nuotion äärellä. Leirin tuli on yhteisön tuli
## (lepo, yöhyökkäys), ja vaiheet tuovat tavarat ja asukkaat sen ympärille vapaille paikoille (eivät telttojen päälle).
func _join_ember(c: Vector2, stage: int) -> void:
	fire_light = outdoor.ember_light
	if fire_light == null:
		return
	if not fire_light.is_in_group("light_sources"):
		fire_light.add_to_group("light_sources")
	var fire_pos := fire_light.global_position - Vector3(0, fire_light.position.y, 0)
	var away := (outdoor.ember_face - c).normalized() if outdoor.ember_face.distance_to(c) > 1.0 else Vector2(1, 0)   # leirin avoin puoli (sisäänkäynti)
	var side := Vector2(away.y, -away.x)
	_entrance = c + away * 15.0
	var talk := DialogueTrigger.new()
	talk.dialogue_id = "own_fire"
	talk.speaker = "The fire"
	add_child(talk)
	talk.global_position = fire_pos + Vector3(0, 0.6, 0)
	_take(outdoor._ember_piece("hay_bale", c + side * 4.5 + away * 2.5, c, "own_bed"))
	if stage >= 1:
		_take(outdoor._ember_piece("wooden_bench", c + side * 3.2 - away * 1.5, c, "own_bench"))
	if stage >= 2:
		_take(outdoor._ember_piece("wooden_crate", c + side * 6.5 - away * 0.5, c, "own_work"))
		_take(outdoor._ember_piece("wooden_barrel", c + side * 7.0 + away * 1.5, c, "own_work"))
	_residents(fire_pos, [c + side * 2.6 + away * 2.0, c + side * 2.2 - away * 2.6, c + away * 3.0 - side * 0.8])
	var watch := Community.decision(GameState.world, "watch")
	if watch == 1:   # vartiotuli leirin suulla: yöhyökkäys pienempi, mutta tuli näkyy kauas (data community.json pressure.watch_*)
		var wp := c + away * 9.0 + side * 2.5
		_take(outdoor._ember_piece("firewood_stack", wp, c, "own_watch"))
		var g: Variant = outdoor.ground_at(wp.x, wp.y)
		if g != null:
			var wl := OmniLight3D.new()
			wl.light_color = Color(1.0, 0.6, 0.25)
			wl.omni_range = 10.0
			wl.light_energy = 2.2
			wl.shadow_enabled = false
			add_child(wl)
			wl.global_position = (g as Vector3) + Vector3(0, 1.4, 0)
			wl.add_to_group("light_sources")
	elif watch == 2:   # pimeä leiri: tuli pidetään matalana
		fire_light.omni_range = 9.0


func _residents(fire_pos: Vector3, spots: Array) -> void:
	var i := 0
	var rdefs: Dictionary = Community.cfg().get("residents", {})
	for rid in Community.state(GameState.world).get("residents", {}):
		if not rdefs.has(rid) or i >= spots.size():
			continue
		var rd: Dictionary = rdefs[rid]
		var fig := _take(outdoor._ember_figure(str(rd.get("model", "")), spots[i], fire_pos, "own_resident", float(rd.get("scale", 0.62)), int(rd.get("tint", i))))
		if fig != null and _built_once and not _seen.has(rid) and _entrance != Vector2.INF:
			_walk_in(fig, spots[i], fire_pos)   # uusi asukas saapuu leiriin metsästä (ei ilmesty tulelle)
		_seen[rid] = true
		if fig != null:
			var t := DialogueTrigger.new()
			t.dialogue_id = str(rd["dialogue"])
			t.speaker = str(rd["name"])
			t.position = Vector3(0, 0.8, 0)
			fig.add_child(t)
			residents[rid] = fig
		i += 1


## Uusi asukas kävelee leirin suulta paikalleen (noin 1,3 m/s), katsoo kulkusuuntaan ja kääntyy lopuksi tulta kohti.
func _walk_in(fig: Node3D, spot: Vector2, fire_pos: Vector3) -> void:
	var g0: Variant = outdoor.ground_at(_entrance.x, _entrance.y)
	if g0 == null:
		return
	var end := fig.global_position
	fig.global_position = g0
	var dir := Vector3(spot.x - _entrance.x, 0, spot.y - _entrance.y)
	fig.rotation.y = atan2(dir.x, dir.z) + PI
	var ap := GoblinRig.anim_player(fig)
	if ap != null and ap.has_animation("Walk"):
		ap.play("Walk")
	var tw := fig.create_tween()   # sidottu hahmoon: leirin uudelleenrakennus vapauttaa hahmon ja tween loppuu sen mukana
	var dur := _entrance.distance_to(spot) / 1.3
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(fig):
			return
		var q := _entrance.lerp(spot, t)
		var g: Variant = outdoor.ground_at(q.x, q.y)
		fig.global_position = (g as Vector3) if g != null else end.lerp(end, t), 0.0, 1.0, dur)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(fig):
			return
		fig.global_position = end
		var fd := fire_pos - end
		fig.rotation.y = atan2(-fd.x, -fd.z)
		if ap != null and ap.has_animation("Idle"):
			ap.play("Idle"))


# --- Yöhyökkäys (V6): metsästyspaine houkuttaa petolauman leiriin kerran yössä -------------------------

var raiders: Array = []
var _raid_check := 0.0


func hour() -> void:
	var world: WorldState = GameState.world
	var pc: Dictionary = Community.cfg().get("pressure", {})
	if fire_light == null or world == null or not raiders.is_empty():
		return
	var st := Community.state(world)
	var h := Ecology.hour_of(world.play_seconds)
	var night := int(floor((Ecology.game_hours(world.play_seconds) + 8.0 + 4.0) / 24.0))   # yö 21-5 lasketaan samaksi yöksi
	if not Ecology.is_night(h) or float(st.get("pressure", 0.0)) < float(pc.get("raid_at", 1.0)) or int(st.get("raid_night", -1)) == night:
		return
	if raid(night) > 0:
		Events.message.emit(str(pc.get("raid_message", "")), "warn")


## Spawns the pack at the edge of the light, heading for the fire. Returns how many came.
func raid(night: int = 0) -> int:
	var pc: Dictionary = Community.cfg().get("pressure", {})
	var region := get_parent().get_parent() as Region
	if region == null or fire_light == null:
		return 0
	Community.state(GameState.world)["raid_night"] = night
	Quests.set_story(GameState.world, "raid_seen", 1.0)   # yöhyökkäyksen jälki: haavoittunut asukas (tehtävä mend_wounded)
	var fire := fire_light.global_position
	var count := int(pc.get("raid_count", 3)) - (int(pc.get("watch_fewer", 1)) if Community.decision(GameState.world, "watch") == 1 else 0)
	var from_dir := Vector2(1, 0).rotated(float(absi(hash(str(night) + str(GameState.world.world_seed))) % 628) / 100.0)
	for i in count:
		var off := from_dir * float(pc.get("raid_dist", 24.0)) + from_dir.orthogonal() * (float(i) - 1.0) * 2.5
		var at := region.floor_at(fire.x + off.x, fire.z + off.y)
		var goal := region.floor_at(fire.x + from_dir.x * 3.0, fire.z + from_dir.y * 3.0)
		if at.y == -INF or goal.y == -INF:
			continue
		var e := Enemy.new()
		e.monster_id = str(pc.get("raid_species", "gray_wolf"))
		e.region_id = region.id
		e.nest_pos = at
		e.route = [goal]
		e.set_presence("hunting", fire)
		e.position = at + Vector3(0, 0.1, 0)
		region.add_child(e)
		raiders.append(e)
	return raiders.size()


func _process(delta: float) -> void:
	if raiders.is_empty():
		return
	_raid_check += delta
	if _raid_check < 1.0:
		return
	_raid_check = 0.0
	for e in raiders.duplicate():
		if not is_instance_valid(e) or (e as Enemy).is_dead:
			raiders.erase(e)
	if raiders.is_empty():   # lauma kaatui: leiri seisoo
		var pc: Dictionary = Community.cfg().get("pressure", {})
		Community.add_influence(GameState.world, float(pc.get("defend_influence", 2)))
		Events.message.emit(str(pc.get("defend_message", "")), "highlight")
