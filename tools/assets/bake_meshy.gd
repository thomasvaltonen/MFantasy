extends SceneTree
## Meshy-humanoidien käsittely (Mixamo-luurankoiset FBX:t): pienennetyt tekstuurit, animaatiot erilliseen kirjastoon, kevyt .scn ilman animaatioita.
## Vaihe 1: `tools\godot.cmd --headless --path . -s tools/assets/bake_meshy.gd -- textures`  -> assets/generated/meshy/<tunnus> (hämähäkit: assets/creatures/spider/meshy/)_a.jpg ja _n.jpg + animaatiokirjasto
## (aja sen jälkeen `--import`)  Vaihe 2: `... -- scenes` -> assets/generated/meshy/<tunnus> (hämähäkit: assets/creatures/spider/meshy/).scn (materiaalit viittaavat vaiheen 1 kuviin).
## Lähteet: assets/meshy_work/Meshy_AI/<kansio>/*.fbx (paikallinen varasto, ei gitissä).

const SRC := "res://assets/meshy_work/Meshy_AI/"
const OUT := "res://assets/generated/meshy/"
const SPIDER_OUT := "res://assets/creatures/spider/meshy/"


## Spider models live under assets/creatures/spider/; others stay in OUT.
func _out(id: String) -> String:
	return SPIDER_OUT if id.begins_with("spider_") else OUT
const TEX_SIZE := 1024
## tunnus -> lähdekansio (laji, haara, taso nimessä)
const MODELS := {
	"goblin_magic_1": "Goblin_Magic_1", "goblin_magic_2": "Goblin_Magic_2",
	"goblin_shadow_1": "Goblin_Shadow_1", "goblin_shadow_2": "Goblin_Shadow_2",
	"goblin_strength_1": "Goblin_Strenght_1", "goblin_strength_2": "Goblin_Strenght_2", "goblin_strength_3": "Goblin_Strenght_3",
	"goblin_baby": "Goblin_Baby",
	"lizard_1": "Reptile_lizard_man_1", "lizard_2": "Reptile_lizard_man_2", "lizard_3": "Reptile_lizard_man_3",
}
## Hämähäkit (GLB, oma luuranko; animaatiot tehdään ajonaikaisesti SpiderGait:lla)
const SPIDERS := {
	"spider_basic_0": "Spider_basic_0.glb", "spider_basic_1": "Spider_basic_1.glb", "spider_basic_2": "Spider_basic_2.glb", "spider_basic_3": "Spider_basic_3.glb",
	"spider_magic_1": "Spider_magic_1.glb", "spider_magic_2": "Spider_magic_2.glb",
}
const LOOPED := ["Idle", "Walking", "Running", "Combat_Stance", "Stance", "Breathe", "Gorilla_walk", "Swim_Forward", "Swim_Idle", "Crouch_Walk", "Goblin_is_alert", "Wary", "sleep", "Alert"]


var only := ""


func _init() -> void:
	var mode := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	only = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""   # toinen argumentti: käsittele vain tämä malli (kirjasto täydentyy, olemassa olevat animaatiot säilyvät)
	if mode == "textures":
		_textures()
	elif mode == "scenes":
		_scenes()
	quit()


func _fbx(folder: String) -> String:
	for f in DirAccess.get_files_at(SRC + folder):
		if f.ends_with(".fbx"):
			return SRC + folder + "/" + f
	return ""


func _load(id: String) -> Node3D:
	if SPIDERS.has(id):
		return (load(SRC + SPIDERS[id]) as PackedScene).instantiate() as Node3D
	return (load(_fbx(MODELS[id])) as PackedScene).instantiate() as Node3D


func _all_ids() -> Array:
	if only != "":
		return [only]
	return MODELS.keys() + SPIDERS.keys()


func _textures() -> void:
	var lib := AnimationLibrary.new()
	if only != "" and ResourceLoader.exists(OUT + "mixamo_anims.res"):
		lib = load(OUT + "mixamo_anims.res") as AnimationLibrary
	for id in _all_ids():
		var inst := _load(id)
		var done := {}
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s in m.mesh.get_surface_count():
				var mat := m.mesh.surface_get_material(s) as StandardMaterial3D
				if mat == null:
					continue
				for pair in [["a", mat.albedo_texture], ["n", mat.normal_texture], ["e", mat.emission_texture if mat.emission_enabled else null]]:
					var tex: Texture2D = pair[1]
					if tex == null or done.has(pair[0]):
						continue
					var img := tex.get_image()
					if img.is_compressed():
						img.decompress()
					img.convert(Image.FORMAT_RGB8)
					var sz := TEX_SIZE if pair[0] != "e" else TEX_SIZE / 2
					img.resize(sz, sz, Image.INTERPOLATE_LANCZOS)
					img.save_jpg(ProjectSettings.globalize_path(_out(id) + "%s_%s.jpg" % [id, pair[0]]), 0.9)
					done[pair[0]] = true
		print(id, ": tekstuurit ", done.keys())
		# animaatiot: kirjasto kerää kaikki nimet (ensimmäinen löytö voittaa); raitojen polku muodossa "S:<luu>"
		var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
		if ap != null and sk != null and sk.find_bone("mixamorig_Hips") >= 0:
			var hips := sk.get_bone_global_rest(sk.find_bone("mixamorig_Hips")).origin.y
			for n in ap.get_animation_list():
				if lib.has_animation(n):
					continue
				var a := ap.get_animation(n).duplicate() as Animation
				for ti in a.get_track_count():
					var bone := String(a.track_get_path(ti)).get_slice(":", 1)
					a.track_set_path(ti, NodePath("S:" + bone))
					if bone == "mixamorig_Hips" and a.track_get_type(ti) == Animation.TYPE_POSITION_3D:
						_remove_drift(a, ti)
				a.loop_mode = Animation.LOOP_LINEAR if _is_loop(n) else Animation.LOOP_NONE
				a.set_meta("hips_y", hips)
				lib.add_animation(n, a)
		inst.free()
	ResourceSaver.save(lib, OUT + "mixamo_anims.res")
	print("animaatioita: ", lib.get_animation_list().size(), " ", lib.get_animation_list())


func _is_loop(n: String) -> bool:
	for w in LOOPED:
		if n.contains(w):
			return true
	return false


## Vaakasuuntainen eteneminen pois lantion raidalta (hahmo liikkuu pelin logiikalla): jäljelle jää pystysuuntainen liike ja pieni heilunta.
static func _remove_drift(a: Animation, ti: int) -> void:
	var n := a.track_get_key_count(ti)
	if n == 0:
		return
	var mean := Vector2.ZERO
	for k in n:
		var v: Vector3 = a.track_get_key_value(ti, k)
		mean += Vector2(v.x, v.z)
	mean /= float(n)
	for k in n:
		var v: Vector3 = a.track_get_key_value(ti, k)
		a.track_set_key_value(ti, k, Vector3(v.x - mean.x, v.y, v.z - mean.y))


func _scenes() -> void:
	for id in _all_ids():
		var inst := _load(id)
		for ap in inst.find_children("*", "AnimationPlayer", true, false):
			ap.get_parent().remove_child(ap)
			ap.free()
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for s in m.mesh.get_surface_count():
				var old := m.mesh.surface_get_material(s) as StandardMaterial3D
				var mat := StandardMaterial3D.new()
				var ta := _out(id) + "%s_a.jpg" % id
				var tn := _out(id) + "%s_n.jpg" % id
				if ResourceLoader.exists(ta):
					mat.albedo_texture = load(ta)
				if ResourceLoader.exists(tn):
					mat.normal_enabled = true
					mat.normal_texture = load(tn)
				var te := _out(id) + "%s_e.jpg" % id
				if ResourceLoader.exists(te) and old != null and old.emission_enabled:
					mat.emission_enabled = true
					mat.emission_texture = load(te)
					mat.emission_energy_multiplier = old.emission_energy_multiplier
				mat.roughness = 0.8
				mat.metallic = 0.0
				if old != null:
					mat.cull_mode = old.cull_mode
				m.mesh.surface_set_material(s, mat)
				m.set_surface_override_material(s, null)
		var ps := PackedScene.new()
		ps.pack(inst)
		ResourceSaver.save(ps, _out(id) + id + ".scn")
		print(id, ": tallennettu")
		inst.free()
