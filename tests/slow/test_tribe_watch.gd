extends GutTest
## Heimopesä huomaa menetyksensä: ruumis löydetään, pesä hälytetään etsimään (ei jahtaamaan pelaajaa), vartiokierros lähtee ja tila tallentuu.


func test_den_finds_a_body_and_searches_without_knowing_the_culprit() -> void:
	GameState.new_world(4321)
	GameState.world.current_region = "r4"
	var room: Node3D = load("res://world/world.tscn").instantiate()
	add_child_autofree(room)
	for _i in 60:
		await get_tree().physics_frame
	var reg: Region = room.region
	var watch: TribeWatch = reg._tribe_watches.values()[0]
	var player := get_tree().get_first_node_in_group("player") as Player
	player.set_physics_process(false)
	player.global_position = Vector3(0, 80, 0)
	assert_gte(watch.members.size(), 3)
	assert_not_null(watch.leader)
	var all: Array = watch.members.values()
	var victim: Enemy = null
	var friend: Enemy = null
	for e in all:
		if e != watch.leader and victim == null:
			victim = e
		elif e != watch.leader and friend == null:
			friend = e
	victim.take_hit(999999.0, victim.global_position + Vector3(1, 0, 0), 0.0, false)
	assert_true(victim.is_dead)
	assert_eq(watch.mind.dead.size(), 1, "kaatuminen muistetaan")
	friend.sleeping = false
	friend.global_position = victim.global_position + Vector3(1.5, 0.3, 0)
	for _i in 200:
		await get_tree().physics_frame
		if watch.mind.phase != TribeMind.Phase.CALM:
			break
	assert_ne(watch.mind.phase, TribeMind.Phase.CALM, "ruumis löydettiin")
	for e in all:
		if is_instance_valid(e) and not (e as Enemy).is_dead:
			assert_ne((e as Enemy).state, Enemy.S.CHASE, "kukaan ei jahtaa näkemätöntä")
	assert_true((GameState.world.region("r4")["tribes"] as Dictionary).has(watch.gid), "tila tallentuu")
