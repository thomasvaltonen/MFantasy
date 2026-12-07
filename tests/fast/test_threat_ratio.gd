extends GutTest
## The threat rating follows the player's real strength: attack and defense lower it (7.12.2026, user: ratings drifted further off as the game went on).


func test_attack_and_defense_lower_the_rating() -> void:
	var c: Dictionary = DataDB.balance["combat"]
	var a := float(c["base_attack"])
	var d := float(c["base_defense"])
	var base := CombatMath.threat_ratio(40.0, a, d, 0.0, 40.0, 8.0)
	var twice_attack := a + 1.0 / float(c["attack_stat_scale"])
	assert_almost_eq(CombatMath.threat_ratio(40.0, twice_attack, d, 0.0, 40.0, 8.0), base * 0.5, 0.001, "double damage halves the threat")
	assert_lt(CombatMath.threat_ratio(40.0, a, d + 8.0, 0.0, 40.0, 8.0), base, "defense lowers the threat")


func test_defense_stops_at_the_minimum_damage_share() -> void:
	var c: Dictionary = DataDB.balance["combat"]
	var a := float(c["base_attack"])
	var base := CombatMath.threat_ratio(40.0, a, float(c["base_defense"]), 0.0, 40.0, 8.0)
	assert_almost_eq(CombatMath.threat_ratio(40.0, a, 1000.0, 0.0, 40.0, 8.0), base * float(c["min_damage_taken_mult"]), 0.001)
