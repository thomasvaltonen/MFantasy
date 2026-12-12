extends Node3D
## Kehittäjätyökalu: piirtää luun paikallisten akselien suunnat (X punainen, Y vihreä, Z sininen).
## Käyttö: godot --path . debug/probes/bone_axes.tscn -- <kuva> <luu,luu,...> [kulma_astetta]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var bones := (args[1] as String).split(",")
	var ang := deg_to_rad(float(args[2])) if args.size() > 2 else 0.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.2, 0.25)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var rig := GoblinRig.create()
	add_child(rig)
	var apl := GoblinRig.anim_player(rig)
	apl.play("Idle")
	apl.seek(0.0, true)
	apl.pause()
	var sk := GoblinRig.skeleton(rig)
	for b in bones:
		var ba := BoneAttachment3D.new()
		ba.bone_name = b
		sk.add_child(ba)
		for axis in [["X", Vector3.RIGHT, Color(1, 0.1, 0.1)], ["Y", Vector3.UP, Color(0.1, 1, 0.1)], ["Z", Vector3.BACK, Color(0.2, 0.4, 1)]]:
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.1, 0.1, 0.1)
			m.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = axis[2]
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.material_override = mat
			m.scale = Vector3.ONE * 0.01
			m.position = (axis[1] as Vector3) * 0.004 * (1.0 if axis[0] != "Y" else 1.0)
			ba.add_child(m)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(sin(ang) * 3.0, 1.3, -cos(ang) * 3.0)
	cam.look_at(Vector3(0, 1.1, 0))
	for k in 8:
		await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(str(out).get_base_dir())   # output folders under debug/output are created on demand
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit()
