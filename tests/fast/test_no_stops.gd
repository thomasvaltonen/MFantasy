extends GutTest
## Peli-ilmoituksissa ei ole pisteitä (desimaalit ja kolme pistettä säilyvät).

func test_stops_removed() -> void:
	assert_eq(UiStyle.no_stops("[Status: the weakest of all.]"), "[Status: the weakest of all]")
	assert_eq(UiStyle.no_stops("Yksi. Kaksi."), "Yksi – Kaksi")
	assert_eq(UiStyle.no_stops("Vahinko 2.5 ja odota..."), "Vahinko 2.5 ja odota...")
