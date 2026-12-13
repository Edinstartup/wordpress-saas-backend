extends TestCase

func test_a_step_with_platform() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
		k.slab(Vector3(0, 0, 0), Vector2(10, 10), 2.0)
		k.slab(Vector3(0, 0.3, -6), Vector2(10, 4), 2.0)
		k.moving(Vector3(8, -0.3, 0), Vector3(3, 0.6, 3), [Vector3(0, 0, -8)], 2.0, {"wait": 0.0}))
	await physics(30)
	var c: GameCharacter = lvl.party.active
	c.teleport_to(Vector3(0, 0.1, 0))
	await physics(10)
	press(lvl, "move", Vector2(0, -0.6))
	var max_y: float = 0.0
	for i: int in 110:
		await physics(1)
		max_y = maxf(max_y, c.global_position.y)
	print("WITH PLATFORM max_y ", max_y, " end ", c.global_position)
	release(lvl, "move")
	await free_level(lvl)

func test_b_step_without_platform() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
		k.slab(Vector3(0, 0, 0), Vector2(10, 10), 2.0)
		k.slab(Vector3(0, 0.3, -6), Vector2(10, 4), 2.0))
	await physics(30)
	var c: GameCharacter = lvl.party.active
	c.teleport_to(Vector3(0, 0.1, 0))
	await physics(10)
	press(lvl, "move", Vector2(0, -0.6))
	var max_y: float = 0.0
	for i: int in 110:
		await physics(1)
		max_y = maxf(max_y, c.global_position.y)
	print("NO PLATFORM max_y ", max_y, " end ", c.global_position)
	release(lvl, "move")
	await free_level(lvl)
