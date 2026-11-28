class_name CombatMath
extends RefCounted
## Taistelun yhteiset laskut (luvut balance.json `combat`), jotta peli, mittari ja bottiajo laskevat samoin.


## Lajin iskun raakavahinko: lajin arvo x kokoluokan kerroin (`enemy_damage_mult`). Ei tasoskaalausta: kerroin on sama koko pelin ajan.
static func enemy_damage(species_cfg: Dictionary) -> float:
	var mults: Dictionary = DataDB.balance["combat"]["enemy_damage_mult"]
	return float(species_cfg["damage"]) * float(mults.get(str(species_cfg.get("size_class", "peer")), 1.0))


## Puolustus bonuksineen: perusarvo ja kiinteät lisät, sitten prosenttibonukset. Pelissä ei ole vahinkoa suoraan vähentäviä vastustuksia.
static func defense(stat: float, add: float, mult: float) -> float:
	return (stat + add) * (1.0 + mult)
