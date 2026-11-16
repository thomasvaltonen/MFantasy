extends Node3D
## Kehittäjätyökalu: hahmo kaikki varusteet päällä kolmesta kulmasta. Käyttö: godot --path . debug/gear_view.tscn -- <kuva>
func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.25, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 0.95)
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 150, 0)
	add_child(sun)
	var sets := [
		{"head": "helm_crest", "body": "plate_scale", "hands": "gauntlet_iron", "feet": "boots_runner", "charm": "charm_heart"},
		{"head": "helm_night", "body": "cloak_dusk", "hands": "claw_wraps", "feet": "boots_soft", "charm": "charm_tooth"},
		{"head": "helm_bone", "body": "hide_scrap", "hands": "club_knob", "feet": "boots_soft", "charm": "charm_spark"}]
	var i := 0
	for angle in [180.0, 90.0, 0.0]:
		for s in sets:
			var m := GoblinRig.create(Color.WHITE)
			add_child(m)
			m.position = Vector3(float(i % 3) * 1.1 - 1.1, 0, -float(i / 3) * 0.0)
			m.rotation_degrees.y = angle
			GoblinRig.set_posture(m, Posture.for_form(""), true)
			GoblinRig.apply_equipment(m, s)
			var ap := GoblinRig.anim_player(m)
			ap.play("Idle")
			ap.seek(0.5, true)
			i += 1
			break
	# erillinen rivi: 3 kulmaa samalle varustesetille
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.6, 4.2), Vector3(0, 0.5, 0))
	cam.current = true
	for _k in 10:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
