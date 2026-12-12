extends SceneTree
## Generoi uuden UI-teeman ui/theme_noir.tres (tekstuurit: python -I tools/ui/compose_noir.py). Käyttö: tools\godot.cmd --headless --path . -s tools/ui/gen_ui_theme_noir.gd
## Mittapuu: docs/plans/ui/reference/ui_v3b_tausta.html (B). Valikot ovat tekstirivejä (ei nappeja); terävät viistetyt kulmat, ei pyöristyksiä.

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
	_lab(t, "SettingsText", null, 20, N.TEXT)
	t.set_type_variation("SettingsHeading", "Title")
	t.set_font_size("font_size", "SettingsHeading", 22)
	t.set_type_variation("SettingsToggle", "CheckBox")
	t.set_font_size("font_size", "SettingsToggle", 20)
	t.set_type_variation("SettingsButton", "Button")
	t.set_font_size("font_size", "SettingsButton", 18)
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


	# --- Muut näkymät (vaihe 2): samat tyyppinimet kuin vanhassa teemassa, uusi ulkoasu ---
	for v in ["TitleLabel", "InkTitle"]:
		_lab(t, v, _caps(4, 700), N.F_TITLE, N.SEL)
	_lab(t, "InkLabel", null, N.F_BODY, N.TEXT)
	_lab(t, "MutedLabel", null, N.F_NUM, N.MUTED)
	_lab(t, "InkMutedLabel", null, N.F_NUM, N.MUTED)
	t.set_type_variation("HudPlate", "PanelContainer")                   # pieni kehystetty paneeli (kohdekehys, F8)
	t.set_stylebox("panel", "HudPlate", _tex("noir_panel", 12, 14, 10))
	for v in ["Plaque", "PlaqueAlert"]:
		t.set_type_variation(v, "PanelContainer")
	t.set_stylebox("panel", "Plaque", _tex("noir_card", 10, 14, 10))
	t.set_stylebox("panel", "PlaqueAlert", _tex("noir_card_sel", 10, 14, 10))
	t.set_type_variation("Band", "PanelContainer")                       # lyhyt ilmoitus: kevyt, puoliläpinäkyvä
	var band := _tex("noir_band", 6, 12, 4)
	t.set_stylebox("panel", "Band", band)
	t.set_type_variation("Row", "PanelContainer")                        # listarivi (maailmat)
	t.set_stylebox("panel", "Row", _tex("noir_rowbox", 4, 12, 8))
	t.set_type_variation("RowHot", "PanelContainer")
	t.set_stylebox("panel", "RowHot", _tex("noir_rowbox_hot", 4, 12, 8))

	# Tumma painike (varustepaikat): viistetty ruutu; hover/fokus hiillosreunalla. Välilehti: tekstirivi, valittu = pysyvä hiillos
	t.set_type_variation("DarkButton", "Button")
	t.set_stylebox("normal", "DarkButton", _tex("noir_slot", 6, 8, 4))
	for st in ["hover", "pressed", "focus", "hover_pressed"]:
		t.set_stylebox(st, "DarkButton", _tex("noir_rowbox_hot", 4, 8, 4))
	t.set_stylebox("disabled", "DarkButton", _tex("noir_slot", 6, 8, 4, Color(1, 1, 1, 0.5)))
	t.set_color("font_color", "DarkButton", N.TEXT)
	t.set_color("font_hover_color", "DarkButton", N.SEL)
	t.set_color("font_focus_color", "DarkButton", N.SEL)
	t.set_font("font", "DarkButton", body)
	t.set_font_size("font_size", "DarkButton", N.F_NUM)
	t.set_type_variation("TabButton", "Button")
	t.set_type_variation("TabButtonOn", "Button")
	for st in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		t.set_stylebox(st, "TabButtonOn", hot)
	t.set_color("font_color", "TabButtonOn", N.SEL)

	# Palkki: ProgressBar = sama kehys kuin HUD:n palkeissa; täyttö liukumatekstuuri väritettynä
	t.set_stylebox("background", "ProgressBar", _tex("noir_bar_frame", 4, 3, 3))
	t.set_stylebox("fill", "ProgressBar", _tex("noir_bar", 0, 0, 0, N.XP_BAR))
	t.set_constant("outline_size", "ProgressBar", 0)
	t.set_type_variation("BloodBar", "ProgressBar")
	t.set_stylebox("fill", "BloodBar", _tex("noir_bar", 0, 0, 0, N.HP_BAR))

	# Liukusäädin: rata palkin kehys, täyttö pronssi, kahva viistetty neliö
	var trk := _tex("noir_bar_frame", 4, 3, 3)
	t.set_stylebox("slider", "HSlider", trk)
	t.set_stylebox("grabber_area", "HSlider", _tex("noir_bar", 0, 0, 3, N.LINE.lightened(0.25)))
	t.set_stylebox("grabber_area_highlight", "HSlider", _tex("noir_bar", 0, 0, 3, N.MUTED))
	var kn: Texture2D = load("res://assets/ui/noir_knob.png")
	for ic in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(ic, "HSlider", kn)
	t.set_constant("center_grabber", "HSlider", 0)
	t.set_stylebox("focus", "HSlider", StyleBoxEmpty.new())

	# Valintaruutu: viistetty ruutu, valittuna hiillos
	for cb in ["CheckBox", "CheckButton"]:
		for st in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			t.set_stylebox(st, cb, StyleBoxEmpty.new())
		t.set_icon("unchecked", cb, load("res://assets/ui/noir_check_off.png"))
		t.set_icon("checked", cb, load("res://assets/ui/noir_check_on.png"))
		t.set_color("font_color", cb, N.TEXT)
		t.set_color("font_hover_color", cb, N.SEL)
		t.set_color("font_pressed_color", cb, N.TEXT)
		t.set_color("font_hover_pressed_color", cb, N.SEL)
		t.set_color("font_focus_color", cb, N.SEL)
		t.set_constant("h_separation", cb, 12)

	# Vierityspalkki: ohut
	for sb in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb, _flat(Color("0a0806"), N.LINE_D, 0, 0))
		t.set_stylebox("grabber", sb, _flat(N.LINE, N.LINE, 0, 0))
		t.set_stylebox("grabber_highlight", sb, _flat(N.MUTED, N.MUTED, 0, 0))
		t.set_stylebox("grabber_pressed", sb, _flat(N.MUTED, N.MUTED, 0, 0))
	t.set_constant("scrollbar_h_separation", "ScrollContainer", 8)

	# Tekstikenttä
	var le := _flat(N.TRACK, N.LINE, 1, 8)
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("read_only", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", _flat(N.TRACK, N.ACCENT_D, 1, 8))
	t.set_color("font_color", "LineEdit", N.TEXT)
	t.set_color("caret_color", "LineEdit", N.ACCENT)
	t.set_color("selection_color", "LineEdit", Color(N.ACCENT_D, 0.6))
	t.set_color("font_placeholder_color", "LineEdit", N.DIM)

	# Jakaja ja työkaluvihje
	var dv := StyleBoxTexture.new()
	dv.texture = load("res://assets/ui/noir_divider.png")
	dv.texture_margin_top = 6
	dv.texture_margin_bottom = 6
	t.set_stylebox("separator", "HSeparator", dv)
	t.set_constant("separation", "HSeparator", 12)
	t.set_type_variation("InkSeparator", "HSeparator")
	t.set_stylebox("panel", "TooltipPanel", _tex("noir_panel", 12, 10, 6))
	t.set_color("font_color", "TooltipLabel", N.TEXT)
	t.set_font_size("font_size", "TooltipLabel", N.F_NUM)
	t.set_stylebox("panel", "PopupMenu", _tex("noir_panel", 12, 8, 6))
	t.set_stylebox("hover", "PopupMenu", hot)
	t.set_color("font_color", "PopupMenu", N.MUTED)
	t.set_color("font_hover_color", "PopupMenu", N.SEL)

	var err := ResourceSaver.save(t, N.THEME_PATH)
	if err != OK:
		push_error("Noir-teeman tallennus epäonnistui: %d" % err)
