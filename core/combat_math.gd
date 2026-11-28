class_name CombatMath
extends RefCounted
## Taistelun yhteiset laskut (luvut balance.json `combat`), jotta peli, mittari ja bottiajo laskevat samoin.


## Lajin iskun raakavahinko: lajin arvo x kokoluokan kerroin (`enemy_damage_mult`). Ei tasoskaalausta: kerroin on sama koko pelin ajan.
static func enemy_damage(species_cfg: Dictionary) -> float:
	var mults: Dictionary = DataDB.balance["combat"]["enemy_damage_mult"]
	return float(species_cfg["damage"]) * float(mults.get(str(species_cfg.get("size_class", "peer")), 1.0))


## Vastustuksen todellinen osuus kaikkien lähteiden summasta: hyöty heikkenee, eikä katto (`resist_cap`) ylity.
static func resist(sum: float) -> float:
	var cap := float(DataDB.balance["combat"]["resist_cap"])
	return cap * (1.0 - exp(-maxf(sum, 0.0) / cap))
