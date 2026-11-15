extends Node
## Pelitila ja siemenlukuun perustuva satunnaisuus.

var seed_value: int = 0
var rng := RandomNumberGenerator.new()
var run_started_msec: int = 0
var kills: int = 0


func new_run(p_seed: int = -1) -> void:
	seed_value = p_seed if p_seed >= 0 else int(Time.get_unix_time_from_system()) % 1000000
	rng.seed = seed_value
	run_started_msec = Time.get_ticks_msec()
	kills = 0


func run_seconds() -> float:
	return (Time.get_ticks_msec() - run_started_msec) / 1000.0
