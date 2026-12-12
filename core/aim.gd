class_name Aim
extends RefCounted
## Tähtäys: kohde valitaan vain, jos tähtäimen säde (kameran keskipiste) osuu kohteen omaan rajalaatikkoon ja kohde on näköyhteydessä (ei läheltä ohi, ei seinän takaa).
## Rajalaatikko on kohteen omassa koordinaatistossa (kierto ja koko mukana): meshien yhteinen laatikko, viholliselle kapselia vastaava laatikko, muuten pieni oletuslaatikko.

const MARGIN := 0.12          # laatikon varmuusmarginaali (m)
const LOS_SLACK := 0.35       # kohteen oma törmäysmuoto saa olla säteen tiellä tämän verran ennen laatikon pintaa


## Kohteen rajalaatikko omassa koordinaatistossa.
static func local_box(node: Node3D) -> AABB:
	if node.has_meta("_aim_box"):
		return node.get_meta("_aim_box")
	var box := AABB()
	var first := true
	var enemy := node as Enemy
	if enemy != null:
		var sc := float(enemy.cfg.get("scale", 1.0))
		var r := maxf(float(enemy.cfg["radius"]) * sc, 0.4)
		var h := maxf(float(enemy.cfg["height"]) * sc, 0.8)
		box = AABB(Vector3(-r, 0.0, -r), Vector3(2.0 * r, h, 2.0 * r))
		first = false
	else:
		var inv := node.global_transform.affine_inverse()
		for mi in node.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			if m.mesh == null:
				continue
			var bb := m.get_aabb()
			var t := inv * m.global_transform
			for i in 8:
				var c := t * (bb.position + Vector3((i & 1) * bb.size.x, ((i >> 1) & 1) * bb.size.y, ((i >> 2) & 1) * bb.size.z))
				if first:
					box = AABB(c, Vector3.ZERO)
					first = false
				else:
					box = box.expand(c)
	if first or box.size.length() < 0.05:
		box = AABB(Vector3(-0.35, 0.0, -0.35), Vector3(0.7, 0.9, 0.7))
	node.set_meta("_aim_box", box)
	return box


## Säteen ja kohteen laatikon leikkauksen etäisyys säteen alusta, tai -1.
static func ray_hit_distance(origin: Vector3, dir: Vector3, node: Node3D, max_dist: float) -> float:
	var inv := node.global_transform.affine_inverse()
	var o := inv * origin
	var d := (inv.basis * dir)
	var scale_len := d.length()
	if scale_len < 0.0001:
		return -1.0
	var bb := local_box(node).grow(MARGIN)
	var tmin := 0.0
	var tmax := INF
	for a in 3:
		var lo := bb.position[a]
		var hi := bb.position[a] + bb.size[a]
		if absf(d[a]) < 0.00001:
			if o[a] < lo or o[a] > hi:
				return -1.0
		else:
			var t1 := (lo - o[a]) / d[a]
			var t2 := (hi - o[a]) / d[a]
			tmin = maxf(tmin, minf(t1, t2))
			tmax = minf(tmax, maxf(t1, t2))
			if tmin > tmax:
				return -1.0
	if tmin <= 0.0 and maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) > 4.0:
		return -1.0   # kamera on ison kokonaisuuden (pesä, huone) laatikon sisällä: ei valita sitä pelkästään sen vuoksi
	var dist := tmin   # dir on yksikkövektori: t on suoraan etäisyys
	return dist if dist <= max_dist else -1.0


## Valitsee tähtäimen alla olevan kohteen: lähin laatikkoon osuva kohde, jonka eteen ei jää kiveä. `nodes` = ehdokkaat.
static func pick(cam_pos: Vector3, cam_fwd: Vector3, nodes: Array, max_dist: float, space: PhysicsDirectSpaceState3D, exclude: Array[RID] = []) -> Node3D:
	var best: Node3D = null
	var best_d := INF
	for n in nodes:
		if not is_instance_valid(n):   # before the cast: casting a freed node is itself an error
			continue
		var node := n as Node3D
		if node == null:
			continue
		var to := node.global_position - cam_pos
		if to.length() > max_dist + 6.0:
			continue
		var d := ray_hit_distance(cam_pos, cam_fwd, node, max_dist)
		if d < 0.0 or d >= best_d:
			continue
		var q := PhysicsRayQueryParameters3D.create(cam_pos, cam_pos + cam_fwd * maxf(d - LOS_SLACK, 0.01), 1)
		q.exclude = exclude
		if not space.intersect_ray(q).is_empty():
			continue
		best = node
		best_d = d
	return best
