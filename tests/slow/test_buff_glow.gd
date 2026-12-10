extends GutTest
## Vahvistus (Kiihko) ei soita hahmon animaatiota: päällä olevan vahvistuksen näkee hohteesta, joka päättyy vahvistuksen mukana.

var room: Node3D
var player: Player


func before_each() -> void:
	GameState.new_world(4321)
	room = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player = get_tree().get_first_node_in_group("player")


func test_buff_gives_a_glow_and_no_animation_lock() -> void:
	var eff: Dictionary = DataDB.skills["blood_rush"]["active"]["effect"]
	assert_true(eff.has("glow"), "vahvistuksella on hohdeväri datassa")
	var lock_before := player._anim_lock
	player._effect_buff(eff, 1.0)
	assert_ne(player._glow_emission, Color.BLACK, "hohde päällä")
	assert_eq(player._anim_lock, lock_before, "ei animaatiolukkoa (ei läpsäytysanimaatiota)")
	player._clock += float(eff["time"]) + 1.0
	player._tick_buffs_for_test() if player.has_method("_tick_buffs_for_test") else null
	player._buffs = player._buffs.filter(func(b: Dictionary) -> bool: return b["until"] > player._clock)
	player._refresh_buff_glow()
	assert_eq(player._glow_emission, player._form_glow, "hohde päättyy vahvistuksen mukana")
