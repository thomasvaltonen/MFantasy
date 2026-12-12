extends SceneTree
## Käyttäjän epäkuollut nekromantti (Feyloom Skeleton Necromancer, Unity-paketti `assets/_source/Meshy_AI/Characters/Undead_necromancer`; purettu
## kansioon assets/meshy_work/Necromancer, tekstuurit pienennetty 4096 -> 1024 px PNG:ksi). Luuranko on Unrealin mannekiini (samat luunimet kuin UAL),
## joten UAL-animaatiot toimivat sellaisinaan (`"ual": true`). Tallentaa materiaalit ja käteen kiinnitetyn sauvan kohtaukseen assets/generated/necromancer.scn.
## Käyttö: tools\godot.cmd --headless --path . -s tools/assets/prep_necromancer.gd   (aja --import ensin)
const SRC := "res://assets/meshy_work/Necromancer/"
const OUT := "res://assets/generated/necromancer/"
## sauvan ote: kuinka paljon sauvan keskikohta on käden alapuolella (m, negatiivinen = yläpuolella; sauva 1,95 m, keskipiste origossa): alapää lähes lattiassa lepoanimaatiossa; tarkistettu kuvista (debug/views/enemy_view.tscn)
const GRIP_DROP := -0.12
## oikean käden asento luurangon tilassa lepoanimaation (Spell_Simple_Idle) hetkellä 0,5 s; mitattu: HAND_PROBE=hand_r debug/views/enemy_view.tscn
const IDLE_HAND := Quaternion(-0.305228, 0.163396, 0.705802, 0.618046)


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for f in ["T_Skeleton_Necromancer_Base_color", "T_Skeleton_Necromancer_Normal_OpenGL", "T_Skeleton_Necromancer_Staff_Base_color", "T_Skeleton_Necromancer__Staff_Normal_OpenGL"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SRC + f + ".png"), ProjectSettings.globalize_path(OUT + f + ".png"))
	print("textures copied: run --import, then this script again with -- scene")
	if OS.get_cmdline_user_args().is_empty() or OS.get_cmdline_user_args()[0] != "scene":
		quit()
		return
	var inst := (load(SRC + "SKM_Skeleton_Necromancer.fbx") as PackedScene).instantiate() as Node3D
	var body := _mat("T_Skeleton_Necromancer_Base_color", "T_Skeleton_Necromancer_Normal_OpenGL")
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			m.mesh.surface_set_material(s, body)
			m.set_surface_override_material(s, null)
	for ap in inst.find_children("*", "AnimationPlayer", true, false):
		ap.get_parent().remove_child(ap)
		ap.free()
	var sk := inst.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var staff := (load(SRC + "SM_Staff.fbx") as PackedScene).instantiate() as Node3D
	var smat := _mat("T_Skeleton_Necromancer_Staff_Base_color", "T_Skeleton_Necromancer__Staff_Normal_OpenGL")
	for mi in staff.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for s in m.mesh.get_surface_count():
			m.mesh.surface_set_material(s, smat)
			m.set_surface_override_material(s, null)
	var ba := BoneAttachment3D.new()
	ba.name = "StaffHand"
	ba.bone_name = "hand_r"
	sk.add_child(ba)
	ba.add_child(staff)
	staff.name = "Staff"
	# sauva pystyyn lepoanimaatiossa: sauvan Y-akseli ylös, ote sauvan yläpuoliskolla (GRIP_DROP alaspäin keskeltä)
	var hand := Basis(IDLE_HAND)
	staff.basis = hand.inverse()
	staff.position = hand.inverse() * Vector3(0.0, -GRIP_DROP, 0.0)
	_own(inst, inst)
	var ps := PackedScene.new()
	ps.pack(inst)
	ResourceSaver.save(ps, OUT + "necromancer.scn")
	print("necromancer scene ok")
	quit()


func _mat(albedo: String, normal: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(OUT + albedo + ".png")
	mat.normal_enabled = true
	mat.normal_texture = load(OUT + normal + ".png")
	mat.roughness = 0.85
	return mat


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		c.scene_file_path = ""
		_own(c, owner_node)
