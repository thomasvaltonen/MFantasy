class_name FlatOutdoor
extends Outdoor
## Tasainen näyttämö ulkoalueen rakennetuille kohteille ilman maastoa (intron alkuosa): maa on solmun omalla korkeudella kaikkialla (globaali y).
## Käyttö: `cfg = {"route": {"points": [[x, z], ...]}}` (sisäänkäynti kohti reitin ensimmäistä pistettä), sitten `build_ember_camp(keskipiste)`.

func ground_at(x: float, z: float) -> Variant:
	return Vector3(x, global_position.y if is_inside_tree() else 0.0, z)


func build_ember_camp(center: Vector2) -> void:
	_site_ember_camp(center)
