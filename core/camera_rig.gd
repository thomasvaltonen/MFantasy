class_name CameraRig
extends RefCounted
## Pelikameran mitat: kamera on lähellä ja matalalla (olkapään korkeus, hieman ylöspäin katsova kulma), jotta maailma tuntuu suurelta.
## Etäisyys ja korkeus skaalautuvat hahmon koon mukaan evoluutioissa (arvot datassa: balance.json -> camera ja muodon appearance.scale).
## Solmuista riippumaton: pelaaja, intro ja testit käyttävät samoja lukuja, jotta intro päättyy täsmälleen pelikameraan.


static func cfg() -> Dictionary:
	return DataDB.balance["camera"]


## {distance, height, pitch}: scale = muodon koko (appearance.scale), mult = kehittäjän vertailukerroin (testimaailman asema).
static func params(form_scale: float, mult: float = 1.0) -> Dictionary:
	var c := cfg()
	var k := pow(maxf(form_scale, 0.1), float(c["size_exponent"]))
	return {
		"distance": minf(float(c["distance"]) * k, float(c.get("max_distance", 1000.0))) * mult,   # suurimmatkin muodot pysyvät luolassa luettavina
		"height": float(c["height"]) * k,
		"pitch": deg_to_rad(float(c["pitch_deg"])),
	}


## Kameran paikka pivotin (hahmon olkapää) ja kulman mukaan, kun katse on suuntaan yaw (0 = -Z) ja kamera on pivotin takana.
static func camera_position(ground: Vector3, form_scale: float, yaw: float = 0.0, mult: float = 1.0) -> Vector3:
	var p := params(form_scale, mult)
	var pivot := ground + Vector3(0, float(p["height"]), 0)
	var basis := Basis.from_euler(Vector3(float(p["pitch"]), yaw, 0.0))
	return pivot + basis * Vector3(0, 0, float(p["distance"]))
