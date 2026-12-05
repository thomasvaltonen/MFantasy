class_name GlowSpot
extends OmniLight3D
## Pehmeä valo hehkusieniryppään päällä (itse sienet ovat tavallisia syötäviä `glow_mushroom`-esineitä). Himmenee pois, kun ryväs on syöty.

const ITEM := "glow_mushroom"
var _t := 0.0


func _ready() -> void:
	add_to_group("glow_spots")
	light_color = Color(0.4, 0.95, 0.65)
	light_energy = 1.4
	omni_range = 7.0
	shadow_enabled = false


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	var left := 0
	for n in get_tree().get_nodes_in_group("pickups"):
		var pk := n as Pickup
		if pk != null and pk.item_id == ITEM and not pk.is_queued_for_deletion() and Vector2(pk.global_position.x - global_position.x, pk.global_position.z - global_position.z).length() < 1.6:
			left += 1
	var target := 1.4 * clampf(float(left) / 3.0, 0.0, 1.0)
	create_tween().tween_property(self, "light_energy", target, 0.9)
