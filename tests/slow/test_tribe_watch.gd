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

	# hälytyksessä pesä toimii omalla tavallaan; tässä pesässä se on rengas johtajan ympärille
	watch.reaction = "ring"
	watch.mind.culprit_seen(victim.global_position, GameState.world.game_hours)
	watch.apply_reaction()
	var posted: Array = all.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not (e as Enemy).is_dead and (e as Enemy).post != Vector3.INF)
	assert_gte(posted.size(), 2, "vartiorengas")
	for e in posted:
		assert_between((e as Enemy).post.distance_to(watch.leader.global_position), 2.0, 9.0)
	# kiven kolahdus vetää partion, ja renkaaseen jää aukko
	assert_true(watch.heard((posted[0] as Enemy).global_position + Vector3(2, 0, 0), posted[0]))
	var left := posted.filter(func(e: Variant) -> bool: return (e as Enemy).post == Vector3.INF).size()
	assert_between(left, 1, 2, "kaksi lähintä lähtee, muut pysyvät")
	# muut reaktiot toimivat ilman virheitä ja rauha purkaa vartiot
	for kind in ["fortify", "patrols", "hunt"]:
		watch.reaction = kind
		watch.apply_reaction()
		watch._send_patrol()
		if kind == "hunt":
			watch._hunt()
		for _i in 30:
			await get_tree().physics_frame
	watch.mind.phase = TribeMind.Phase.CALM
	watch.apply_reaction()
	for e in all:
		if is_instance_valid(e):
			assert_eq((e as Enemy).post, Vector3.INF)

	# yksin jäänyt johtaja heikkenee, ja riittävän pitkän ajan päästä pesä toipuu, kun pelaaja ei näe
	for e in all:
		if is_instance_valid(e) and e != watch.leader and not (e as Enemy).is_dead:
			(e as Enemy).take_hit(999999.0, (e as Enemy).global_position + Vector3(1, 0, 0), 0.0, false)
	assert_true(watch.alone(), "johtaja yksin")
	watch.weakness = ["distracted"]
	watch._tick_weak(0.7)
	assert_lt(watch.leader.weak_sight, 1.0)
	assert_gte(watch.weak_since, 0.0)
	GameState.world.game_hours += float(DataDB.tribes["mind"]["recover_hours"]) + 0.1
	watch.recovery = "recruit"
	watch._tick_weak(0.7)
	assert_false(watch.alone(), "uutta väkeä")
	assert_eq(watch.leader.weak_sight, 1.0)

