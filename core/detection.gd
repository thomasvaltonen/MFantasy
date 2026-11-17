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
	out["pimeässä hiipien (oma valo himmennetty)"] = base_sight * 0.5 * sight_mult(dark, cfg)
	out["pimeässä liikkuessa (oma valo)"] = base_sight * sight_mult(normal, cfg)
	out["soihdun lähellä"] = base_sight * sight_mult(torch, cfg)
	out["tulen ääressä"] = base_sight * sight_mult(fire, cfg)
	return out
