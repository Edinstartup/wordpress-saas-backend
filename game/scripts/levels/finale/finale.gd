extends LevelBase
## FINAL CONFRONTATION — inside the fractured HEART OF IMAGINATION.
## Phase 1: environmental navigation — light three imagination points, each
##          needing a different skill (grapple, slam plate, companion launch).
## Phase 2: reality shifts — Director Zero flips the platforms between two
##          layouts every few seconds while the partner holds the anchor
##          plates and the player climbs to the reality anchor.
## Phase 3: Director Zero — protect the Heart by lighting its two nodes
##          (Defko slam + Ćaki lever); his shield drops and imagination orbs
##          can strike him. Three hits restore imagination → ending.
## Checkpoints between phases; unique soundtrack; environmental transformation.

var zero: Boss
var _phase: int = 0
var _p1_points: Array = []
var _shift_a: Array = []
var _shift_b: Array = []
var _shift_on: bool = false
var _node_slam: PressurePlate
var _node_lever: Lever
var _heart: MeshInstance3D
var _ending: bool = false
var _env_tween: Tween


func build(k: LevelKit) -> void:
	var pearl := Color("f4f0ff")
	var violet := Color("8e6cff")
	var cyan := Color("3ef2ff")
	var gold := Color("ffd35c")
	var deep := Color("5a3a9a")
	# ======================= PHASE 1 — the three imagination points =====================
	k.slab(Vector3(0, 0, 0), Vector2(26, 22), 3.0, {"top": pearl, "side": violet})
	k.spawn(Vector3(0, 0, 8), Vector3(0, 0, -1))
	k.hint(Vector3(0, 0, 6), Vector3(10, 3, 4), "HINT_FINALE_P1", 7.0)
	for p: Vector3 in [Vector3(-10, 0, 8), Vector3(10, 0, 8), Vector3(-11, 0, -8), Vector3(11, 0, -8)]:
		k.prop("gravity_crystal", p, randf() * 360.0, 1.6)
	# Point A: grapple to the floating shard (Ćaki).
	k.anchor(Vector3(-9, 7.5, -2))
	k.slab(Vector3(-12, 5.5, -4), Vector2(4, 4), 1.0, {"top": cyan, "side": deep})
	_p1_points.append(_point(k, Vector3(-12, 5.5, -4), cyan))
	# Point B: Defko slams the plate that raises the pylon.
	var slam_b: PressurePlate = k.slam_plate(Vector3(10, 0, 2))
	var pylon_b: PoweredMover = k.mover(Vector3(10, -1.5, -4), Vector3(3, 3, 3), Vector3(0, 3.0, 0), {"top": gold, "side": deep})
	k.puzzle("pylon_b", &"all", [slam_b], [pylon_b], {})
	var pb := _point(k, Vector3(10, 0, -4), gold)
	pylon_b.add_child.call_deferred(pb)
	pb.position = Vector3(0, 1.5, 0)
	_p1_points.append(pb)
	# Point C: companion launch to the high shard.
	k.launch_pad(Vector3(0, 0, -6), Vector3(0, 7.0, -5.0))
	k.slab(Vector3(0, 7.0, -11), Vector2(4, 4), 1.0, {"top": violet, "side": deep})
	_p1_points.append(_point(k, Vector3(0, 7.0, -11), violet))
	var p1_bridge: PoweredMover = k.bridge(Vector3(0, -0.25, -17), Vector3(4, 0.5, 8.4))
	var p1: PuzzleController = k.puzzle("phase1", &"all", _p1_points, [p1_bridge], {"celebrate": true})
	p1.solved_changed.connect(func(on: bool) -> void:
		if on:
			_on_phase1_done())
	k.route_point(Vector3(0, 0, -6))
	# ======================= PHASE 2 — reality shifts =====================================
	k.slab(Vector3(0, 0, -27), Vector2(18, 12), 3.0, {"top": pearl, "side": violet})
	k.route_point(Vector3(0, 0, -17), &"puzzle", "phase 1 bridge")
	k.route_point(Vector3(0, 0, -27))
	k.checkpoint(Vector3(-5, 0, -23), 180)
	var hold_a: PressurePlate = k.plate(Vector3(-6, 0, -28), 1.0)
	var hold_b: PressurePlate = k.plate(Vector3(6, 0, -28), 3.0)
	k.hint(Vector3(0, 0, -25), Vector3(10, 3, 4), "HINT_FINALE_P2", 7.0)
	# Two interleaved layouts of steps up to the reality anchor (y 9).
	for i: int in 6:
		var y: float = 1.25 + i * 1.35
		var z: float = -34.0 - i * 2.6
		var xa: float = -3.0 if i % 2 == 0 else 3.0
		_shift_a.append(k.mover(Vector3(xa, y - 0.25, z), Vector3(3, 0.5, 2.6), Vector3.ZERO, {"appear": true, "top": cyan, "side": deep, "powered": true}))
		_shift_b.append(k.mover(Vector3(-xa, y - 0.25, z - 1.3), Vector3(3, 0.5, 2.6), Vector3.ZERO, {"appear": true, "top": gold, "side": deep}))
		k.spark(Vector3(xa, y, z))
	k.slab(Vector3(0, 9.4, -52), Vector2(8, 6), 1.0, {"top": pearl, "side": violet})
	var reality_anchor: ActivationPoint = _point(k, Vector3(0, 9.4, -53), gold)
	var p2_lift: MovingPlatform = k.moving(Vector3(7, -0.3, -32), Vector3(3, 0.6, 3), [Vector3(0, 9.7, -18)], 2.5, {"powered": false, "wait": 2.0, "top": gold, "side": deep})
	var p2: PuzzleController = k.puzzle("phase2", &"all", [reality_anchor], [p2_lift], {"celebrate": true})
	p2.solved_changed.connect(func(on: bool) -> void:
		if on:
			_on_phase2_done())
	k.route_point(Vector3(0, 9.4, -52), &"puzzle", "reality shift steps")
	# ======================= PHASE 3 — Director Zero at the Heart =========================
	k.slab(Vector3(0, 9.4, -70), Vector2(30, 30), 3.0, {"top": pearl, "side": violet})
	k.route_point(Vector3(0, 9.4, -60))
	k.checkpoint(Vector3(0, 9.4, -57), 180)
	_heart = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 2.4
	s.height = 4.8
	_heart.mesh = s
	_heart.material_override = MaterialLibrary.energy(violet, gold, 1.0, 0.9)
	_heart.position = Vector3(0, 17, -80)
	k.decor_root.add_child(_heart)
	k.prop("heart_machine", Vector3(0, 9.4, -82), 0, 1.6, Vector3(7, 12, 7))
	_node_slam = k.slam_plate(Vector3(-9, 9.4, -70))
	_node_lever = k.lever(Vector3(9, 9.4, -70), -90, {"complex": true, "timed": true, "duration": 8.0})
	var heart_nodes: PuzzleController = k.puzzle("heart_nodes", &"all", [_node_slam, _node_lever], [], {"latch": false, "celebrate": false, "signal_only": true})
	heart_nodes.solved_changed.connect(func(on: bool) -> void:
		if on and zero != null and not zero.is_defeated:
			EventBus.tutorial_hint.emit(tr("HINT_FINALE_P3"), 3.0)
			await zero.open_window(7.0)
			_node_slam.reset_input()
			_node_lever.reset_input())
	for i: int in 4:
		var a: float = TAU * i / 4.0
		var l: Liftable = k.liftable(Vector3(cos(a) * 11.0, 9.4, -70 + sin(a) * 11.0), 0, gold, &"ammo", "spark")
		l.explosive = true
		l.box_size = Vector3(0.7, 0.7, 0.7)
	k.heart(Vector3(-12, 9.4, -60))
	k.heart(Vector3(12, 9.4, -60))
	zero = Boss.new()
	zero.boss_id = &"director_zero"
	zero.arena_radius = 13.0
	zero.arena_center = Vector3(0, 9.4, -70)
	zero.position = Vector3(0, 9.4, -76)
	k.gameplay_root.add_child(zero)
	zero.defeated.connect(_on_zero_defeated)
	k.camera_zone(Vector3(0, 9.4, -70), Vector3(30, 12, 30), 8.0, NAN, NAN, zero)
	k.sparks_ring(Vector3(0, 9.4, -70), 6.0, 10)
	# Scenery: fractured dimension shards orbiting the Heart.
	for i: int in 12:
		var a: float = TAU * i / 12.0
		k.prop(["lollipop_tree", "gear_large", "coral_a", "city_block_building", "tree_round", "smokestack"][i % 6], Vector3(cos(a) * 34.0, randf_range(-6, 22), -40 + sin(a) * 34.0), randf() * 360.0, 1.4)


func _point(k: LevelKit, pos: Vector3, color: Color) -> ActivationPoint:
	var p := ActivationPoint.new()
	p.color = color
	p.position = pos
	k.gameplay_root.add_child(p)
	return p


func on_level_started() -> void:
	party.set_switch_lock(false)
	_phase = 1
	if not GameManager.test_mode:
		var cine := CinematicPlayer.new()
		add_child(cine)
		cine.play([
			{"cut": [Vector3(0, 30, 10), Vector3(0, 12, -60)]},
			{"cam": [Vector3(12, 20, -40), Vector3(0, 14, -78)], "t": 3.5},
			{"say": &"finale_pre"},
		])
		await cine.finished
		cine.queue_free()
	_reality_shift_loop()


func _on_phase1_done() -> void:
	_phase = 2
	ProgressionManager.state["current_checkpoint"] = "cp_1"
	if not GameManager.test_mode:
		await DialogueManager.play(&"finale_p2")
	_transform_environment(Color("3a2670"), Color("ff4fd8"))


func _reality_shift_loop() -> void:
	while is_inside_tree() and not _ending:
		await get_tree().create_timer(4.5 * SettingsManager.timer_multiplier()).timeout
		if not is_inside_tree():
			return
		if _phase != 2:
			continue
		# While the partner holds both anchor plates, reality stops shifting.
		var held: bool = true
		for n: Node in get_tree().get_nodes_in_group(&"pressure_plates"):
			var pp := n as PressurePlate
			if pp.global_position.z < -27.0 and pp.global_position.z > -29.0:
				held = held and pp.is_active()
		if held:
			continue
		_shift_on = not _shift_on
		for m: Node in _shift_a:
			m.call("set_powered", not _shift_on)
		for m: Node in _shift_b:
			m.call("set_powered", _shift_on)
		AudioManager.play_sfx("reality_crack", -4.0)
		EventBus.camera_shake.emit(0.25, 0.3)


func _on_phase2_done() -> void:
	_phase = 3
	ProgressionManager.state["current_checkpoint"] = "cp_2"
	GameManager.autosave()
	if not GameManager.test_mode:
		await DialogueManager.play(&"finale_p3")
	_transform_environment(Color("140a2e"), Color("ffd35c"))
	camera_rig.frame_target = zero
	zero.start()


func _transform_environment(sky_tint: Color, energy: Color) -> void:
	var env: Environment = environment.environment
	if _env_tween:
		_env_tween.kill()
	_env_tween = create_tween().set_parallel(true)
	_env_tween.tween_property(env, "ambient_light_color", energy.lerp(Color.WHITE, 0.6), 2.0)
	_env_tween.tween_property(env, "fog_light_color", sky_tint, 2.0)
	Effects.shockwave(Vector3(0, 9.4, -70), 20.0, Color(energy, 0.8))


func respawn_at_checkpoint() -> void:
	super.respawn_at_checkpoint()
	if _phase == 3 and zero != null and not zero.is_defeated and not zero.active:
		zero.start()


func _on_zero_defeated() -> void:
	if _ending:
		return
	_ending = true
	ProgressionManager.mark_boss_defeated(&"director_zero")
	ProgressionManager.mark_level_complete(&"finale", GameManager.level_time)
	ProgressionManager.state["game_completed"] = true
	ProgressionManager.set_flag(&"game_completed")
	ProgressionManager.state["current_checkpoint"] = ""
	ProgressionManager.save_game()
	_transform_environment(Color("f4f0ff"), Color("ffd35c"))
	var t: Tween = create_tween()
	t.tween_property(_heart, "scale", Vector3(2.5, 2.5, 2.5), 2.0).set_trans(Tween.TRANS_ELASTIC)
	Effects.confetti(_heart.global_position, 120)
	await get_tree().create_timer(1.5).timeout
	SceneManager.change_scene("res://scenes/cinematics/ending.tscn")
