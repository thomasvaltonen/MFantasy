class_name CityBanner
extends RefCounted
## A tattered dwarf banner: a stone rod with a cloth hanging from it, its lower edge torn. Origin = middle of the rod,
## the cloth hangs down and faces local +Z.

const CLOTH := Color(0.27, 0.075, 0.06)
const TRIM := Color(0.55, 0.40, 0.17)
const COLS := 36
const ROWS := 72


static func make(width: float, drop: float, seed_value: int) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# how far down each strip of cloth still reaches (share of the drop): torn in tongues, not row by row
	var reach: Array[float] = []
	var run := rng.randf_range(0.7, 1.0)
	for i in COLS:
		if i % 6 == 0:
			run = rng.randf_range(0.62, 1.0)
		reach.append(clampf(run + rng.randf_range(-0.07, 0.07), 0.5, 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for c in COLS:
		for r in ROWS:
			var v := (r + 0.5) / ROWS
			if v > reach[c]:
				continue
			var u := (c + 0.5) / COLS - 0.5
			var tone := CLOTH * rng.randf_range(0.88, 1.08)
			var diamond := absf(u) / 0.32 + absf(v - 0.36) / 0.19
			if (diamond > 0.62 and diamond <= 1.0) or diamond < 0.22 or absf(u) > 0.39 or (v > 0.06 and v < 0.11):
				tone = TRIM * rng.randf_range(0.8, 1.05)
			tone.a = 1.0
			var corners: Array[Vector3] = []
			for k in [[0, 0], [1, 0], [1, 1], [0, 1]]:
				var x := (float(c + k[0]) / COLS - 0.5) * width
				var y := -float(r + k[1]) / ROWS * drop
				corners.append(Vector3(x, y, sin(x * 5.0 + seed_value) * 0.05 * (-y / drop + 0.25)))
			for i in [0, 1, 2, 0, 2, 3]:
				st.set_color(tone)
				st.add_vertex(corners[i])
	st.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.vertex_color_is_srgb = true
	cloth.roughness = 1.0
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = cloth
	var rod := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(width + 0.35, 0.14, 0.14)
	rod.mesh = bar
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.3, 0.26, 0.21)
	stone.roughness = 0.9
	rod.material_override = stone
	mi.add_child(rod)
	return mi
