extends Node
## Kehittäjätyökalu: muotojen ikonit evoluutiopuuhun (pää ja hartiat, läpinäkyvä tausta) -> assets/ui/form_icons/<muoto>.png.
## Käyttö (ikkunallinen, piirtää): godot --path . debug/shots/bake_form_icons.tscn [-- muoto1,muoto2]. Aja uudestaan, kun muodon malli muuttuu.

const OUT := "res://assets/ui/form_icons/"
const SIZE := 256
const BUST := 0.5   ## ilman pään luuta: kuinka suuri osa mallin korkeudesta (ylhäältä) näkyy ikonissa
const HEAD_SPAN := 1.7   ## rajauksen korkeus pään luun ja päälaen välin kerrannaisena (pää ja hartiat)


func _ready() -> void:
	GameState.autosave_enabled = false
	GameState.saving_enabled = false
	GameState.new_world(7)
	var run: RunState = GameState.run
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var a := OS.get_cmdline_user_args()
	var ids: Array = Array(a[0].split(",")) if a.size() > 0 else run.forms.keys()
	for fid in ids:
		var svc := FormPortrait.make(run, str(fid), Vector2(SIZE, SIZE), true, 2.0)
		add_child(svc)
		var sv := svc.get_child(0) as SubViewport
		for _i in 12:
			await get_tree().process_frame
		var cam := sv.get_camera_3d()
		var box := _bounds(sv)
		if cam != null and box.size.y > 0.05:
			var top := box.end.y
			var h := box.size.y * BUST
			var head := _head_y(sv)
			if head > box.position.y and head < top:
				h = clampf((top - head) * HEAD_SPAN, box.size.y * 0.25, box.size.y * 0.7)   # pään koko vaihtelee muodoittain: rajaus pään luusta
			var target := Vector3(box.get_center().x, top + h * 0.04 - h * 0.5, box.get_center().z)
			var d := h * 0.5 / tan(deg_to_rad(cam.fov) * 0.5) * 1.3
			cam.look_at_from_position(target + Vector3(0, h * 0.08, d), target)
		for _i in 6:
			await get_tree().process_frame
		var img := sv.get_texture().get_image()
		img.save_png(OUT + str(fid) + ".png")
		print("ICON ", fid)
		svc.queue_free()
		await get_tree().process_frame
	get_tree().quit()


## Pään luun korkeus (maailmassa) tai -INF.
func _head_y(sv: SubViewport) -> float:
	for n in sv.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).to_lower().contains("head") and not sk.get_bone_name(i).to_lower().contains("end"):
				return (sk.global_transform * sk.get_bone_global_pose(i)).origin.y
	return -INF


func _bounds(sv: SubViewport) -> AABB:
	var box := AABB()
	var first := true
	for n in sv.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
