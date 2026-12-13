extends Node3D
## ENDING CINEMATIC — the restored Festival of Wonders. Plays the ending
## conversation in the festival square, then the end credits, then saves the
## post-game state (the hub stays explorable). Skipping still marks the game
## completed and continues to the credits.

var cine: CinematicPlayer


func _ready() -> void:
	var theme: Dictionary = WorldThemes.get_theme(&"hub")
	EnvironmentBuilder.build(self, theme)
	var ground := MeshInstance3D.new()
	ground.mesh = MeshFactory.rounded_cylinder(26.0, 2.0, 0.6, 48)
	ground.position.y = -2.0
	ground.material_override = MaterialLibrary.world(theme["top"], theme["side"], theme["accent"], 0.2)
	add_child(ground)
	var plaza := MeshInstance3D.new()
	plaza.mesh = MeshFactory.rounded_cylinder(10.0, 0.3, 0.12, 40)
	plaza.position.y = -0.25
	plaza.material_override = MaterialLibrary.world(Color("d8c7a8"), Color("9c8a74"), Color("c9b48f"), 0.0)
	add_child(plaza)
	for spec: Array in [["heart_machine", Vector3(0, 0, -7), 0.0], ["house_a", Vector3(-12, 0, -6), 40.0], ["house_b", Vector3(12, 0, -7), -35.0], ["fountain", Vector3(-4, 0, 5), 0.0],
			["market_stall", Vector3(6, 0, 2), -60.0], ["festival_arch", Vector3(0, 0, 12), 180.0], ["tree_round", Vector3(-16, 0, -12), 0.0], ["tree_round", Vector3(16, 0, -12), 0.0],
			["npc_professor_skripac", Vector3(2.5, 0, -1.5), 200.0], ["npc_mayor", Vector3(-2.5, 0, -1.5), 160.0], ["npc_citizen_a", Vector3(-6, 0, 1), 120.0], ["npc_citizen_b", Vector3(6, 0, 0), 230.0], ["npc_citizen_c", Vector3(4, 0, 4), 210.0],
			["boss_director_zero", Vector3(0, 0, -11), 0.0]]:
		var n: Node3D = Props.instance(spec[0], 0.0)
		n.position = spec[1]
		n.rotation.y = deg_to_rad(spec[2])
		if spec[0] == "boss_director_zero":
			n.scale = Vector3(0.7, 0.7, 0.7)
		add_child(n)
	for i: int in 10:
		var a: float = TAU * i / 10.0
		var f: Node3D = Props.instance("flag_pole")
		f.position = Vector3(cos(a) * 14.0, 0, sin(a) * 14.0)
		add_child(f)
	var heroes: Array[Node3D] = []
	for spec: Array in [["res://assets/characters/caki/caki.glb", Vector3(-0.9, 0, 2.5), 180.0], ["res://assets/characters/defko/defko.glb", Vector3(0.9, 0, 2.4), 180.0]]:
		var m: Node3D = (load(spec[0]) as PackedScene).instantiate() as Node3D
		m.position = spec[1]
		m.rotation.y = deg_to_rad(spec[2])
		MaterialLibrary.toonify(m)
		add_child(m)
		heroes.append(m)
		var aps: Array[Node] = m.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty() and (aps[0] as AnimationPlayer).has_animation("idle"):
			(aps[0] as AnimationPlayer).get_animation("idle").loop_mode = Animation.LOOP_LINEAR
			(aps[0] as AnimationPlayer).play("idle")
	cine = CinematicPlayer.new()
	add_child(cine)
	AudioManager.play_music("ending_theme")
	AudioManager.play_ambience("amb_town")
	_run(heroes)


func _run(heroes: Array[Node3D]) -> void:
	await get_tree().process_frame
	cine.play([
		{"apply": func() -> void:
			ProgressionManager.state["game_completed"] = true
			ProgressionManager.save_game()},
		{"cut": [Vector3(0, 18, 26), Vector3(0, 4, -4)]},
		{"fade_in": 1.0},
		{"call": func() -> void: Effects.confetti(Vector3(0, 9, -7), 120)},
		{"orbit": [Vector3(0, 3, -4), 14.0, 6.0, -30.0, 30.0], "t": 5.0},
		{"say": &"ending_01_02"},
		{"cut": [Vector3(0.0, 1.5, 6.5), Vector3(0, 1.0, 2.4)]},
		{"anim": [heroes[1], &"laugh"]},
		{"say": &"ending_03_06"},
		{"anim": [heroes[0], &"celebrate"]},
		{"anim": [heroes[1], &"celebrate"]},
		{"cam": [Vector3(0, 25, 30), Vector3(0, 6, -6)], "t": 4.0},
		{"say": &"ending_07"},
		{"fade_out": 1.0},
	])
	await cine.finished
	SceneManager.change_scene("res://scenes/menus/end_credits.tscn")
