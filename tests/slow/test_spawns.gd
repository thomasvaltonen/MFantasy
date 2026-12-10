extends GutTest
## Alueen asukkaat syntyvät oikealle lattialle: kukaan ei putoa lattian läpi kallion sisään eikä jää kuoppaan (F8 13:48:04: kaksi kulkijaa syntyi päällekkäin,
## päällekkäiset kapselit työnsivät pienemmän lattian läpi). Tarkistus 90 kuvan jälkeen raportoitujen maailmojen siemenillä.

const SEEDS := [175176, 153746, 321, 16838, 191056]


func test_every_enemy_stands_on_the_floor_after_the_first_frames() -> void:
	for sd in SEEDS:
		Region.spawn_seed_override = sd   # deterministinen: syntypaikat ja satunnaisluvut sidotaan siemeneen, ei kellonaikaan
		seed(sd)
		GameState.new_world(sd)
		var w: World = load("res://world/world.tscn").instantiate()
		add_child(w)
		for _i in 90:
			await get_tree().physics_frame
		var reg: Region = w.region
		var space := reg.get_world_3d().direct_space_state
		var bad: Array = []
		var n := 0
		for e in get_tree().get_nodes_in_group("enemies"):
			if not reg.is_ancestor_of(e) or (e as Enemy).is_dead:
				continue
			n += 1
			var p: Vector3 = (e as Enemy).global_position
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.4, 0), p + Vector3(0, -1.2, 0), 1)
			if space.intersect_ray(q).is_empty() or reg.cave.sdf.air(p + Vector3(0, 0.3, 0)) > -0.05:
				bad.append("%s %s" % [(e as Enemy).monster_id, str(p.snapped(Vector3(0.1, 0.1, 0.1)))])
		assert_gt(n, 5, "siemen %d: asukkaita on" % sd)
		assert_eq(bad.size(), 0, "siemen %d: lattian läpi tai kallion sisällä: %s" % [sd, str(bad)])
		remove_child(w)
		w.free()
		await get_tree().physics_frame


func after_all() -> void:
	Region.spawn_seed_override = -1
