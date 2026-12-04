extends GutTest
## Heimon muisti: löydetty ruumis hälyttää enemmän kuin katoaminen, hiljaista kuolemaa ei huomata heti, valppaus laskee hitaasti ja tila tallentuu.


func _mind(notice: String) -> TribeMind:
	return TribeMind.new(DataDB.tribes["mind"], notice, 0.0)


func test_a_quiet_death_goes_unnoticed_until_found_or_checked() -> void:
	var m := _mind("rounds")
	assert_false(m.member_died("a", Vector3(1, 0, 1), 0.1, false))
	assert_eq(m.phase, TribeMind.Phase.CALM)
	m.tick(0.2)
	assert_eq(m.phase, TribeMind.Phase.CALM, "ennen kierrosta ei tiedetä")
	m.tick(float(DataDB.tribes["mind"]["check_hours"]["rounds"]) + 0.2)
	assert_eq(m.phase, TribeMind.Phase.SUSPECT, "kierros huomaa puuttuvan: epäily")
	assert_eq(m.spot, Vector3(1, 0, 1))


func test_a_found_body_rouses_more_than_a_missing_one() -> void:
	var m := _mind("rounds")
	m.member_died("a", Vector3.ZERO, 0.0, false)
	assert_true(m.body_found("a", Vector3.ZERO, 0.1))
	assert_eq(m.phase, TribeMind.Phase.ALARM)
	assert_false(m.body_found("a", Vector3.ZERO, 0.2), "sama ruumis ei hälytä uudelleen")


func test_only_the_tremor_den_feels_a_heavy_fall() -> void:
	assert_true(_mind("tremor").member_died("a", Vector3.ZERO, 0.0, true))
	assert_false(_mind("tremor").member_died("a", Vector3.ZERO, 0.0, false), "hiljainen kaato ei kanna")
	assert_false(_mind("gathering").member_died("a", Vector3.ZERO, 0.0, true))


func test_alarm_leaves_a_wary_aftermath_that_fades() -> void:
	var m := _mind("messenger")
	m.culprit_seen(Vector3.ZERO, 0.0)
	assert_eq(m.phase, TribeMind.Phase.ALARM)
	m.tick(float(DataDB.tribes["mind"]["alarm_hours"]) + 0.1)
	assert_eq(m.phase, TribeMind.Phase.WARY, "ei palaa heti ennalleen")
	var h := 1.2
	while m.phase != TribeMind.Phase.CALM and h < 30.0:
		h += 0.5
		m.tick(h)
	assert_eq(m.phase, TribeMind.Phase.CALM)
	assert_gt(h, 4.0, "valppaus laskee vähitellen")


func test_state_survives_saving() -> void:
	var m := _mind("rounds")
	m.member_died("a", Vector3(2, 0, 3), 0.0, false)
	m.body_found("a", Vector3(2, 0, 3), 0.1)
	var other := _mind("rounds")
	other.restore(JSON.parse_string(JSON.stringify(m.serialize())))
	assert_eq(other.phase, TribeMind.Phase.ALARM)
	assert_almost_eq(other.alert, m.alert, 0.001)
	assert_eq(other.spot, Vector3(2, 0, 3))
	assert_true(other.dead.has("a"))


func test_a_calm_tribe_saves_without_infinite_numbers() -> void:
	# -INF kirjoittui muotoon -1e99999 ja jokainen lataus tulosti varoituksen heimoa kohden (yötyö 4.12.)
	var m := _mind("rounds")
	var txt := JSON.stringify(m.serialize())
	assert_false("e9999" in txt, txt)
	var other := _mind("rounds")
	other.restore(JSON.parse_string(txt))
	assert_eq(other.phase, TribeMind.Phase.CALM)
	assert_eq(other._alarm_until, -INF)
