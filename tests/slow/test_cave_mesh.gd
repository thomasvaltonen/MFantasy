extends GutTest
## Luolaverkon eheys (F8: terävät tahkot ja sahalaitaiset raot, joista näki läpi). Mittaus, ei kuvavertailu, kaikille alueille:
## hitsaa verteksit palojen rajojen yli ja tarkistaa (1) ei reikiä (reunoja, joilla on vain yksi kolmio; kenttälaatikon reunat ovat tarkoituksellisesti avoimet),
## (2) kolmioiden kiertosuunta on yhtenäinen (ristiriitainen suunta käänsi kolmioita ympäri, ja takapuolikarsinta teki niistä reikiä),
## (3) ei taittuneita kolmioita (vierekkäisten kolmioiden kulma yli FOLD_DEG) ja (4) ei teräviä saumoja (yli SHARP_DEG).
## Rajojen kalibrointi: ehjät alueet (r4, r6) ovat enintään 95 astetta, kallioharjanteita ja torniosia sisältävät enintään 128; SHARP_DEG on näiden yläpuolella,
## ja rikkinäinen verkko antoi 180 astetta ja kymmeniä ristiriitaisia reunoja. Epäonnistuessaan testi tulostaa vikakohtien koordinaatit.

const SHARP_DEG := 130.0
const FOLD_DEG := 150.0


func _chunks(rid: String) -> Array:
	var def := DataDB.region_def(rid)
	var name_v := "region_" + rid
	if not CaveWorld.is_cached(def["cave"], name_v):
		CaveWorld.warm(def["cave"], name_v)
	var cw := CaveWorld.new()
	var chunks: Array = cw._load_cache(CaveWorld.cache_path(def["cave"], name_v)).get("chunks", [])
	cw.free()
	return chunks


func _fmt(arr: Array, n := 8) -> String:
	var s := ""
	for i in mini(n, arr.size()):
		var e: Dictionary = arr[i]
		s += " %s%s" % [str((e["p"] as Vector3).snapped(Vector3.ONE * 0.1)), (" %d°" % int(e["deg"])) if e.has("deg") else ""]
	return s


func _check(rid: String) -> void:
	var def := DataDB.region_def(rid)
	var sdf := CaveSdf.new(def["cave"])
	var chunks := _chunks(rid)
	assert_gt(chunks.size(), 0, "%s: luolaverkko löytyy" % rid)
	var r := MeshCheck.analyze(chunks, SHARP_DEG, sdf.bounds_min, sdf.bounds_max)
	assert_eq((r["boundary"] as Array).size(), 0, "%s: reikiä (reuna, jolla on yksi kolmio):%s" % [rid, _fmt(r["boundary"])])
	assert_eq((r["flipped"] as Array).size(), 0, "%s: ristiriitainen kiertosuunta (kolmio käännetty ympäri):%s" % [rid, _fmt(r["flipped"])])
	var folds: Array = (r["sharp"] as Array).filter(func(x: Dictionary) -> bool: return float(x["deg"]) > FOLD_DEG)
	assert_eq(folds.size(), 0, "%s: taittuneita kolmioita (yli %d°):%s" % [rid, int(FOLD_DEG), _fmt(folds)])
	assert_eq((r["sharp"] as Array).size(), 0, "%s: teräviä saumoja (yli %d°):%s" % [rid, int(SHARP_DEG), _fmt(r["sharp"])])


func test_r1_mesh_is_watertight_and_smooth() -> void:
	_check("r1")


func test_r2_mesh_is_watertight_and_smooth() -> void:
	_check("r2")


func test_r3_mesh_is_watertight_and_smooth() -> void:
	_check("r3")


func test_r4_mesh_is_watertight_and_smooth() -> void:
	_check("r4")


func test_r5_mesh_is_watertight_and_smooth() -> void:
	_check("r5")


func test_r6_mesh_is_watertight_and_smooth() -> void:
	_check("r6")
