class_name UiLayout
extends RefCounted
## Käyttöliittymän asettelutarkistus: näkyvät lohkot eivät mene päällekkäin eivätkä ulos ruudulta.
## Käytetään testissä (tests/test_ui_layout.gd) ja kuvaustyökalussa (debug/ui_layout.tscn).

const MARGIN := 1.0   # sallittu pieni päällekkäisyys/ylitys (px)


## HUD:n pysyvät lohkot (nimi -> ruutukoordinaattien suorakulmio); vain näkyvät ja ei-tyhjät.
static func hud_blocks(hud: Hud) -> Dictionary:
	var out := {}
	for n in ["StatPlate", "TopCenter", "BottomCenter", "LogBox", "ZoneLabel", "HelpLabel"]:
		var c := hud._root.get_node_or_null(n) as Control
		if c != null and c.is_visible_in_tree():
			var r := c.get_global_rect()
			if r.size.x > 2.0 and r.size.y > 2.0:
				out[n] = r
	return out


## Päällekkäiset lohkot ("A <-> B") ja ruudun ulkopuolelle menevät ("A ulkona").
static func problems(blocks: Dictionary, viewport: Rect2) -> Array[String]:
	var out: Array[String] = []
	var names := blocks.keys()
	for i in names.size():
		var a: Rect2 = blocks[names[i]]
		if not viewport.grow(MARGIN).encloses(a):
			out.append("%s ulkona ruudulta (%s, ruutu %s)" % [names[i], str(a), str(viewport)])
		for j in range(i + 1, names.size()):
			var b: Rect2 = blocks[names[j]]
			var inter := a.intersection(b)
			if inter.size.x > MARGIN and inter.size.y > MARGIN:
				out.append("%s <-> %s päällekkäin (%s)" % [names[i], names[j], str(inter)])
	return out


## Auki olevan modaalin pääpaneelit (ruutukoordinaatit).
static func modal_rects(hud: Hud) -> Dictionary:
	var out := {}
	for pair in [["menu", hud._menu], ["evo", hud._evo_menu], ["pause", hud._pause], ["loot", hud._loot], ["map", hud._map]]:
		var c: Control = pair[1]
		if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		for ch in c.get_children():
			if ch is PanelContainer and (ch as Control).visible:
				var r := (ch as Control).get_global_rect()
				if r.size.x > 2.0:
					out[pair[0]] = r
	if hud._dead and hud._death_label != null:
		out["death"] = hud._death_label.get_global_rect()
	return out
