class_name CaveMapArt
extends ColorRect
## Luolan kartan kuva: aluemäärityksen salit, käytävät ja huoneet piirtää shaderi (ui/shaders/cave_map.gdshader), sävy kertoo korkeuden.
## Käytetään alueen kartassa ja yleiskartan pikkukuvissa. Kuvan voi asettaa mihin tahansa tilaan (`fit`), mittasuhteet säilyvät.

const MAX_ELL := 48
const MAX_SEG := 256
const MAX_BOX := 8
const MAX_PIT := 8
const MAX_SOL := 128   # 3.12.2026: r2 has 25 rooms (111 solids); must match sol[] in ui/shaders/cave_map.gdshader

var world_min := Vector2.ZERO
var world_size := Vector2.ONE
var scale_px := 1.0   # pikseliä metriä kohti
var _mat: ShaderMaterial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://ui/shaders/cave_map.gdshader") as Shader
	material = _mat


## Lukee muodot aluemäärityksestä (`def["cave"]`). Korkeusväli lasketaan muodoista.
func setup(def: Dictionary) -> void:
	var cave: Dictionary = def.get("cave", {})
	var b: Dictionary = cave.get("bounds", {})
	if b.is_empty():
		return
	var ell := PackedVector4Array()
	var ell_y := PackedFloat32Array()
	var seg_a := PackedVector4Array()
	var seg_b := PackedVector4Array()
	var boxes := PackedVector4Array()
	var box_y := PackedFloat32Array()
	var pits := PackedVector4Array()
	var sols := PackedVector4Array()
	var ymin := INF
	var ymax := -INF
	var lo := Vector2(INF, INF)   # kartan rajat muodoista (ei koko alueen laatikosta): kartta täyttää tilan
	var hi := Vector2(-INF, -INF)
	for h in cave.get("halls", []):
		if ell.size() < MAX_ELL:
			ell.append(Vector4(float(h["center"][0]), float(h["center"][2]), float(h["radii"][0]), float(h["radii"][2])))
			ell_y.append(float(h["center"][1]))
		ymin = minf(ymin, float(h["center"][1]))
		ymax = maxf(ymax, float(h["center"][1]))
		lo = lo.min(Vector2(float(h["center"][0]) - float(h["radii"][0]), float(h["center"][2]) - float(h["radii"][2])))
		hi = hi.max(Vector2(float(h["center"][0]) + float(h["radii"][0]), float(h["center"][2]) + float(h["radii"][2])))
	for t in cave.get("tubes", []):
		var pts: Array = t["points"]
		for i in range(pts.size() - 1):
			if seg_a.size() >= MAX_SEG:
				break
			var ra := float(t["radius"][i])
			var rb := float(t["radius"][i + 1])
			seg_a.append(Vector4(float(pts[i][0]), float(pts[i][2]), ra, float(pts[i][1])))
			seg_b.append(Vector4(float(pts[i + 1][0]), float(pts[i + 1][2]), rb, float(pts[i + 1][1])))
		for i in pts.size():
			var pr := float(t["radius"][i])
			ymin = minf(ymin, float(pts[i][1]))
			ymax = maxf(ymax, float(pts[i][1]))
			lo = lo.min(Vector2(float(pts[i][0]) - pr, float(pts[i][2]) - pr))
			hi = hi.max(Vector2(float(pts[i][0]) + pr, float(pts[i][2]) + pr))
	for r in cave.get("rooms", []):
		if boxes.size() < MAX_BOX:
			boxes.append(Vector4(float(r["center"][0]), float(r["center"][2]), float(r["half"][0]), float(r["half"][2])))
			box_y.append(float(r["center"][1]))
		ymin = minf(ymin, float(r["center"][1]))
		ymax = maxf(ymax, float(r["center"][1]))
		lo = lo.min(Vector2(float(r["center"][0]) - float(r["half"][0]), float(r["center"][2]) - float(r["half"][2])))
		hi = hi.max(Vector2(float(r["center"][0]) + float(r["half"][0]), float(r["center"][2]) + float(r["half"][2])))
	for p in cave.get("pits", []):
		if pits.size() < MAX_PIT:
			pits.append(Vector4(float(p["center"][0]), float(p["center"][2]), float(p["radii"][0]), float(p["radii"][2])))
	for s in cave.get("solids", []):
		if sols.size() < MAX_SOL:
			sols.append(Vector4(float(s["center"][0]), float(s["center"][2]), float(s["radii"][0]), float(s["radii"][2])))
	if ymin == INF:
		return
	world_min = lo - Vector2(5.0, 5.0)
	world_size = hi - lo + Vector2(10.0, 10.0)
	if ymax - ymin < 6.0:
		ymax = ymin + 6.0   # tasainen alue ei saa venyttää sävyjä kohinaksi
	_mat.set_shader_parameter("world_rect", Vector4(world_min.x, world_min.y, world_size.x, world_size.y))
	_mat.set_shader_parameter("y_min", ymin - 1.0)
	_mat.set_shader_parameter("y_max", ymax + 1.0)
	_mat.set_shader_parameter("n_ell", ell.size())
	_mat.set_shader_parameter("n_seg", seg_a.size())
	_mat.set_shader_parameter("n_box", boxes.size())
	_mat.set_shader_parameter("n_pit", pits.size())
	_mat.set_shader_parameter("n_sol", sols.size())
	_mat.set_shader_parameter("ell", _pad4(ell, MAX_ELL))
	_mat.set_shader_parameter("ell_y", _padf(ell_y, MAX_ELL))
	_mat.set_shader_parameter("seg_a", _pad4(seg_a, MAX_SEG))
	_mat.set_shader_parameter("seg_b", _pad4(seg_b, MAX_SEG))
	_mat.set_shader_parameter("box", _pad4(boxes, MAX_BOX))
	_mat.set_shader_parameter("box_y", _padf(box_y, MAX_BOX))
	_mat.set_shader_parameter("pit", _pad4(pits, MAX_PIT))
	_mat.set_shader_parameter("sol", _pad4(sols, MAX_SOL))


## Piirto vain tutkitulla alueella (Exploration); ilman tätä kutsua koko alue piirtyy.
func set_explored(region_id: String) -> void:
	_mat.set_shader_parameter("use_explore", true)
	_mat.set_shader_parameter("explore_tex", Exploration.texture(region_id))
	_mat.set_shader_parameter("explore_rect", Exploration.rect(region_id))


static func _pad4(a: PackedVector4Array, n: int) -> PackedVector4Array:
	var out := a.duplicate()
	out.resize(n)
	return out


static func _padf(a: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var out := a.duplicate()
	out.resize(n)
	return out


## Asettaa kuvan keskelle annettua tilaa (alkaen `origin`), mittasuhteet säilyvät; marginaali pikseleinä.
func fit(avail: Vector2, margin := 0.0, origin := Vector2.ZERO) -> void:
	var inner := avail - Vector2(margin, margin) * 2.0
	scale_px = maxf(minf(inner.x / maxf(world_size.x, 0.01), inner.y / maxf(world_size.y, 0.01)), 0.01)
	size = world_size * scale_px
	position = origin + (avail - size) * 0.5
	_mat.set_shader_parameter("m_per_px", 1.0 / scale_px)


## Maailman (x, z) -> paikka kuvan emon koordinaateissa.
func world_to_local(p: Vector2) -> Vector2:
	return position + (p - world_min) * scale_px
