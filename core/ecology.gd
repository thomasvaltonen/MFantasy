class_name Ecology
extends RefCounted
## Ekologian apufunktiot: pelikello, lajien aktiivisuus, ravintoketjun asema ja reaktiot pelaajaan. Ei solmuriippuvuuksia.


static func cfg() -> Dictionary:
	return DataDB.ecology


static func species(id: String) -> Dictionary:
	return cfg()["species"].get(id, {})


## Pelikellon tunti (0–24) pelatuista sekunneista.
static func hour_of(play_seconds: float) -> float:
	var c: Dictionary = cfg()["clock"]
	return fposmod(float(c["start_hour"]) + play_seconds / float(c["seconds_per_hour"]), float(c["day_hours"]))


## Kuinka monta kertaa kello on ohittanut 12.00 (alussa -1, kun aloitustunti on ennen puoltapäivää): kasvaa, kun päivän kello 12.00 tulee vastaan.
static func noon_count(play_seconds: float) -> int:
	var c: Dictionary = cfg()["clock"]
	return int(floor((play_seconds / float(c["seconds_per_hour"]) + float(c["start_hour"]) - 12.0) / float(c["day_hours"])))


static func game_hours(play_seconds: float) -> float:
	return play_seconds / float(cfg()["clock"]["seconds_per_hour"])


## Onko laji aktiivinen kyseisellä tunnilla (aktiivisuusikkuna voi ylittää keskiyön).
static func is_active(species_id: String, hour: float) -> bool:
	var a: Array = species(species_id).get("active", [0, 24])
	var s := float(a[0])
	var e := float(a[1])
	if s <= e:
		return hour >= s and hour < e
	return hour >= s or hour < e


static func is_night(hour: float) -> bool:
	return hour >= 21.0 or hour < 5.0


static func rank_of(species_id: String) -> float:
	return float(species(species_id).get("rank", 1.0))


## Lajin vahvuus: sqrt(HP x vahinko) lajin kiinteistä arvoista (ei alue- eikä tasoskaalausta).
static func species_strength(species_id: String) -> float:
	var m: Dictionary = DataDB.monsters[species_id]
	return sqrt(float(m["max_hp"]) * float(m["damage"]))


## Pelaajan vahvuus tilastoista (HP, hyökkäys, puolustus, varusteet): jatkuva, ei portaita. Kasvaa tasoilla, evoluutioilla, taidoilla ja varusteilla.
static func player_strength(run: RunState) -> float:
	var bal: Dictionary = DataDB.balance
	var atk := (1.0 + float(bal["combat"]["attack_stat_scale"]) * (run.stat("attack") - float(bal["combat"]["base_attack"]))) * (1.0 + run.mod("damage_mult"))
	var dmg := 0.5 * (float(bal["player"]["light"]["damage"]) + float(bal["player"]["heavy"]["damage"])) * atk
	var def := 1.0 + float(bal["combat"]["defense_stat_scale"]) * (run.defense_value() - float(bal["combat"]["base_defense"]))
	var hp := (run.stat("max_hp") + run.mod("max_hp_add")) * def
	return float(cfg()["reaction"]["strength_scale"]) * sqrt(maxf(hp * dmg, 0.0))


static func strength_ratio(run: RunState, species_id: String) -> float:
	return player_strength(run) / maxf(species_strength(species_id), 0.01)


## Varovaisuus 0..2: 0 = ei varo, 0..1 = varoo yhä enemmän (ei aloita hyökkäystä todennäköisemmin, pitää etäisyyttä), >= 1 = pakenee.
## Jatkuva voimasuhteen funktio: heikommat alkavat varoa jo ennen ensimmäistä evoluutioastetta ja pelko kasvaa tasaisesti.
static func caution(ratio: float) -> float:
	var r: Dictionary = cfg()["reaction"]
	return clampf((ratio - float(r["start"])) / float(r["span"]), 0.0, 2.0)


static func reaction_of(c: float) -> String:
	if c >= float(cfg()["reaction"]["flee_at"]):
		return "flee"
	if c > 0.0:
		return "wary"
	return "normal"


static func wary_distance(c: float) -> float:
	var r: Dictionary = cfg()["reaction"]
	return lerpf(float(r["wary_distance_min"]), float(r["wary_distance_max"]), clampf(c, 0.0, 1.0))


static func prey_of(species_id: String) -> Array:
	return species(species_id).get("prey", [])


static func is_prey_of(prey_id: String, predator_id: String) -> bool:
	return prey_id in prey_of(predator_id)


## Älykkäät, sosiaaliset lajit: vain näille voi antaa lahjoja ja uhkailu vaikuttaa.
static func is_social(species_id: String) -> bool:
	return bool(species(species_id).get("social", false))


## Sanallinen vuorovaikutus (dialogi) on vain harvoilla älykkäillä lajeilla, joilla on selvä syy kommunikoida; kaikkien muiden
## kanssa vuorovaikutus on pelkkää käytöstä (hyökkää, väistää, pakenee tai jättää rauhaan muodon, vahvuuden ja ravintoketjuaseman mukaan).
static func communicates(species_id: String) -> bool:
	return bool(species(species_id).get("communicates", false))
