extends TestCase
## Puzzles, collectibles, checkpoints, health, hazards and bosses.


func test_plate_weights() -> void:
	var refs: Array = []
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 4), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		refs.append(k.plate(Vector3(0, 0, 0), 3.0)))
	await physics(30)
	var plate: PressurePlate = refs[0]
	lvl.caki.teleport_to(Vector3(0, 0.2, 0))
	await physics(20)
	check(not plate.is_active(), "Ćaki alone is too light for a heavy plate")
	lvl.defko.teleport_to(Vector3(0.3, 0.2, 0.2))
	await physics(20)
	check(plate.is_active(), "Defko activates the heavy plate")
	await free_level(lvl)


func test_puzzle_gate_and_reset() -> void:
	var refs: Array = []
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 4), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		var p: PressurePlate = k.plate(Vector3(3, 0, 0), 1.0)
		var g: PoweredMover = k.gate(Vector3(0, 0, -5), 3.0)
		refs.append(k.puzzle("t", &"all", [p], [g], {"latch": false}))
		refs.append(g)
		refs.append(k.liftable(Vector3(-3, 0, 0), 0)))
	await physics(30)
	var ctrl: PuzzleController = refs[0]
	var gate: PoweredMover = refs[1]
	var crate: Liftable = refs[2]
	var gy: float = gate.global_position.y
	lvl.caki.teleport_to(Vector3(3, 0.2, 0))
	await seconds(1.5)
	check(ctrl.is_solved(), "plate solves the puzzle")
	check(gate.global_position.y > gy + 2.0, "gate opened")
	lvl.caki.teleport_to(Vector3(0, 0.2, 3))
	await seconds(1.5)
	check(not ctrl.is_solved(), "non-latching puzzle closes when released")
	crate.global_position = Vector3(8, 0.5, 8)
	await physics(5)
	ctrl.reset()
	await physics(5)
	check(crate.global_position.distance_to(Vector3(-3, 0.45, 0)) < 0.3, "reset returns objects home")
	await free_level(lvl)


func test_collectible_persistence() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 4), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		k.spark(Vector3(0, 0, 0))
		k.ticket(Vector3(4, 0, 0)))
	await physics(30)
	lvl.caki.teleport_to(Vector3(0, 0.1, 0))
	await physics(30)
	check(ProgressionManager.is_collected("test_arena:spark_001"), "spark collected and recorded")
	lvl.caki.teleport_to(Vector3(4, 0.1, 0))
	await physics(30)
	check(ProgressionManager.count_collected(&"ticket") == 1, "ticket collected")
	var saved: Dictionary = ProgressionManager.state.duplicate(true)
	await free_level(lvl)
	# Rebuild the same level with the saved state: the spark must not respawn.
	GameManager.test_mode = true
	var lvl2 := TestLevel.new()
	lvl2.layout = func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 4), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		k.spark(Vector3(0, 0, 0))
		k.ticket(Vector3(4, 0, 0))
	lvl2.level_id = &"test_arena"
	ProgressionManager.state = saved
	get_tree().root.add_child(lvl2)
	await physics(10)
	check(get_tree().get_nodes_in_group(&"collectible_spark").is_empty(), "collected spark does not respawn")
	var tickets: Array[Node] = get_tree().get_nodes_in_group(&"collectible_ticket")
	check(tickets.size() == 1 and bool(tickets[0].get("ghost")), "collected ticket shows as ghost")
	await free_level(lvl2)


func test_health_damage_and_knockout() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 4), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(30, 30), 2.0)
		k.checkpoint(Vector3(-8, 0, -8), 0))
	await physics(30)
	var max_h: int = GameManager.max_health
	check(GameManager.health == max_h, "full health at start")
	lvl.caki.take_hit(lvl.caki.global_position + Vector3.FORWARD, 1)
	check(GameManager.health == max_h - 1, "damage applied")
	lvl.caki.take_hit(lvl.caki.global_position + Vector3.FORWARD, 1)
	check(GameManager.health == max_h - 1, "invulnerability window blocks immediate damage")
	GameManager.heal(1)
	check(GameManager.health == max_h, "healed")
	lvl.caki.teleport_to(Vector3(-8, 0.1, -8))
	await physics(20)
	check(str(ProgressionManager.state.get("current_checkpoint", "")) == "cp_1", "checkpoint activated")
	lvl.caki.teleport_to(Vector3(10, 0.1, 10))
	await seconds(1.6)
	for i: int in max_h:
		GameManager._invuln_until = 0.0
		GameManager.damage(1, lvl.caki)
	check(GameManager.health == 0, "health reached zero")
	await seconds(2.2)
	check(GameManager.health == max_h, "health restored after knockout")
	check(lvl.caki.global_position.distance_to(Vector3(-8, 0, -8)) < 3.0, "respawned at the checkpoint")
	await free_level(lvl)


func test_hazard_fall_respawn() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(6, 6), 2.0))
	await physics(60)
	var safe: Vector3 = lvl.caki.last_safe_position
	lvl.caki.teleport_to(Vector3(20, -10, 20))
	await seconds(2.0)
	check(lvl.caki.global_position.distance_to(safe) < 1.5, "fell into the void and returned to safe ground")
	await free_level(lvl)


func test_boss_defeat_restores_core() -> void:
	GameManager.test_mode = true
	ProgressionManager.state = ProgressionManager.new_state()
	ProgressionManager.set_flag(&"intro_done")
	var lvl: BossLevel = (load("res://scenes/worlds/workshop/w1_boss.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(lvl)
	await physics(30)
	var boss: Boss = lvl.boss
	check(boss != null and boss.active, "boss fight started")
	for i: int in int(boss.cfg["hits"]):
		boss._hit_cd = 0.0
		boss.take_hit()
	await seconds(4.0)
	check(boss.is_defeated, "boss defeated after all hits")
	check(ProgressionManager.is_boss_defeated(&"gardening_machine"), "boss recorded")
	var cores: Array[Node] = get_tree().get_nodes_in_group(&"collectible_core")
	check(cores.size() == 1, "dimensional core spawned")
	if cores.size() == 1:
		lvl.party.active.teleport_to((cores[0] as Node3D).global_position + Vector3.DOWN * 1.0)
		await physics(30)
		check(ProgressionManager.has_core(&"workshop"), "core restored in progression")
	lvl.queue_free()
	await physics(5)
	get_tree().paused = false
