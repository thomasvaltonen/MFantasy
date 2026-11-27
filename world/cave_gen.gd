class_name CaveGen
extends RefCounted
## Luolan kentän laskenta ja verkotus ilman solmuja: sopii taustasäikeeseen (ei Node-olioita, ei jaettua muutettavaa tilaa; rinnakkaiset tehtävät kirjoittavat vain omiin `_Slot`-paikkoihinsa).

## Koko luolan kenttä lasketaan kerran yhteiseen ruudukkoon (rinnakkain kerroksittain), pehmennetään kerralla ja leikataan paloiksi, jotka verkotetaan rinnakkain.
## Palakohtainen näytteenotto laski reunakerrokset uudelleen joka palalle. `cull` on jätetty vanhojen kutsujen vuoksi (tyhjät palat karsiutuvat itsestään).
class _Slot:
	extends RefCounted
	var data: Variant = null   # yhden rinnakkaisen tehtävän tulos; vain se tehtävä kirjoittaa tänne


const PADG := 5   # näytekerroksia yli palojen reunan (pehmennys kolmella akselilla ja siivous)


## `background` (taustalämmitys): vain osa työsäikeistä ja matala prioriteetti, jotta piirto ja ruudunpäivitys eivät jää odottamaan
## (kaikki säikeet varattuina ensimmäisen käynnistyksen ikkuna jäätyi noin minuutiksi).
static func generate(sdf: CaveSdf, cell: float, chunk_n: int, background := false) -> Array:
	var tasks := maxi(OS.get_processor_count() / 3, 1) if background else -1
	var out: Array = []
	var span := cell * chunk_n
	var bmin := sdf.bounds_min
	var bmax := sdf.bounds_max
	var nx := int(ceil((bmax.x - bmin.x) / span))
	var ny := int(ceil((bmax.y - bmin.y) / span))
	var nz := int(ceil((bmax.z - bmin.z) / span))
	var gx := nx * chunk_n + 2 + 2 * PADG
	var gy := ny * chunk_n + 2 + 2 * PADG
	var gz := nz * chunk_n + 2 + 2 * PADG
	var tp := Time.get_ticks_msec()
	var sampler := Callable(sdf, "air")
	var c_cell := cell
	# Näytteet lohkoittain (BLK^3): jos lohkon keskipisteen etäisyys pintaan on selvästi lohkon kokoa suurempi, koko lohko täytetään sillä (vain merkki ratkaisee);
	# vain pinnan lähellä lasketaan jokainen näyte. Tämä leikkaa laskennan murto-osaan.
	const BLK := 4
	var nzb := int(ceil(float(gz) / float(BLK)))
	# Jokaisella tehtävällä on oma tulospaikkansa (`_Slot`): tehtävät eivät kirjoita yhteiseen taulukkoon, vaan pääsäie yhdistää tulokset valmistumisen jälkeen.
	var slabs: Array = []
	for _bz in nzb:
		slabs.append(_Slot.new())
	var noise_amp := sdf.noise_amp()
	var reach := BLK * c_cell * 0.87 * 1.25 + noise_amp + c_cell * 2.0
	var t1 := WorkerThreadPool.add_group_task(func(bz: int) -> void:
		var z0 := bz * BLK
		var nzl := mini(BLK, gz - z0)
		var blk := PackedFloat32Array()
		blk.resize(gx * gy * nzl)
		for by in range(0, gy, BLK):
			for bx in range(0, gx, BLK):
				var ctr := bmin + Vector3(bx + BLK * 0.5 - PADG - 1, by + BLK * 0.5 - PADG - 1, z0 + nzl * 0.5 - PADG - 1) * c_cell
				var bd := sdf.base(ctr)
				var far := absf(bd) > reach
				for zz in nzl:
					for yy in mini(BLK, gy - by):
						for xx in mini(BLK, gx - bx):
							var v: float
							if far:
								v = bd
							else:
								v = sampler.call(bmin + Vector3(bx + xx - PADG - 1, by + yy - PADG - 1, z0 + zz - PADG - 1) * c_cell)
							blk[(bx + xx) + gx * ((by + yy) + gy * zz)] = v
		(slabs[bz] as _Slot).data = blk, nzb, tasks, not background, "cave samples")
	WorkerThreadPool.wait_for_group_task_completion(t1)
	var raw := PackedFloat32Array()
	for sl in slabs:
		raw.append_array((sl as _Slot).data)
	slabs.clear()
	var t_sample := Time.get_ticks_msec() - tp
	var field := SurfaceNets.smooth_field(raw, gx, gy, gz)
	var t_smooth := Time.get_ticks_msec() - tp - t_sample
	raw = PackedFloat32Array()
	var c_n := chunk_n
	var total := nx * ny * nz
	var results: Array = []
	for _i in total:
		results.append(_Slot.new())
	var t2 := WorkerThreadPool.add_group_task(func(i: int) -> void:
		var cx := i % nx
		var cy := (i / nx) % ny
		var cz := i / (nx * ny)
		var P := c_n + 2
		var local := PackedFloat32Array()
		local.resize(P * P * P)
		for z in P:
			for y in P:
				var src := (cx * c_n + PADG) + gx * ((cy * c_n + y + PADG) + gy * (cz * c_n + z + PADG))
				var dst := P * (y + P * z)
				for x in P:
					local[dst + x] = field[src + x]
		(results[i] as _Slot).data = SurfaceNets.mesh_field(local, bmin + Vector3(cx, cy, cz) * span, c_cell, c_n), total, tasks, not background, "cave chunks")
	WorkerThreadPool.wait_for_group_task_completion(t2)
	if OS.get_environment("CAVE_PROFILE") != "":
		print("cave: sampling %d ms, smoothing %d ms, meshing %d ms (%d x %d x %d samples)" % [t_sample, t_smooth, Time.get_ticks_msec() - tp - t_sample - t_smooth, gx, gy, gz])
	for i in total:
		var r: Dictionary = (results[i] as _Slot).data
		if not r.is_empty():
			r["key"] = Vector3i(i % nx, (i / nx) % ny, i / (nx * ny))
			out.append(r)
	return out
