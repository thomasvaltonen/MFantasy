extends SceneTree
## Golem-mallit (käyttäjän Meshy-FBX:t, kansio assets/meshy_work/Golems): vaihe 1 `-- textures` kopioi tekstuurit (1024 px) assets/generated/meshy/golem_<tunnus>_a.jpg,
## aja `--import`, vaihe 2 `-- scenes` (valinnainen toinen argumentti: tunnukset pilkuilla, esim. `-- scenes stone`) tallentaa staattiset kohtaukset golem_<tunnus>_static.scn riggausta (tools/assets/bake_autorig.gd) varten.
const SRC := "res://assets/meshy_work/Golems/"
const OUT := "res://assets/generated/meshy/"
const IDS := {"young": "Young_Golem.fbx", "earth": "Earth_Golem.fbx", "ice": "Ice_Golem.fbx", "shadow": "Shadow_Golem.fbx", "chief": "Chief_Golem.fbx", "stone": "Stone_Golem.glb"}   ## stone: 3.12.2026 (korvaa vanhan kivigolemin mallin)


func _init() -> void:
	var mode := OS.get_cmdline_user_args()[0]
	var only: Array = Array(OS.get_cmdline_user_args()[1].split(",")) if OS.get_cmdline_user_args().size() > 1 else IDS.keys()   ## valinnainen: vain nämä tunnukset
	for id in only:
		var inst := (load(SRC + IDS[id]) as PackedScene).instantiate() as Node3D
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s in m.mesh.get_surface_count():
				var path := OUT + "golem_%s_a.jpg" % id
				if mode == "textures":
					var old := m.mesh.surface_get_material(s) as StandardMaterial3D
					var tex: Texture2D = old.albedo_texture if old != null else null
					var img: Image = tex.get_image() if tex != null else Image.load_from_file(ProjectSettings.globalize_path(SRC + str(IDS[id]).get_basename() + ".png"))
					if img.is_compressed():
						img.decompress()
					img.convert(Image.FORMAT_RGB8)
					img.resize(1024, 1024, Image.INTERPOLATE_LANCZOS)
					img.save_jpg(ProjectSettings.globalize_path(path), 0.9)
				else:
					var mat := StandardMaterial3D.new()
					mat.albedo_texture = load(path)
					mat.roughness = 0.85
					mat.emission_enabled = true   # hehkuvat halkeamat ja kiteet: tekstuurin kirkkaat osat himmeästi
					mat.emission_texture = load(path)
					mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
					mat.emission = Color(1, 1, 1)
					mat.emission_energy_multiplier = 0.22
					m.mesh.surface_set_material(s, mat)
					m.set_surface_override_material(s, null)
		if mode == "scenes":
			var ps := PackedScene.new()
			ps.pack(inst)
			ResourceSaver.save(ps, OUT + "golem_%s_static.scn" % id)
		print(id, " ", mode, " ok")
		inst.free()
	quit()
