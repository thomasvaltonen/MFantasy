class_name HoodMesh
extends Node3D
## Näkyvä huppu: seuraa hahmon pääluuta. Kangaskupu, jossa on kasvojen aukko, ja niskan yli laskeva liepe.

var player: Player
var _sk: Skeleton3D
var _bone := -1
var _mesh: MeshInstance3D


func _ready() -> void:
	top_level = true
	_mesh = MeshInstance3D.new()
	_mesh.mesh = _build()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.34, 0.23, 0.14)
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = Color(0.34, 0.23, 0.14)
	m.emission_energy_multiplier = 0.12
	_mesh.material_override = m
	add_child(_mesh)


## Yksikkösäteinen huppu: kupu (etupuoli +Z auki), taakse venyvä kärki ja hartioiden yli laskeutuva viitta.
static func _build() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 18
	var quad := func(rows: int, pt: Callable) -> void:
		for i in rows:
			for j in seg:
				var q := [pt.call(i, j), pt.call(i + 1, j), pt.call(i + 1, j + 1), pt.call(i, j + 1)]
				for k in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(q[k])
	# kupu: kärki vedetään taakse
	quad.call(8, func(i: int, j: int) -> Vector3:
		var lat := lerpf(PI * 0.5, -PI * 0.28, float(i) / 8.0)
		var lon := lerpf(0.75, TAU - 0.75, float(j) / seg)
		var p := Vector3(sin(lon) * cos(lat) * 0.92, sin(lat) * 1.05, cos(lon) * cos(lat))
		if p.z < 0.0:
			p.z *= 1.0 + 0.55 * maxf(0.0, p.y + 0.2)
		return p)
	# viitta: kapea kauluksesta, levenee hartioille ja selkään, edestä auki
	quad.call(5, func(i: int, j: int) -> Vector3:
		var t := float(i) / 5.0
		var lon := lerpf(0.65, TAU - 0.65, float(j) / seg)
		var w := lerpf(0.75, 2.0, sqrt(t))
		var back := maxf(0.0, -cos(lon))
		# viitta pidetään selkäpuolella (kupu on siirretty eteen), jotta selkä ja olat jäävät sen alle
		return Vector3(sin(lon) * w, -0.62 - t * (0.9 + 1.0 * back), cos(lon) * w * 0.95 - 0.55))
	st.generate_normals()
	return st.commit()


func _find_head() -> void:
	_sk = null
	_bone = -1
	for n in player.find_children("*", "Skeleton3D", true, false):
		var s := n as Skeleton3D
		if not s.is_visible_in_tree():
			continue
		for name in ["Head", "mixamorig_Head", "mixamorig:Head", "head"]:
			var b := s.find_bone(name)
			if b >= 0:
				_sk = s
				_bone = b
				return


func _process(_delta: float) -> void:
	if player == null or not visible:
		return
	if _sk == null or not is_instance_valid(_sk) or not _sk.is_visible_in_tree():
		_find_head()
	var h := player.body_height()
	var at := player.global_position + Vector3(0, h * 0.85, 0)
	if _sk != null:
		at = _sk.global_transform * _sk.get_bone_global_pose(_bone).origin + Vector3(0, h * 0.06, 0)
	global_position = at + player.forward() * h * 0.075   # goblinin pää työntyy pääluun etupuolelle
	rotation.y = player.facing + PI   # aukko hahmon katsesuuntaan
	scale = Vector3.ONE * h * 0.145
