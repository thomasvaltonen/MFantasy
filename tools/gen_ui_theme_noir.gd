extends SceneTree
## Generoi uuden UI-teeman ui/theme_noir.tres (tekstuurit: python -I tools/compose_noir.py). Käyttö: tools\godot.cmd --headless --path . -s tools/gen_ui_theme_noir.gd
## Mittapuu: docs/ui_reference/ui_v3b_tausta.html (B). Valikot ovat tekstirivejä (ei nappeja); terävät viistetyt kulmat, ei pyöristyksiä.

const N := preload("res://ui/noir.gd")


func _initialize() -> void:
	_build()
	print("Noir-teema generoitu")
	quit()


func _tex(name_v: String, margin: int, cx: int, cy: int, modulate := Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/%s.png" % name_v)
	sb.set_texture_margin_all(margin)
	sb.content_margin_left = cx
	sb.content_margin_right = cx
	sb.content_margin_top = cy
	sb.content_margin_bottom = cy
	sb.modulate_color = modulate
	return sb


func _flat(bg: Color, border: Color, bw: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_content_margin_all(pad)
	return s


func _caps(spacing: int, weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load(N.CAPS_FONT)
	f.spacing_glyph = spacing
	var tag := TextServerManager.get_primary_interface().name_to_tag("wght")
	f.variation_opentype = {tag: weight}
	return f


func _lab(t: Theme, vname: String, font: Font, size: int, color: Color) -> void:
	t.set_type_variation(vname, "Label")
	if font != null:
		t.set_font("font", vname, font)
	t.set_font_size("font_size", vname, size)
	t.set_color("font_color", vname, color)


func _build() -> void:
	var t := Theme.new()
	var body := FontVariation.new()
	body.base_font = load(N.BODY_FONT)
	body.opentype_features = {"lnum": 1, "tnum": 1}
	t.default_font = body
	t.default_font_size = N.F_BODY
	t.set_color("font_color", "Label", N.TEXT)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 0)
	# Tekstihierarkia: otsikko (Caps lihavoitu), tunniste/rivi (Caps), leipäteksti, pieni luku, apuvihje
	_lab(t, "Title", _caps(4, 700), N.F_TITLE, N.TEXT)
	_lab(t, "Caps", _caps(3, 500), N.F_CAPS, N.MUTED)
	_lab(t, "CapsDim", _caps(3, 500), 11, N.DIM)
	_lab(t, "Num", null, N.F_NUM, N.MUTED)
	_lab(t, "Hint", null, N.F_HINT, N.DIM)
	_lab(t, "Accent", _caps(3, 500), N.F_CAPS, N.ACCENT)
	# HUD-tekstit pelin päällä: ohut tumma ääriviiva luettavuuteen
	for v in ["HudCaps", "HudNum"]:
		t.set_type_variation(v, "Label")
		t.set_constant("outline_size", v, 2)
	t.set_font("font", "HudCaps", _caps(2, 600))
	t.set_font_size("font_size", "HudCaps", 11)
	t.set_font_size("font_size", "HudNum", N.F_NUM)
	t.set_type_variation("HudAccent", "Accent")   # tasoluku pelin päällä: hiillosväri + ohut tumma ääriviiva
	t.set_constant("outline_size", "HudAccent", 2)
	t.set_color("font_color", "HudNum", N.MUTED)

	# Paneelit: pääpaneeli viistetty 12 px, kortti 10 px (yläkulmat), taitoruutu 6 px
	t.set_stylebox("panel", "PanelContainer", _tex("noir_panel", 12, 16, 18))
	t.set_stylebox("panel", "Panel", _tex("noir_panel", 12, 16, 18))
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", _tex("noir_card", 10, 12, 12))
	t.set_type_variation("CardSel", "PanelContainer")
	t.set_stylebox("panel", "CardSel", _tex("noir_card_sel", 10, 12, 12))
	t.set_type_variation("Slot", "PanelContainer")
	t.set_stylebox("panel", "Slot", _tex("noir_slot", 6, 2, 2))
	t.set_type_variation("HudBare", "PanelContainer")
	t.set_stylebox("panel", "HudBare", StyleBoxEmpty.new())
	t.set_type_variation("BarTrack", "PanelContainer")                  # palkin ura: 1 px kehys ja tumma sisus
	var bf := _tex("noir_bar_frame", 4, 3, 3)
	bf.texture_margin_top = 3
	bf.texture_margin_bottom = 3
	t.set_stylebox("panel", "BarTrack", bf)

	# Valikkorivi (ei nappia): teksti himmeä; valittu/fokus/hover = vaalea teksti + hiillosliukuma + ohuet viivat; painettu kirkkaampi
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 16
	empty.content_margin_right = 16
	empty.content_margin_top = 8
	empty.content_margin_bottom = 8
	t.set_stylebox("normal", "Button", empty)
	var hot := _tex("noir_row", 0, 16, 8)
	hot.texture_margin_top = 2
	hot.texture_margin_bottom = 2
	hot.content_margin_top = 8
	hot.content_margin_bottom = 8
	t.set_stylebox("hover", "Button", hot)
	t.set_stylebox("focus", "Button", hot)
	var prs := hot.duplicate() as StyleBoxTexture
	prs.texture = load("res://assets/ui/noir_row_press.png")
	t.set_stylebox("pressed", "Button", prs)
	t.set_stylebox("hover_pressed", "Button", prs)
	t.set_stylebox("disabled", "Button", empty)
	t.set_font("font", "Button", _caps(3, 500))
	t.set_font_size("font_size", "Button", N.F_CAPS)
	t.set_color("font_color", "Button", N.MUTED)
	t.set_color("font_hover_color", "Button", N.SEL)
	t.set_color("font_focus_color", "Button", N.SEL)
	t.set_color("font_pressed_color", "Button", N.SEL)
	t.set_color("font_hover_pressed_color", "Button", N.SEL)
	t.set_color("font_disabled_color", "Button", N.DIM)
	t.set_constant("outline_size", "Button", 0)

	var err := ResourceSaver.save(t, N.THEME_PATH)
	if err != OK:
		push_error("Noir-teeman tallennus epäonnistui: %d" % err)
