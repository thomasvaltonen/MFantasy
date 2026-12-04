class_name Inn
extends Node3D
## Kylän sisätila (V3): Medieval Village -kitin paloista koottu rakennus, jonne pääsee sisään. Paikallinen koordinaatisto: leveys x (W),
## syvyys z (D), ovi etuseinän keskellä (+z, kylän keskustaan päin). Sisällä tiski ja isäntä, takka, pöydät ja vuode (lepo dialogin kautta).
## Seinillä laatikkotörmäys; oviaukko jää auki, jotta navigointiverkko ja asukkaat kulkevat sisään.

const VILLAGE := "res://assets/village/"
const W := 6.0
const D := 8.0
const WALL_H := 3.12
const DOOR_HALF := 0.85    ## törmäysaukon puolileveys: navigoinnin agentin säde 0,5 m vaatii yli 1,5 m aukon (kuva-aukko noin 1,2 m)

var keeper_spot := Vector3.ZERO      ## isännän paikka tiskin takana (paikallinen)
var inside_spots: Array = []         ## asukkaiden iltapaikat [paikallinen paikka, katseen kohde, animaatio]
var door_local := Vector3(0, 0, D * 0.5 + 1.2)
var hearth_light: OmniLight3D


func _piece(n: String) -> Node3D:
	return (load(VILLAGE + n + ".gltf") as PackedScene).instantiate() as Node3D


## Kitin tekstuuri kolmitasoprojektiolla (laatikot ja päädyt samaa pintaa kuin palat).
func _tex_mat(tex: String, tint: Color, scale: float = 0.5) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 1.0
	if tex != "" and ResourceLoader.exists(VILLAGE + tex):
		mat.albedo_texture = load(VILLAGE + tex)
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * scale
	return mat


func _box(size: Vector3, at: Vector3, color: Color, collide: bool = true, tex: String = "") -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	var mat := _tex_mat(tex, color.lightened(0.6) if tex != "" else color)
	m.material_override = mat
	m.position = at
	add_child(m)
	if collide:
		_collider(size, at)
	return m


func _collider(size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.position = at
	add_child(body)


func _ready() -> void:
	add_to_group("inns")
	_shell()
	_interior()


func _shell() -> void:
	# perusta: kivinen sokkeli peittää rinteen raon; yläpinta on lattian törmäys
	_box(Vector3(W + 0.5, 1.6, D + 0.5), Vector3(0, -0.78, 0), Color(0.5, 0.48, 0.46), true, "T_RockTrim_BaseColor.png")
	_box(Vector3(1.6, 0.25, 1.0), Vector3(0, -0.1, D * 0.5 + 0.7), Color(0.55, 0.5, 0.46), true, "T_RockTrim_BaseColor.png")   # kynnyskivi
	for ix in int(W / 2.0):
		for iz in int(D / 2.0):
			var f := _piece("Floor_WoodDark")
			f.position = Vector3(-W * 0.5 + 1.0 + ix * 2.0, 0.03, -D * 0.5 + 1.0 + iz * 2.0)
			add_child(f)
	# seinät: ulkopinta ulospäin (mallin +z), paksuus jää sisäpuolelle
	var sides := [
		{"o": Vector3(0, 0, D * 0.5), "ry": 0.0, "dx": Vector3(1, 0, 0), "n": int(W / 2.0), "front": true},
		{"o": Vector3(0, 0, -D * 0.5), "ry": PI, "dx": Vector3(1, 0, 0), "n": int(W / 2.0), "front": false},
		{"o": Vector3(W * 0.5, 0, 0), "ry": PI * 0.5, "dx": Vector3(0, 0, 1), "n": int(D / 2.0), "front": false},
		{"o": Vector3(-W * 0.5, 0, 0), "ry": -PI * 0.5, "dx": Vector3(0, 0, 1), "n": int(D / 2.0), "front": false},
	]
	for s in sides:
		var cnt: int = s["n"]
		for i in cnt:
			var off := (float(i) - (cnt - 1) * 0.5) * 2.0
			var at: Vector3 = (s["o"] as Vector3) + (s["dx"] as Vector3) * off
			var door := bool(s["front"]) and i == int(cnt / 2)
			var piece := "Wall_Plaster_Door_Flat" if door else ("Wall_Plaster_Window_Wide_Round" if i % 2 == 0 and cnt > 3 else "Wall_Plaster_Straight")
			var wall := _piece(piece)
			wall.position = at
			wall.rotation.y = float(s["ry"])
			add_child(wall)
			var inward := -(Vector3(sin(float(s["ry"])), 0, cos(float(s["ry"]))))
			var thick := 0.4
			var c := at + inward * 0.1
			var along: Vector3 = s["dx"]
			var full := Vector3(absf(along.x) * 2.0 + absf(inward.x) * thick, WALL_H, absf(along.z) * 2.0 + absf(inward.z) * thick)
			if door:
				var side_w := 1.0 - DOOR_HALF
				for sg in [-1.0, 1.0]:
					var sz := Vector3(absf(along.x) * side_w + absf(inward.x) * thick, WALL_H, absf(along.z) * side_w + absf(inward.z) * thick)
					_collider(sz, c + along * sg * (DOOR_HALF + side_w * 0.5) + Vector3(0, WALL_H * 0.5, 0))
				_collider(Vector3(2.0 * DOOR_HALF, 0.8, thick), c + Vector3(0, WALL_H - 0.4, 0))   # kamanan yläpuoli
			else:
				_collider(full, c + Vector3(0, WALL_H * 0.5, 0))
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			var k := _piece("Corner_Exterior_Wood")
			k.position = Vector3(cx * W * 0.5, 0, cz * D * 0.5)
			add_child(k)
	var roof := _piece("Roof_RoundTiles_6x8")
	roof.position = Vector3(0, WALL_H, 0)
	add_child(roof)
	_gables()
	_collider(Vector3(W, 0.3, D), Vector3(0, WALL_H + 0.15, 0))   # katto: kamera ei nouse katon läpi
	var ch := _piece("Prop_Chimney")
	ch.position = Vector3(2.3, WALL_H + 4.89 - 1.376 * 2.3 - 0.35, -D * 0.5 + 1.2)   # jalka katon pinnan alla, ei sisätilaan
	add_child(ch)


## Päätykolmiot etu- ja takaseinän päälle (katon kappale on päädystä avoin): laastipinta molemmin puolin, harja katon sisäpinnan alla.
func _gables() -> void:
	var apex := 4.55
	var half := apex / 1.376   # katon lappeen kaltevuus (Roof_RoundTiles_6x8: 5,67 m nousu 4,12 m matkalla)
	var mat := _tex_mat("T_Plaster_BaseColor.png", Color(0.95, 0.9, 0.82), 0.5)
	for sz in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for face in [-1.0, 1.0]:   # kaksi pintaa omin normaalein (sisä- ja ulkopuoli valaistaan oikein)
			var z: float = sz * (D * 0.5 - 0.12) + face * sz * 0.03
			var a := Vector3(-half, WALL_H - 0.05, z)
			var b := Vector3(half, WALL_H - 0.05, z)
			var c := Vector3(0, WALL_H + apex, z)
			st.set_normal(Vector3(0, 0, sz * face))
			if sz * face > 0.0:
				st.add_vertex(a)
				st.add_vertex(c)
				st.add_vertex(b)
			else:
				st.add_vertex(a)
				st.add_vertex(b)
				st.add_vertex(c)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		m.material_override = mat
		add_child(m)
		var beam := _box(Vector3(W + 0.2, 0.22, 0.26), Vector3(0, WALL_H + 0.05, sz * (D * 0.5 - 0.05)), Color(0.32, 0.22, 0.14), false)   # päädyn alapalkki
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _interior() -> void:
	var wood := Color(0.52, 0.36, 0.23)
	var dark := Color(0.38, 0.26, 0.17)
	# tiski takaseinän edessä vasemmalla; isäntä sen takana
	_box(Vector3(2.6, 1.05, 0.6), Vector3(-1.2, 0.55, -1.9), wood)
	_box(Vector3(2.8, 0.08, 0.75), Vector3(-1.2, 1.1, -1.9), dark, false)
	keeper_spot = Vector3(-1.2, 0.05, -2.9)
	for i in 2:
		var b := _piece("Prop_Crate")
		b.position = Vector3(-2.4 + 0.9 * float(i), 0.04, -3.55)
		b.scale = Vector3.ONE * 0.75
		add_child(b)
	# takka oikeaan takanurkkaan: kivikehys ja hiillos, lämmin valo (valonlähde: hiiviskelijä näkyy)
	_box(Vector3(1.6, 1.2, 0.7), Vector3(1.9, 0.6, -3.55), Color(0.45, 0.42, 0.4), true, "T_Brick_BaseColor.png")
	var ember := _box(Vector3(0.9, 0.12, 0.4), Vector3(1.9, 0.08, -3.0), Color(0.9, 0.35, 0.1), false, "")
	(ember.material_override as StandardMaterial3D).emission_enabled = true
	(ember.material_override as StandardMaterial3D).emission = Color(1.0, 0.45, 0.15)
	(ember.material_override as StandardMaterial3D).emission_energy_multiplier = 2.0
	hearth_light = OmniLight3D.new()
	hearth_light.light_color = Color(1.0, 0.6, 0.3)
	hearth_light.omni_range = 7.5
	hearth_light.light_energy = 1.8
	hearth_light.position = Vector3(1.6, 1.3, -2.4)
	hearth_light.add_to_group("light_sources")
	add_child(hearth_light)
	# pöydät: tynnyrijalka ja lankkukansi, jakkaroina laatikoita
	for t in [Vector3(1.4, 0, 0.4), Vector3(-1.5, 0, 1.6)]:
		_box(Vector3(0.5, 0.72, 0.5), t + Vector3(0, 0.36, 0), dark)
		_box(Vector3(1.3, 0.07, 0.9), t + Vector3(0, 0.76, 0), wood, false)
		for sx in [-1.0, 1.0]:
			_box(Vector3(0.42, 0.42, 0.42), t + Vector3(sx * 1.0, 0.21, 0), wood)
		inside_spots.append([t + Vector3(0.0, 0.0, 0.85), t, "idle"])
	# vuode oikealla seinällä (lepo isännän kautta)
	_box(Vector3(1.0, 0.36, 2.0), Vector3(2.4, 0.18, 1.6), dark)
	_box(Vector3(0.9, 0.12, 1.9), Vector3(2.4, 0.42, 1.6), Color(0.5, 0.42, 0.3), false, "")
	inside_spots.append([Vector3(-0.4, 0.0, -1.0), Vector3(-1.2, 0.0, -1.9), "interact"])   # tiskillä


## Paikallinen piste ulkoalueen koordinaatistoon (rakennus voi olla käännetty; ulkoalue on maailman origossa).
func world_of(local: Vector3) -> Vector3:
	return transform * local
