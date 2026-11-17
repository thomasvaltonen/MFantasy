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


static func player_rank(form_tier: int) -> float:
	return float(cfg()["player_rank"].get(str(form_tier), 1.0))


## "flee" = pelaaja on selvästi vahvempi, "wary" = vahvempi (varovainen), "normal" = muuten.
static func reaction(p_rank: float, species_id: String) -> String:
	var diff := p_rank - rank_of(species_id)
	var r: Dictionary = cfg()["reaction"]
	if diff >= float(r["flee_diff"]):
		return "flee"
	if diff >= float(r["wary_diff"]):
		return "wary"
	return "normal"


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
