extends SceneTree
## Generoi pelin UI-teeman ui/rpg_theme.tres Kenneyn pakettien pohjista (assets/ui/, kootaan: python -I tools/compose_ui.py).
## Käyttö: tools\godot.cmd --headless --path . -s tools/gen_ui_theme.gd
## Kaikki ulkoasu on tässä teemassa (9-osaiset StyleBoxTexture-pohjat); ruutukohtaista tyylittelyä koodissa vältetään.
## Pohjat: Adventure (täytteet, napit, palkit) + Fantasy UI Borders (reunat, jakaja), Double-resoluutio (ks. docs/decisions.md).

const GOLD := Color(0.95, 0.78, 0.38)
const CREAM := Color(0.96, 0.9, 0.74)
const INK := Color(0.2, 0.12, 0.06)
const INK_HOT := Color(0.45, 0.2, 0.05)
const S := preload("res://ui/ui_style.gd")


func _initialize() -> void:
	_build_theme()
	print("UI-teema generoitu")
	quit()


## 9-osainen pohja: margin = reunan paksuus kuvassa, content = tekstin sisämarginaali.
func _tex(name_v: String, margin: int, content: int, modulate := Color.WHITE, content_v := -1) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/%s.png" % name_v)
	sb.set_texture_margin_all(margin)
	sb.content_margin_left = content
	sb.content_margin_right = content
	sb.content_margin_top = content if content_v < 0 else content_v
	sb.content_margin_bottom = content if content_v < 0 else content_v
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = modulate
	return sb


func _focus() -> StyleBoxTexture:
	var f := _tex("focus", 12, 0)
	f.expand_margin_left = 4
	f.expand_margin_right = 4
	f.expand_margin_top = 4
	f.expand_margin_bottom = 4
	return f


func _label_variation(t: Theme, vname: String, font: Font, size: int, color: Color, outline: int) -> void:
	t.set_type_variation(vname, "Label")
	if font != null:
		t.set_font("font", vname, font)
	if size > 0:
		t.set_font_size("font_size", vname, size)
	t.set_color("font_color", vname, color)
	t.set_constant("outline_size", vname, outline)


func _build_theme() -> void:
	var t := Theme.new()
	# Leipäteksti: tasalevyiset lining-numerot (HP, taso, pisteet asettuvat sarakkeisiin)
	var body := FontVariation.new()
	body.base_font = load(S.BODY_FONT)
	body.opentype_features = {"lnum": 1, "tnum": 1}
	var title: Font = load(S.TITLE_FONT)
	t.default_font = body
	t.default_font_size = S.F_BODY

	# Teksti: kerma tummilla pohjilla, muste pergamentilla
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", Color(0.06, 0.03, 0.01, 0.95))
	t.set_constant("outline_size", "Label", 0)   # ääriviiva vain pelin päällä oleville teksteille (BandLabel, palkkien tekstit)
	_label_variation(t, "TitleLabel", title, S.F_TITLE, GOLD, 0)
	_label_variation(t, "InkLabel", null, 0, INK, 0)
	_label_variation(t, "InkTitle", title, S.F_SUB, Color(0.3, 0.14, 0.05), 0)
	_label_variation(t, "MutedLabel", null, S.F_SMALL, Color(0.78, 0.68, 0.5), 0)
	_label_variation(t, "InkMutedLabel", null, S.F_SMALL, Color(0.4, 0.28, 0.16), 0)
	
	# Paneelit (kaikki 96 px kuvia, 9-osaisia)
	t.set_stylebox("panel", "PanelContainer", _tex("win", 32, 32))      # ikkuna: tumma ruskea, kultainen reuna
	t.set_stylebox("panel", "Panel", _tex("win", 32, 32))
	t.set_type_variation("Card", "PanelContainer")                      # pergamenttikortti
	t.set_stylebox("panel", "Card", _tex("card", 12, 16, Color.WHITE, 12))
	t.set_type_variation("Plaque", "PanelContainer")
	t.set_stylebox("panel", "Plaque", _tex("card", 12, 16, Color.WHITE, 12))
	t.set_type_variation("PlaqueAlert", "PanelContainer")
	t.set_stylebox("panel", "PlaqueAlert", _tex("card_alert", 12, 16, Color.WHITE, 12))
	t.set_type_variation("Slot", "PanelContainer")                      # upotettu tumma paikka (palkin tausta, esinepaikka)
	t.set_stylebox("panel", "Slot", _tex("slot", 8, 8, Color.WHITE, 4))
	t.set_type_variation("HudPlate", "PanelContainer")                  # pysyvät HUD-laatat
	t.set_stylebox("panel", "HudPlate", _tex("plate", 24, 12))
	t.set_type_variation("Band", "PanelContainer")                      # lyhyt ilmoitus: kevyt, puoliläpinäkyvä
	var band := _tex("band", 12, 12, Color.WHITE, 8)
	band.content_margin_bottom = 4   # Alegreyan rivikorkeus jättää alalaitaan ilmaa
	t.set_stylebox("panel", "Band", band)
	t.set_type_variation("Row", "PanelContainer")                       # listarivi (maailmat)
	t.set_stylebox("panel", "Row", _tex("row", 12, 12, Color.WHITE, 8))
	t.set_type_variation("RowHot", "PanelContainer")
	t.set_stylebox("panel", "RowHot", _tex("row_hot", 12, 12, Color.WHITE, 8))

	# Painikkeet: Adventure button_brown (kerma, ruskea reuna) => tumma muste. Tilat: normaali, hover, painettu, fokus (kultakehys), ei käytössä
	t.set_stylebox("normal", "Button", _tex("button_normal", 16, 12, Color.WHITE, 8))
	t.set_stylebox("hover", "Button", _tex("button_hover", 16, 12, Color.WHITE, 8))
	t.set_stylebox("pressed", "Button", _tex("button_pressed", 16, 12, Color.WHITE, 8))
	t.set_stylebox("disabled", "Button", _tex("button_disabled", 16, 12, Color.WHITE, 8))
	t.set_stylebox("focus", "Button", _focus())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", INK_HOT)
	t.set_color("font_pressed_color", "Button", INK_HOT)
	t.set_color("font_focus_color", "Button", INK_HOT)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.34, 0.22))
	t.set_constant("outline_size", "Button", 0)
	t.set_font_size("font_size", "Button", S.F_SUB)
	# Tumma painike (varustepaikat, välilehdet): pienempi, ei kerman väristä; valittu välilehti kultareunaisena
	for vname in ["DarkButton", "TabButton"]:
		t.set_type_variation(vname, "Button")
		t.set_stylebox("normal", vname, _tex("row", 12, 12, Color.WHITE, 8))
		t.set_stylebox("hover", vname, _tex("row_hot", 12, 12, Color.WHITE, 8))
		t.set_stylebox("pressed", vname, _tex("row_on", 12, 12, Color.WHITE, 8))
		t.set_stylebox("disabled", vname, _tex("row", 12, 12, Color(1, 1, 1, 0.5), 8))
		t.set_stylebox("focus", vname, _focus())
		t.set_color("font_color", vname, CREAM)
		t.set_color("font_hover_color", vname, GOLD)
		t.set_color("font_pressed_color", vname, GOLD)
		t.set_color("font_focus_color", vname, GOLD)
		t.set_color("font_disabled_color", vname, Color(0.6, 0.5, 0.36))
	t.set_stylebox("normal", "TabButton", _tex("row", 12, 12, Color.WHITE, 8))
	t.set_type_variation("TabButtonOn", "TabButton")
	t.set_stylebox("normal", "TabButtonOn", _tex("row_on", 12, 12, Color.WHITE, 8))
	t.set_stylebox("hover", "TabButtonOn", _tex("row_on", 12, 12, Color.WHITE, 8))
	t.set_color("font_color", "TabButtonOn", GOLD)
	t.set_font("font", "TabButtonOn", title)

	# Työkaluvihje ja pudotusvalikko
	t.set_stylebox("panel", "TooltipPanel", _tex("plate", 24, 12, Color.WHITE, 8))
	t.set_color("font_color", "TooltipLabel", CREAM)
	t.set_font_size("font_size", "TooltipLabel", S.F_SMALL)
	t.set_stylebox("panel", "PopupMenu", _tex("plate", 24, 12, Color.WHITE, 8))
	t.set_stylebox("hover", "PopupMenu", _tex("row_hot", 12, 8, Color.WHITE, 4))
	t.set_color("font_color", "PopupMenu", CREAM)
	t.set_color("font_hover_color", "PopupMenu", GOLD)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(st, "OptionButton", t.get_stylebox(st, "Button"))
	t.set_color("font_color", "OptionButton", INK)

	# Valintaruutu
	t.set_icon("unchecked", "CheckBox", load("res://assets/ui/check_off.png"))
	t.set_icon("checked", "CheckBox", load("res://assets/ui/check_on.png"))
	for cb in ["CheckBox", "CheckButton"]:
		for st in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
			t.set_stylebox(st, cb, StyleBoxEmpty.new())
		t.set_icon("unchecked", cb, load("res://assets/ui/check_off.png"))
		t.set_icon("checked", cb, load("res://assets/ui/check_on.png"))
		t.set_color("font_color", cb, CREAM)
		t.set_color("font_hover_color", cb, GOLD)
		t.set_color("font_pressed_color", cb, CREAM)
		t.set_color("font_hover_pressed_color", cb, GOLD)
		t.set_color("font_focus_color", cb, GOLD)
		t.set_constant("h_separation", cb, S.SP3)
		t.set_stylebox("focus", cb, _focus())
	t.set_color("font_color", "CheckBox", CREAM)
	t.set_constant("h_separation", "CheckBox", S.SP3)
	t.set_stylebox("focus", "CheckBox", _focus())
	t.set_stylebox("focus", "HSlider", _focus())

	# Palkit: tausta = Slot-pohja, täyttö = valkoinen palkki (väri koodista modulate_colorilla)
	t.set_stylebox("background", "ProgressBar", _tex("slot", 8, 0))
	t.set_stylebox("fill", "ProgressBar", _tex("bar_fill_small", 6, 0, GOLD))
	t.set_type_variation("BloodBar", "ProgressBar")
	t.set_stylebox("fill", "BloodBar", _tex("bar_fill_small", 6, 0, Color(0.8, 0.14, 0.1)))

	# Liukusäädin: rata Slot-pohjalla, täyttö kultaa, kahva Adventure-nappi
	var track := _tex("slot", 10, 4)
	track.content_margin_top = 12
	track.content_margin_bottom = 12
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", _tex("bar_fill_small", 12, 8, Color(0.8, 0.58, 0.22)))
	t.set_stylebox("grabber_area_highlight", "HSlider", _tex("bar_fill_small", 12, 8, GOLD))
	var knob: Texture2D = load("res://assets/ui/knob.png")
	for ic in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(ic, "HSlider", knob)
	t.set_constant("center_grabber", "HSlider", 0)

	# Vierityspalkki
	t.set_stylebox("scroll", "VScrollBar", _tex("slot", 8, 0))
	for g in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var gb := _tex("scroll_grab", 8, 0, Color.WHITE if g == "grabber" else Color(1.12, 1.08, 1.0))
		t.set_stylebox(g, "VScrollBar", gb)
	t.set_constant("scrollbar_h_separation", "ScrollContainer", 6)

	# Tekstikenttä
	t.set_stylebox("normal", "LineEdit", _tex("slot", 8, 12, Color.WHITE, 8))
	t.set_stylebox("focus", "LineEdit", _tex("row_hot", 12, 12, Color.WHITE, 8))
	t.set_stylebox("read_only", "LineEdit", _tex("slot", 8, 12, Color.WHITE, 8))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("selection_color", "LineEdit", Color(0.62, 0.45, 0.2, 0.7))

	# Jakaja: Fantasy Borders (viiva vaalenee vasemmalle, koriste oikealla)
	var div := StyleBoxTexture.new()
	div.texture = load("res://assets/ui/divider.png")
	div.texture_margin_right = 68
	div.content_margin_top = 14
	div.content_margin_bottom = 14
	div.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	t.set_stylebox("separator", "HSeparator", div)
	t.set_constant("separation", "HSeparator", S.SP5)
	t.set_type_variation("InkSeparator", "HSeparator")
	var divi := div.duplicate() as StyleBoxTexture
	divi.texture = load("res://assets/ui/divider_ink.png")
	t.set_stylebox("separator", "InkSeparator", divi)

	var err := ResourceSaver.save(t, "res://ui/rpg_theme.tres")
	if err != OK:
		push_error("Theme-resurssin tallennus epäonnistui: %d" % err)
