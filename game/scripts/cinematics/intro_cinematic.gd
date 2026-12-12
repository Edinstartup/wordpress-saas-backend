extends Node3D
## OPENING CINEMATIC — the Festival of Wonders. Professor Škripac automates
## the festival, Defko presses the button, the Heart of Imagination cracks,
## houses float away and reality shatters; the energy bond links the heroes.
## Skipping still applies the story flag and continues to the hub.

var cine: CinematicPlayer
var caki: Node3D
var defko: Node3D
var prof: Node3D
var machine: Node3D
var houses: Array[Node3D] = []
var _env: Environment
var _beam: MeshInstance3D


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if DisplayServer.get_name() != "headless" else Input.MOUSE_MODE_VISIBLE
	var theme: Dictionary = WorldThemes.get_theme(&"hub")
	var r: Dictionary = EnvironmentBuilder.build(self, theme)
	_env = r["env"]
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
	machine = _prop("heart_machine", Vector3(0, 0, -7), 0.0, 1.0)
	for spec: Array in [["house_a", Vector3(-12, 0, -6), 40.0], ["house_b", Vector3(12, 0, -7), -35.0], ["house_a", Vector3(-15, 0, 4), 80.0], ["house_b", Vector3(15, 0, 3), -90.0], ["workshop_building", Vector3(0, 0, -20), 0.0]]:
		houses.append(_prop(spec[0], spec[1], spec[2], 1.0))
	for spec: Array in [["market_stall", Vector3(6, 0, 2), -60.0], ["market_stall", Vector3(-7, 0, 1), 70.0], ["fountain", Vector3(-4, 0, 5), 0.0], ["street_lamp", Vector3(4, 0, 6), 0.0], ["flag_pole", Vector3(8, 0, -3), 0.0], ["flag_pole", Vector3(-8, 0, -3), 0.0], ["tree_round", Vector3(-18, 0, -12), 0.0], ["tree_round", Vector3(18, 0, -14), 30.0], ["festival_arch", Vector3(0, 0, 12), 180.0]]:
		_prop(spec[0], spec[1], spec[2], 1.0)
	var b: Node3D = _prop("banner_string", Vector3(-7, 4.0, -3), 0.0, 1.0)
	b.scale = Vector3(2.3, 1, 1)
	# Crowd
	for i: int in 7:
		var a: float = -0.9 + i * 0.3
		var m: String = ["npc_citizen_a", "npc_citizen_b", "npc_citizen_c", "npc_mayor"][i % 4]
		var c: Node3D = _prop(m, Vector3(sin(a) * 9.0, 0, cos(a) * 9.0 - 1.0), rad_to_deg(a) + 180.0, 1.0)
		c.set_meta(&"crowd", true)
	prof = _prop("npc_professor_skripac", Vector3(1.5, 0, -2.8), 200.0, 1.0)
	caki = _hero("res://assets/characters/caki/caki.glb", Vector3(-1.2, 0, 2.5), 160.0)
	defko = _hero("res://assets/characters/defko/defko.glb", Vector3(1.4, 0, 1.0), 200.0)
	# Big red button pedestal near the professor.
	var ped := MeshInstance3D.new()
	ped.mesh = MeshFactory.rounded_cylinder(0.35, 1.0, 0.08)
	ped.material_override = MaterialLibrary.toon(Color("5a4a6a"))
	ped.position = Vector3(2.2, 0, 0.0)
	add_child(ped)
	var btn := MeshInstance3D.new()
	btn.mesh = MeshFactory.rounded_cylinder(0.25, 0.15, 0.06)
	btn.material_override = MaterialLibrary.toon(Color("ff3b30"), 0.8)
	btn.position = Vector3(2.2, 1.0, 0.0)
	add_child(btn)
	_beam = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.8
	cyl.bottom_radius = 1.6
	cyl.height = 60.0
	_beam.mesh = cyl
	_beam.material_override = MaterialLibrary.energy(Color("8e6cff"), Color("3ef2ff"), 2.0, 0.9)
	_beam.position = Vector3(0, 30, -7)
	_beam.visible = false
	add_child(_beam)
	cine = CinematicPlayer.new()
	add_child(cine)
	AudioManager.play_music("hub_festival")
	AudioManager.play_ambience("amb_town")
	call_deferred("_run")


func _prop(n: String, p: Vector3, rot: float, s: float) -> Node3D:
	var node: Node3D = Props.instance(n, 0.0)
	node.position = p
	node.rotation.y = deg_to_rad(rot)
	node.scale = Vector3.ONE * s
	add_child(node)
	return node


func _hero(path: String, p: Vector3, rot: float) -> Node3D:
	if not ResourceLoader.exists(path):
		return _prop("crate", p, rot, 1.0)
	var m: Node3D = (load(path) as PackedScene).instantiate() as Node3D
	m.position = p
	m.rotation.y = deg_to_rad(rot)
	MaterialLibrary.toonify(m)
	add_child(m)
	var aps: Array[Node] = m.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var ap := aps[0] as AnimationPlayer
		if ap.has_animation("idle"):
			ap.get_animation("idle").loop_mode = Animation.LOOP_LINEAR
			ap.play("idle")
		ap.animation_finished.connect(func(_n: StringName) -> void:
			if ap.has_animation("idle"):
				ap.play("idle", 0.3))
	return m


func _run() -> void:
	var steps: Array = [
		{"cut": [Vector3(0, 14, 26), Vector3(0, 3, -4)]},
		{"fade_in": 1.0},
		{"cam": [Vector3(6, 6, 16), Vector3(0, 3, -6)], "t": 4.0},
		{"say": &"intro_01_02"},
		{"cut": [Vector3(4.5, 2.2, 3.0), Vector3(1.5, 1.6, -2.8)]},
		{"call": func() -> void: _wiggle(prof)},
		{"say": &"intro_03"},
		{"cut": [Vector3(4.2, 1.6, 2.6), Vector3(2.0, 1.0, 0.4)]},
		{"move": [defko, Vector3(2.0, 0, 0.7)], "t": 1.2, "await": true},
		{"anim": [defko, &"interact"]},
		{"wait": 0.4},
		{"sfx": "button_press"},
		{"wait": 0.4},
		{"call": _crack},
		{"shake": [1.0, 2.0]},
		{"sfx": "reality_crack"},
		{"cam": [Vector3(0, 9, 18), Vector3(0, 5, -7)], "t": 2.0},
		{"call": _float_houses},
		{"sfx": "explosion_magic"},
		{"wait": 2.2},
		{"cut": [Vector3(0.4, 1.4, 5.8), Vector3(0.0, 1.0, 1.5)]},
		{"anim": [caki, &"surprise"]},
		{"say": &"intro_04_08"},
		{"cam": [Vector3(0, 30, 30), Vector3(0, 10, -10)], "t": 3.0},
		{"say": &"intro_09"},
		{"call": _bond},
		{"cut": [Vector3(0.2, 1.2, 4.6), Vector3(0.2, 1.0, 1.5)]},
		{"anim": [caki, &"switch_reaction"]},
		{"anim": [defko, &"switch_reaction"]},
		{"say": &"intro_bond"},
		{"anim": [defko, &"celebrate"]},
		{"wait": 0.8},
		{"apply": func() -> void:
			ProgressionManager.set_flag(&"intro_done")
			ProgressionManager.save_game()},
		{"fade_out": 0.8},
	]
	cine.play(steps)
	var skipped: bool = await cine.finished
	GameManager.enter_level(&"hub")


func _wiggle(n: Node3D) -> void:
	var t: Tween = create_tween().set_loops(4)
	t.tween_property(n, "rotation:z", 0.08, 0.15)
	t.tween_property(n, "rotation:z", -0.08, 0.15)


func _crack() -> void:
	_beam.visible = true
	_beam.scale = Vector3(0.1, 1, 0.1)
	create_tween().tween_property(_beam, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK)
	Effects.shockwave(machine.global_position + Vector3.UP, 14.0, Color(0.7, 0.5, 1.0, 0.9))
	Effects.confetti(machine.global_position + Vector3.UP * 6.0, 80)
	var t: Tween = create_tween()
	t.tween_property(_env, "adjustment_saturation", 1.6, 0.4)
	t.tween_property(_env, "adjustment_saturation", 1.08, 1.5)
	for c: Node in get_children():
		if c is Node3D and (c as Node3D).has_meta(&"crowd"):
			var n := c as Node3D
			var tw: Tween = create_tween()
			tw.tween_property(n, "position:y", 0.6, 0.15)
			tw.tween_property(n, "position:y", 0.0, 0.2)


func _float_houses() -> void:
	for i: int in houses.size():
		var h: Node3D = houses[i]
		var tw: Tween = create_tween().set_parallel(true)
		tw.tween_property(h, "position:y", 12.0 + i * 4.0, 4.0 + i * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(h, "rotation", h.rotation + Vector3(randf_range(-0.6, 0.6), randf_range(-1, 1), randf_range(-0.6, 0.6)), 4.5)


func _bond() -> void:
	for n: Node3D in [caki, defko]:
		Effects.sparkle(n.global_position + Vector3.UP, Color(0.6, 0.9, 1.0), 30)
	AudioManager.play_sfx("switch_character")
