class_name BandLabel
extends PanelContainer
## Kevyt nauha lyhyille ilmoituksille (kehotteet, vihjeet, järjestelmäviestit, tekstitykset): tumma, puoliläpinäkyvä pohja, joka ei peitä peliä.
## Täysi pergamenttipaneeli (OrnatePanel) on valikoille ja ikkunoille. Nauha piilottaa itsensä, kun teksti on tyhjä (hide_when_empty).

var label: Label
var hide_when_empty := true
var text: String:
	set(v):
		text = v
		if label != null:
			label.text = v
		if hide_when_empty:
			visible = v != ""
	get:
		return label.text if label != null else text


func _init(font_size := 17, color := UiStyle.TEXT, alpha := 0.58, wrap_width := 0.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", band_style(alpha))
	label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("outline_size", 2)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wrap_width > 0.0:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = wrap_width
	add_child(label)


static func band_style(alpha := 0.58) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.03, 0.025, alpha)
	s.set_corner_radius_all(6)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s
