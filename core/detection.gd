class_name Detection
extends RefCounted
## Valoon perustuva havainto (ei solmuriippuvuuksia, testattava). Pelaajan "valotaso" on oman valon ja lähellä olevien valonlähteiden
## (soihdut, tulet, hehkut) summa. Pimeässä pysyminen ja oman valon himmentäminen pienentävät vihollisen näkökantamaa,
## valoisassa (tulen ääressä) pelaaja näkyy kauemmas. Arvot: balance.json -> world.detection.

## Yhden valonlähteen vaikutus pisteeseen: energia * (1 - etäisyys / kantama)^2.
static func source_contribution(energy: float, range_m: float, dist: float) -> float:
	if range_m <= 0.0 or dist >= range_m or energy <= 0.0:
		return 0.0
	var f := 1.0 - dist / range_m
	return energy * f * f


## Näkökantaman kerroin valotasosta: pimeä -> dark_mult, valoisa -> lit_mult (lineaarinen light_ref-arvoon asti).
static func sight_mult(light_level: float, cfg: Dictionary) -> float:
	var t := clampf(light_level / float(cfg["light_ref"]), 0.0, 1.0)
	return lerpf(float(cfg["dark_mult"]), float(cfg["lit_mult"]), t)


## Altistus 0..1 (kuinka paljon pelaaja erottuu ympäristöstään): avoimuus (säteiden pituudet vaakatasossa) ja tausta (lähin seinä vasten vähentää).
## ray_lens: matkat lähimpään esteeseen (m, ray_len = ei estettä).
static func exposure(ray_lens: Array, cfg: Dictionary) -> float:
	if ray_lens.is_empty():
		return 1.0
	var sum := 0.0
	var mn := INF
	for l in ray_lens:
		sum += clampf(float(l) / float(cfg["open_ref"]), 0.0, 1.0)
		mn = minf(mn, float(l))
	var openness := sum / ray_lens.size()
	var against := clampf(1.0 - mn / float(cfg["wall_ref"]), 0.0, 1.0)   # seinää vasten: erottuu huonommin
	return clampf(openness * (1.0 - float(cfg["back_reduction"]) * against), 0.0, 1.0)


## Näkökantaman kerroin altistuksesta: ahtaassa ja suojaisessa closed_mult, avoimessa open_mult.
static func exposure_mult(exposure_v: float, cfg: Dictionary) -> float:
	return lerpf(float(cfg["closed_mult"]), float(cfg["open_mult"]), clampf(exposure_v, 0.0, 1.0))


## Angle falloff of a sense: 1 within front_deg of straight ahead, `side` at 90 degrees, `back` at 180, straight lines between.
static func angle_mult(deg: float, front_deg: float, side: float, back: float) -> float:
	var front := clampf(front_deg, 0.0, 89.0)
	if deg <= front:
		return 1.0
	if deg <= 90.0:
		return lerpf(1.0, side, (deg - front) / (90.0 - front))
	return lerpf(side, back, clampf((deg - 90.0) / 90.0, 0.0, 1.0))


## Näkyvä osuus kolmesta säteestä (pää, vartalo, jalat): hits = [true, ...] jos säde pääsee perille. 0, 1/3, 2/3 tai 1.
static func visible_fraction(clear: Array) -> float:
	if clear.is_empty():
		return 0.0
	var n := 0
	for c in clear:
		if bool(c):
			n += 1
	return float(n) / float(clear.size())


## Suojan vaikutus näkökantamaan: täysin näkyvä 1, osittain peitossa min_mult..1, kokonaan peitossa 0 (ei näe).
static func cover_mult(frac: float, cfg: Dictionary) -> float:
	if frac <= 0.0:
		return 0.0
	return lerpf(float(cfg["min_mult"]), 1.0, frac)


## Oman valon energia: hiipiessä himmennetty.
static func own_light_energy(base_energy: float, sneaking: bool, cfg: Dictionary) -> float:
	return base_energy * (float(cfg["sneak_own_light_mult"]) if sneaking else 1.0)


## Taulukko raportointiin (bottiajo): havaintokantama eri tilanteissa annetulla perusnäkökantamalla.
static func report(base_sight: float, own_energy: float, torch_energy: float, torch_range: float, cfg: Dictionary) -> Dictionary:
	var out := {}
	var dark := own_light_energy(own_energy, true, cfg)
	var normal := own_light_energy(own_energy, false, cfg)
	var torch := normal + source_contribution(torch_energy, torch_range, 3.0)
	var fire := normal + source_contribution(torch_energy * 1.6, torch_range * 1.2, 2.0)
	out["sneaking in the dark (own light dimmed)"] = base_sight * 0.5 * sight_mult(dark, cfg)
	out["moving in the dark (own light)"] = base_sight * sight_mult(normal, cfg)
	out["near a torch"] = base_sight * sight_mult(torch, cfg)
	out["by a fire"] = base_sight * sight_mult(fire, cfg)
	return out
