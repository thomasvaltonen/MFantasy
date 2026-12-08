extends GutTest
## Liikenopeuksien tasapaino (docs/core/systems.md): pelaajan peruskävely on hitaampi kuin useimpien saalistajien takaa-ajo, juoksu on lyhyt purske,
## eikä tasaisella maalla juokseva pelaaja pääse pakoon pelkällä juoksemisella (pako vaatii edun: rako, kiipeäminen, piiloutuminen, harhautus).

func _chasers() -> Array:
	var out: Array = []
	for id in DataDB.monsters:
		out.append(float(DataDB.monsters[id]["chase_speed"]))
	return out


func test_walk_is_slower_than_most_chasers_and_sprint_is_a_short_burst() -> void:
	var p: Dictionary = DataDB.balance["player"]
	var walk := float(p["walk_speed"])
	var run := float(p["run_speed"])
	var stamina := float(DataDB.balance["stats"]["max_stamina"]["base"])
	var burst_s := stamina / float(p["sprint_cost_per_s"])
	assert_lt(burst_s, 4.0, "juoksupurske on lyhyt (%.1f s)" % burst_s)
	assert_gt(burst_s, 1.5, "mutta käyttökelpoinen")
	var faster := 0
	for c in _chasers():
		assert_gte(c, walk, "kukaan takaa-ajaja ei ole peruskävelyä hitaampi")
		if c > walk * 1.2:
			faster += 1
	assert_gte(float(faster) / float(_chasers().size()), 0.7, "useimmat saalistajat ovat selvästi peruskävelyä nopeampia")
	assert_lt(walk, run)
	assert_eq(float(DataDB.balance["stats"]["speed"]["growth"]), 0.0, "lisänopeus tulee evoluutioista, ei tasoista")


func test_running_on_flat_ground_gets_you_caught() -> void:
	# yksiulotteinen takaa-ajo: pelaaja juoksee purskeen ja sen jälkeen kävelee (juoksu lukkiutuu väsyneenä), takaa-ajaja alkaa 6 m perässä
	var p: Dictionary = DataDB.balance["player"]
	var burst_s := float(DataDB.balance["stats"]["max_stamina"]["base"]) / float(p["sprint_cost_per_s"])
	var caught := 0
	var total := 0
	for id in DataDB.monsters:
		var m: Dictionary = DataDB.monsters[id]
		if m.get("size", "") == "giant":
			continue
		total += 1
		var c := float(m["chase_speed"])
		var gap := 6.0
		var t := 0.0
		while t < 90.0 and gap > 1.5:
			var v := float(p["run_speed"]) if t < burst_s else float(p["walk_speed"])
			gap += (v - c) * 0.1
			t += 0.1
		if gap <= 1.5:
			caught += 1
	assert_eq(caught, total, "kaikki tavalliset saalistajat saavuttavat tasaisella maalla juoksevan pelaajan (%d/%d)" % [caught, total])
