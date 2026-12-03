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


func setup(o: Outdoor, site_points: Dictionary) -> void:
	outdoor = o
	sites = site_points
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
		else:
			_cold_ring(str(sid), c, cur == "")
	_stranded(world, cur != "")
	outdoor._ember_taken.resize(taken)


## Kiinni jäänyt toinen ensiasukas (community.json stranded): näkyy, kun leiri on perustettu eikä hän ole vielä asukas.
func _stranded(world: WorldState, founded: bool) -> void:
	var sd: Dictionary = Community.cfg().get("stranded", {})
	if sd.is_empty() or not founded or Community.has_resident(world, str(sd["resident"])):
		return
	var at := Vector2(float(sd["pos"][0]), float(sd["pos"][1]))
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
	var fire_pos := fire.global_position
	var spots := [c - side * 2.4 + away * 1.6, c + side * 2.2 - away * 2.0, c - away * 2.6 + side * 0.4]
	var i := 0
	var rdefs: Dictionary = Community.cfg().get("residents", {})
	for rid in Community.state(GameState.world).get("residents", {}):
		if not rdefs.has(rid) or i >= spots.size():
			continue
		var rd: Dictionary = rdefs[rid]
		var fig := _take(outdoor._ember_figure(str(rd.get("model", "")), spots[i], fire_pos, "own_resident", float(rd.get("scale", 0.62)), int(rd.get("tint", i))))
		if fig != null:
			var t := DialogueTrigger.new()
			t.dialogue_id = str(rd["dialogue"])
			t.speaker = str(rd["name"])
			t.position = Vector3(0, 0.8, 0)
			fig.add_child(t)
			residents[rid] = fig
		i += 1
