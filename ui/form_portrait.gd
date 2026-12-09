class_name FormPortrait
extends RefCounted
## Muodon 3D-muotokuva käyttöliittymään (inventaario, evoluutioruutu). Ilman ikkunaa (testit) ruutu jää tyhjäksi.


## Palauttaa SubViewportContainerin, jossa muodon malli seisoo. `animated` = false piirtää kuvan kerran (pienet puun solmut).
static func make(run: RunState, form_id: String, size: Vector2, animated := true, distance := 2.2) -> SubViewportContainer:
	var svc := SubViewportContainer.new()
	svc.stretch = true
	svc.custom_minimum_size = size
	svc.size = size
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sv := SubViewport.new()
	sv.size = Vector2i(size)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(sv)
	if DisplayServer.get_name() == "headless" or not run.forms.has(form_id):
		return svc
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.7, 0.8)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 1.2
	sv.add_child(sun)
	var form: Dictionary = run.forms[form_id]
	var mid := str(form.get("model", ""))
	if mid != "" and DataDB.models.has(mid):
		# muodon oma malli samanlaisena kuin pelissä (ei goblin-rigin sävyä, hehkua tai osia)
		var em := EnemyModel.for_form(form)
		sv.add_child(em.root)
		em.root.rotation.y = PI + 0.35
		em.play("idle")
	else:
		var model := GoblinRig.create(Color.WHITE)
		sv.add_child(model)
		GoblinRig.apply_appearance(model, form["appearance"], Player.MODEL_SCALE)
		GoblinRig.set_posture(model, Posture.for_form(form_id), true)
		model.rotation.y = PI + 0.35
		var anim := GoblinRig.anim_player(model)
		if anim != null:
			anim.play("Idle")
	var cam := Camera3D.new()
	cam.fov = FOV
	sv.add_child(cam)
	cam.current = true
	# mallien koot eroavat toisistaan: kamera sovitetaan mallin todellisiin mittoihin, kun solmut ovat puussa
	sv.ready.connect(func() -> void:
		var tree := sv.get_tree()
		for _i in 3:
			await tree.process_frame
		if not is_instance_valid(sv):
			return
		_frame(sv, cam, distance)
		if not animated:
			for _i in 4:
				await tree.process_frame
			if is_instance_valid(sv):
				sv.render_target_update_mode = SubViewport.UPDATE_ONCE)
	return svc


const FOV := 34.0


## Kamera niin, että hahmo täyttää ruudun korkeuden; `distance` 2.0 jättää hieman tilaa, pienempi rajaa tiukemmin.
static func _frame(sv: SubViewport, cam: Camera3D, distance: float) -> void:
	var box := AABB()
	var first := true
	for n in sv.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	if first or box.size.y < 0.05:
		cam.look_at_from_position(Vector3(0, 0.64, distance), Vector3(0, 0.6, 0))
		return
	var tall := maxf(box.size.y, maxf(box.size.x, box.size.z) / maxf(float(sv.size.x) / maxf(sv.size.y, 1), 0.1) * 0.8)
	var d := tall * 0.5 / tan(deg_to_rad(FOV) * 0.5) * (distance / 2.0) * 1.18
	var mid := box.get_center()
	cam.look_at_from_position(mid + Vector3(0, tall * 0.06, d), mid)
