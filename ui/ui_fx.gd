class_name UiFx
extends RefCounted
## UI:n liike, ääni ja syvyys yhdessä paikassa: paneelin avaus/sulku (häivytys, 0,18 s ease-out), painikkeiden hover ja äänet, paneelin varjo.
## Äänitunnukset (ui_hover, ui_click, ui_open, ui_close, ui_error, ui_reward) ovat tulossa: `Sfx.play` ohittaa puuttuvat tunnukset hiljaa (lista: docs/ui_sounds.md).

const OPEN_T := 0.18
const HOVER_T := 0.12


## Paneelin avaus: häivytys ja pieni skaalaus keskeltä (toimii myös pausen aikana).
static func open(c: Control) -> void:
	if c == null or not c.is_inside_tree():
		return
	Sfx.play("ui_open")
	c.modulate.a = 0.0
	c.pivot_offset = c.size * 0.5
	c.scale = Vector2(0.97, 0.97)
	var tw := c.create_tween().set_parallel(true).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(c, "modulate:a", 1.0, OPEN_T).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(c, "scale", Vector2.ONE, OPEN_T).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## Paneelin sulku: lyhyt häivytys, sitten poisto.
static func close(c: Control, free_after := true) -> void:
	if c == null or not is_instance_valid(c):
		return
	Sfx.play("ui_close")
	var tw := c.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(c, "modulate:a", 0.0, HOVER_T).set_ease(Tween.EASE_OUT)
	if free_after:
		tw.tween_callback(c.queue_free)
	else:
		tw.tween_callback(func() -> void: c.visible = false)


## Pehmeä varjo paneelin alle (sisarsolmuna, seuraa paneelia). Ei tehdä Containerin lapselle.
static func shadow(panel: Control) -> void:
	var parent := panel.get_parent()
	if parent == null or parent is Container:
		return
	var sh := NinePatchRect.new()
	sh.texture = load("res://assets/ui/shadow.png")
	for m in ["left", "right", "top", "bottom"]:
		sh.set("patch_margin_" + m, 36)
	sh.modulate = Color(1, 1, 1, 0.55)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(sh)
	parent.move_child(sh, panel.get_index())
	# heikot viittaukset: lambda ei saa pitää vapautettua solmua kiinni (muuten moottori tulostaa virheen)
	var pw: WeakRef = weakref(panel)
	var sw: WeakRef = weakref(sh)
	var sync := func() -> void:
		var p: Control = pw.get_ref() as Control
		var sd: Control = sw.get_ref() as Control
		if p == null or sd == null:
			return
		sd.position = p.position - Vector2(28, 20)
		sd.size = p.size + Vector2(56, 56)
		sd.visible = p.visible
		sd.modulate.a = 0.55 * p.modulate.a
		sd.scale = p.scale
		sd.pivot_offset = p.pivot_offset + Vector2(28, 20)
	panel.item_rect_changed.connect(sync)
	panel.visibility_changed.connect(sync)
	panel.tree_exiting.connect(func() -> void:
		var sd: Node = sw.get_ref() as Node
		if sd != null:
			sd.queue_free())
	sync.call_deferred()


## Painikkeiden hover/klikki/virhe-äänet ja hienovarainen hover-vaalennus kaikille `root`:n alla (myös myöhemmin lisättäville).
static func watch(root: Control) -> void:
	for b in root.find_children("*", "BaseButton", true, false):
		_wire(b)
	var tree := root.get_tree()
	var handler := func(n: Node) -> void:
		if n is BaseButton and root.is_ancestor_of(n):
			_wire(n)
	tree.node_added.connect(handler)
	root.tree_exiting.connect(func() -> void: tree.node_added.disconnect(handler))


static func _wire(b: Node) -> void:
	if b.has_meta("ui_fx") or not (b is BaseButton):
		return
	b.set_meta("ui_fx", true)
	var btn := b as BaseButton
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			Sfx.play("ui_hover", 0.05)
			_tint(btn, Color(1.06, 1.05, 1.0)))
	btn.mouse_exited.connect(func() -> void: _tint(btn, Color.WHITE))
	btn.pressed.connect(func() -> void: Sfx.play("ui_click", 0.05))
	btn.gui_input.connect(func(ev: InputEvent) -> void:
		if btn.disabled and ev is InputEventMouseButton and ev.pressed:
			Sfx.play("ui_error", 0.2))


static func _tint(c: Control, col: Color) -> void:
	var tw := c.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(c, "self_modulate", col, HOVER_T).set_ease(Tween.EASE_OUT)
