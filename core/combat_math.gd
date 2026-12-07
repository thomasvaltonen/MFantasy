class_name CombatMath
extends RefCounted
## Taistelun yhteiset laskut (luvut balance.json `combat`), jotta peli, mittari ja bottiajo laskevat samoin.


## Lajin iskun raakavahinko: lajin arvo x kokoluokan kerroin (`enemy_damage_mult`). Ei tasoskaalausta: kerroin on sama koko pelin ajan.
static func enemy_damage(species_cfg: Dictionary) -> float:
	var mults: Dictionary = DataDB.balance["combat"]["enemy_damage_mult"]
	return float(species_cfg["damage"]) * float(mults.get(str(species_cfg.get("size_class", "peer")), 1.0))


## Puolustus bonuksineen: perusarvo ja kiinteät lisät (ei prosentteja). Pelissä ei ole vahinkoa suoraan vähentäviä vastustuksia.
static func defense(stat: float, add: float) -> float:
	return stat + add


## Uhka-arvion suhde: montako iskua vastuksen kaataminen vie suhteessa siihen, montako sen iskua pelaaja kestää. Samat kertoimet kuin
## taistelussa (hyökkäysstatti, damage_mult, puolustus ja vahingon alaraja), muuten arvio liioittelee vastuksia sitä enemmän mitä pidemmällä ollaan.
static func threat_ratio(player_hp: float, attack_stat: float, defense_total: float, damage_mult: float, enemy_hp: float, enemy_hit: float) -> float:
	var c: Dictionary = DataDB.balance["combat"]
	var attack := maxf(0.1, 1.0 + float(c["attack_stat_scale"]) * (attack_stat - float(c["base_attack"])))
	var guard := maxf(0.1, 1.0 + float(c["defense_stat_scale"]) * (defense_total - float(c["base_defense"])))
	var dealt := float(DataDB.balance["player"]["light"]["damage"]) * attack * maxf(0.2, 1.0 + damage_mult)
	var taken := maxf(enemy_hit / guard, enemy_hit * float(c["min_damage_taken_mult"]))
	var hits_to_kill := maxf(enemy_hp, 1.0) / maxf(dealt, 0.1)
	var hits_to_die := maxf(player_hp, 1.0) / maxf(taken, 0.1)
	return hits_to_kill / maxf(hits_to_die, 0.1)
