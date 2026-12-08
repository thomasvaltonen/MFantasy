class_name Stylize
extends RefCounted
## Hahmo- ja esinemallien sovitus tyylioppaan (docs/core/style.md) materiaalikieleen: korkea roughness, ei metallisuutta,
## hieman hillitympi kylläisyys, jotta ristiriitaiset mallit eivät erotu "päälle liimattuina".

const SATURATION := 0.9
const MIN_ROUGHNESS := 0.82


static func apply(root: Node) -> void:
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var src: Material = mi.get_active_material(i)
			if src is StandardMaterial3D:
				var m := (src as StandardMaterial3D).duplicate() as StandardMaterial3D
				m.roughness = maxf(m.roughness, MIN_ROUGHNESS)
				m.metallic = 0.0
				var c := m.albedo_color
				m.albedo_color = Color.from_hsv(c.h, c.s * SATURATION, c.v, c.a)
				mi.set_surface_override_material(i, m)
