class_name Separation
extends RefCounted
## Hahmot eivät saa seisoa toistensa päällä: jos hahmon alla on toinen hahmo (CharacterBody3D), hahmo työnnetään sivuun vaakasuunnassa.
## Lattiakontakti ei näy liukukolariluettelossa, kun hahmo seisoo paikallaan, joten alla oleva hahmo haetaan säteellä (kerrokset 2 ja 4).
## Kutsutaan jokaisen hahmon move_and_slide()-kutsun jälkeen.

const PUSH_SPEED := 4.5


static func resolve(body: CharacterBody3D, delta: float) -> void:
	var other := _below(body)
	if other == null:
		for i in body.get_slide_collision_count():
			var c := body.get_slide_collision(i)
			if c.get_collider() is CharacterBody3D and c.get_normal().y > 0.3:
				other = c.get_collider() as CharacterBody3D
				break
	if other == null:
		return
	var away := body.global_position - other.global_position
	away.y = 0.0
	if away.length() < 0.05:
		away = Vector3(sin(float(body.get_instance_id())), 0.0, cos(float(body.get_instance_id())))
	body.move_and_collide(away.normalized() * PUSH_SPEED * delta)


## Väistäminen liikkeessä: kulkusuunta kääntyy sivuun edessä olevan toisen hahmon ohi (ei törmäillä toisiinsa eikä jonoteta käytävässä).
## others: [{pos: Vector3, r: float}]; päällekkäinen kohtaaminen väistetään aina oikealle (ei umpikujaa, kun kaksi tulee vastakkain).
static func steer(pos: Vector3, dir: Vector3, my_r: float, others: Array, lookahead := 1.6, strength := 1.2, side_held := 0.0) -> Vector3:
	var d := Vector3(dir.x, 0.0, dir.z)
	if d.length() < 0.01:
		return dir
	d = d.normalized()
	var right := Vector3(-d.z, 0.0, d.x)   # oikea käsi kulkusuunnasta (Godotin -Z eteen: oikea = (-z, x))
	var push := Vector3.ZERO
	for o in others:
		var to: Vector3 = (o["pos"] as Vector3) - pos
		to.y = 0.0
		var dist := to.length()
		var reach := my_r + float(o["r"]) + lookahead
		if dist < 0.01 or dist > reach:
			continue
		var fwd := to.dot(d)
		if fwd < -0.1:
			continue   # takana
		var side := to.dot(right)
		var weight := 1.0 - dist / reach
		# toinen on oikealla -> väistä vasemmalle, vasemmalla -> oikealle; suoraan edessä -> oikealle
		var dir_side := side_held if side_held != 0.0 else (-1.0 if side > 0.15 else 1.0)   # a held side stops the flip-flopping
		push += right * dir_side * weight * strength
	if push == Vector3.ZERO:
		return dir
	return (d + push).normalized()


## The side (+1 right, -1 left) to pass the nearest neighbour ahead on.
static func side_for(pos: Vector3, dir: Vector3, my_r: float, others: Array) -> float:
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	var right := Vector3(-d.z, 0.0, d.x)
	var best := INF
	var out := 1.0
	for o in others:
		var to: Vector3 = (o["pos"] as Vector3) - pos
		to.y = 0.0
		if to.dot(d) < -0.1 or to.length() >= best:
			continue
		best = to.length()
		out = -1.0 if to.dot(right) > 0.15 else 1.0
	return out


## Someone right ahead who is going the same way is followed, not dodged: returns the speed to keep and the others still to steer around.
static func queue(pos: Vector3, dir: Vector3, my_r: float, speed: float, others: Array) -> Dictionary:
	var d := Vector3(dir.x, 0.0, dir.z).normalized()
	var rest: Array = []
	var out := speed
	for o in others:
		var to: Vector3 = (o["pos"] as Vector3) - pos
		to.y = 0.0
		var v: Vector3 = o.get("v", Vector3.ZERO)
		var along := Vector3(v.x, 0.0, v.z).dot(d)
		if along > speed * 0.5 and to.length() < my_r + float(o["r"]) + 1.0 and to.normalized().dot(d) > 0.6:
			out = minf(out, along)
		else:
			rest.append(o)
	return {"speed": out, "others": rest}


static func _below(body: CharacterBody3D) -> CharacterBody3D:
	var space := body.get_world_3d().direct_space_state
	var from := body.global_position + Vector3(0, 0.25, 0)
	var q := PhysicsRayQueryParameters3D.create(from, body.global_position - Vector3(0, 0.35, 0), 2 | 4)
	q.exclude = [body.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return null
	return hit["collider"] as CharacterBody3D
