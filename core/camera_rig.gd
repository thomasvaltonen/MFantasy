class_name CameraRig
extends RefCounted
## Pelikameran mitat: kamera on lähellä ja matalalla (olkapään korkeus, hieman ylöspäin katsova kulma), jotta maailma tuntuu suurelta.
## Etäisyys ja korkeus skaalautuvat hahmon koon mukaan evoluutioissa (arvot datassa: balance.json -> camera ja muodon appearance.scale).
## Solmuista riippumaton: pelaaja, intro ja testit käyttävät samoja lukuja, jotta intro päättyy täsmälleen pelikameraan.


static func cfg() -> Dictionary:
	return DataDB.balance["camera"]


## {distance, height, pitch}: scale = muodon koko (appearance.scale), mult = kehittäjän vertailukerroin (testimaailman asema).
static func params(form_scale: float, mult: float = 1.0) -> Dictionary:
	var c := cfg()
	var k := pow(maxf(form_scale, 0.1), float(c["size_exponent"]))
	return {
		"distance": minf(float(c["distance"]) * k, float(c.get("max_distance", 1000.0))) * mult,   # suurimmatkin muodot pysyvät luolassa luettavina
		"height": float(c["height"]) * k,
		"pitch": deg_to_rad(float(c["pitch_deg"])),
	}


## Kameran paikka pivotin (hahmon olkapää) ja kulman mukaan, kun katse on suuntaan yaw (0 = -Z) ja kamera on pivotin takana.
static func camera_position(ground: Vector3, form_scale: float, yaw: float = 0.0, mult: float = 1.0) -> Vector3:
	var p := params(form_scale, mult)
	var pivot := ground + Vector3(0, float(p["height"]), 0)
	var basis := Basis.from_euler(Vector3(float(p["pitch"]), yaw, 0.0))
	return pivot + basis * Vector3(0, 0, float(p["distance"]))


static var _tops := {}


## Ihoitettujen verkkojen ylin kohta `root`in omissa yksiköissä nykyisessä luurangon lähtöasennossa (lepoasento seisoo pystyssä).
## `with_root`: laske mukaan myös rootin oma muunnos. Tulos välimuistissa avaimen mukaan.
static func model_top(root: Node3D, key: String, with_root: bool = false) -> float:
	if _tops.has(key):
		return _tops[key]
	var top := 0.0
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		if mi.skin == null or mi.mesh == null or sk == null:
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = sk
		while at != null and (at != root or with_root):
			if at is Node3D:
				xf = (at as Node3D).transform * xf
			if at == root:
				break
			at = at.get_parent()
		var binds: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bone := mi.skin.get_bind_bone(b)
			if bone < 0:
				bone = sk.find_bone(mi.skin.get_bind_name(b))
			binds.append(xf * sk.get_bone_global_rest(maxi(bone, 0)) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bones.size() / maxi(verts.size(), 1)
			for i in verts.size():
				var best := i * per
				for q in range(1, per):
					if weights[i * per + q] > weights[best]:
						best = i * per + q
				top = maxf(top, (binds[bones[best]] * verts[i]).y)
	_tops[key] = top
	return top
