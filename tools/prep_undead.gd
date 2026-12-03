extends SceneTree
## r1:n epäkuolleet (KayKit Character Pack: Skeletons 1.0, CC0; kopio kansiossa assets/monsters/undead/). Mallien omat animaatiot
## (KayKit-luuranko) käytetään sellaisinaan; aseet kiinnitetään luihin handslot.r / handslot.l (KayKitin aseet on mallinnettu
## niin, että ne istuvat käsipaikkaan sellaisinaan). Tallentaa kohtaukset assets/generated/undead/<laji>.scn.
## Käyttö: tools\godot.cmd --headless --path . -s tools/prep_undead.gd   (aja --import ensin)
const SRC := "res://assets/monsters/undead/"
const OUT := "res://assets/generated/undead/"
## malli -> [oikean käden ase, vasemman käden ase]
const KIT := {
	"Skeleton_Minion": ["Skeleton_Blade", ""],
	"Skeleton_Warrior": ["Skeleton_Axe", "Skeleton_Shield_Large_A"],
	"Skeleton_Rogue": ["Skeleton_Blade", "Skeleton_Blade"],
	"Skeleton_Mage": ["Skeleton_Staff", ""],
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for model in KIT:
		var inst := (load(SRC + str(model) + ".glb") as PackedScene).instantiate() as Node3D
		var sk := inst.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var hands: Array = KIT[model]
		for i in 2:
			if str(hands[i]) == "":
				continue
			var ba := BoneAttachment3D.new()
			ba.name = "HandR" if i == 0 else "HandL"
			ba.bone_name = "handslot.r" if i == 0 else "handslot.l"
			sk.add_child(ba)
			var w := (load(SRC + str(hands[i]) + ".gltf") as PackedScene).instantiate() as Node3D
			w.name = str(hands[i])
			ba.add_child(w)
		_own(inst, inst)
		var ps := PackedScene.new()
		ps.pack(inst)
		var out: String = OUT + str(model).to_lower() + ".scn"
		ResourceSaver.save(ps, out)
		print("undead scene ", out)
	quit()


func _own(n: Node, owner_node: Node) -> void:
	for c in n.get_children():
		c.owner = owner_node
		c.scene_file_path = ""
		_own(c, owner_node)
