extends Node3D
## Kehittäjätyökalu: näyttää kaikki muodot rinnakkain (tai valitut).
## Käyttö: godot --path . debug/views/form_view.tscn -- <kuva> [kulma] [muoto,muoto,...]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var ang := deg_to_rad(float(args[1])) if args.size() > 1 else 0.0
	var ids: Array = (args[2] as String).split(",") if args.size() > 2 else DataDB.forms.keys()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.22, 0.22, 0.27)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.9, 0.95)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	fl.mesh = pm
	add_child(fl)
	var n := ids.size()
	for i in n:
		var rig := GoblinRig.create()
		add_child(rig)
		rig.position = Vector3((i - (n - 1) * 0.5) * 1.5, 0, 0)
		rig.rotation.y = ang
		GoblinRig.apply_appearance(rig, DataDB.forms[ids[i]]["appearance"], 0.62)
		GoblinRig.set_posture(rig, Posture.for_form(ids[i]) if args.size() < 5 else Posture.for_form(""), true)
		GoblinRig.attach_club(rig, Vector3(0, 90, 0))
		var apl := GoblinRig.anim_player(rig)
		apl.play("Idle")
		apl.seek(0.5, true)
		for _j in 3:
			apl.advance(0.05)
	var cam := Camera3D.new()
	add_child(cam)
	var dist: float = float(args[3]) if args.size() > 3 else float(n) * 0.9 + 2.0
	cam.position = Vector3(0, 0.9, -dist)
	cam.look_at(Vector3(0, 0.75, 0))
	for k in 10:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(out).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
