class_name BandLabel
extends PanelContainer
## Kevyt nauha lyhyille ilmoituksille (kehotteet, vihjeet, järjestelmäviestit, tekstitykset): teeman "Band"-pohja (kevyt, puoliläpinäkyvä), joka ei peitä peliä.
## Ikkunat ja valikot käyttävät teeman ikkunapohjaa (PanelContainer). Nauha piilottaa itsensä, kun teksti on tyhjä (hide_when_empty).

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


func _init(font_size := UiStyle.F_BODY, color := UiStyle.TEXT, alpha := 0.58, wrap_width := 0.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"Band"
	self_modulate = Color(1, 1, 1, clampf(alpha * 1.45, 0.4, 1.0))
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


func use_notice_text_size() -> void:
	var base_size := label.get_theme_font_size("font_size")
	_apply_notice_text_size(base_size)
	Events.notice_text_size_changed.connect(_apply_notice_text_size.bind(base_size))


func _apply_notice_text_size(base_size: int) -> void:
	var scale_factor := 1.25 if Settings.get_value("larger_notice_text") >= 0.5 else 1.0
	label.add_theme_font_size_override("font_size", roundi(base_size * scale_factor))
