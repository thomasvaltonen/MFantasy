class_name ArmHide
extends SkeletonModifier3D
## Kädet pois näkyvistä viitan alla: olkavarren luu kutistetaan olemattomiin animaation päälle. `shown` > 0 palauttaa ne.

var bones: PackedInt32Array = []
var shown := 0.0   ## 0 = piilossa, 1 = näkyvissä


func _process_modification_with_delta(_delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or shown >= 1.0:
		return
	for b in bones:
		sk.set_bone_pose_scale(b, sk.get_bone_pose_scale(b) * maxf(shown, 0.001))
