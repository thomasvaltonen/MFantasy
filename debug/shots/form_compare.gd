extends Node3D
## Pelaajan muodot rinnakkain samassa mittakaavassa ja samassa animaatiossa (pelin oma `_play`-vastaavuus), korkeusviivat 0,25 m välein.
## Käyttö: godot --path . debug/shots/form_compare.tscn -- <kuvan-etuliite> [muodot pilkulla] [animaatio:hetki pilkulla] [kuvan korkeus m]
## Animaatiot ovat loogisia nimiä (idle, jog, ...); muodoton muoto (heikko goblin) käyttää goblin-rigin vastaavaa klippiä.

const RIG := {"idle": "Idle", "walk": "Walk", "jog": "Jog_Fwd", "sprint": "Sprint", "crouch": "Crouch_Fwd", "crouch_idle": "Crouch_Idle",
	"telegraph": "Sword_Attack", "punch": "Punch_Cross", "hit": "Hit_Chest", "death": "Death01", "swim": "Jog_Fwd", "swim_idle": "Idle", "roll": "Roll", "interact": "Interact"}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: PackedStringArray = (a[1] if a.size() > 1 else "goblin_weak,goblin_brute,goblin_shadow,goblin_spore").split(",")
	var shots: PackedStringArray = (a[2] if a.size() > 2 else "idle:0.5").split(",")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.32, 0.33, 0.36)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.78)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	for i in 9:
		var line := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(20, 0.006, 0.006)
		line.mesh = bm
		line.position = Vector3(0, i * 0.25, -1.2)
		add_child(line)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var n := ids.size()
	var players: Array = []
	for i in n:
		var form: Dictionary = DataDB.forms[ids[i]]
		var holder := Node3D.new()
		add_child(holder)
		if form.has("model"):
			var em := EnemyModel.for_form(form)
			holder.add_child(em.root)
			players.append(em)
		else:
			var rig := GoblinRig.create()
			holder.add_child(rig)
			GoblinRig.apply_appearance(rig, form["appearance"], 0.62)
			GoblinRig.set_posture(rig, Posture.for_form(ids[i]), true)
			players.append(rig)
		holder.position.x = (i - (n - 1) * 0.5) * 1.3
	for shot in shots:
		var p: PackedStringArray = shot.split(":")
		var at := float(p[1]) if p.size() > 1 else 0.5
		for item in players:
			var ap: AnimationPlayer
			if item is EnemyModel:
				var em := item as EnemyModel
				var logical := p[0]
				if not em.has_anim(logical):
					logical = {"crouch_idle": "idle", "crouch": "walk", "punch": "telegraph", "roll": "sprint", "interact": "idle"}.get(logical, logical)
				em.play(logical, 1.0, 0.0, true)
				ap = em.ap
			else:
				ap = GoblinRig.anim_player(item)
				ap.play(str(RIG.get(p[0], p[0])), 0.0)
			ap.seek(minf(at, ap.current_animation_length), true)
			ap.speed_scale = 0.0
		for view in [["front", 0.0], ["side", PI * 0.5], ["back", PI]]:
			for item in players:
				var root: Node3D = (item as EnemyModel).root if item is EnemyModel else item
				(root.get_parent() as Node3D).rotation.y = view[1]
			cam.size = float(a[3]) if a.size() > 3 else maxf(2.4, n * 1.3 * 9.0 / 16.0)
			cam.position = Vector3(0, cam.size * 0.5 - 0.15, 6.0)
			cam.rotation = Vector3.ZERO
			if view[0] == "front":
				cam.position.z = -6.0
				cam.rotation.y = PI
			for _i in 6:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			DirAccess.make_dir_recursive_absolute(str("%s_%s_%s.png" % [a[0], p[0], view[0]]).get_base_dir())   # output folders under debug/output are created on demand
			get_viewport().get_texture().get_image().save_png("%s_%s_%s.png" % [a[0], p[0], view[0]])
	get_tree().quit()
