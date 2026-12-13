extends TestCase
## Physics-driven movement tests on real characters (fixed 60 Hz physics).


func _flat(k: LevelKit) -> void:
	k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
	k.slab(Vector3.ZERO, Vector2(40, 40), 2.0)


func test_jump_heights() -> void:
	var lvl: LevelBase = await make_level(_flat)
	await physics(30)
	var c: GameCharacter = lvl.party.active
	check(c.is_on_floor(), "Ćaki settled on floor")
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	var peak: float = await track_peak(c, 70)
	release(lvl, "jump_held")
	var expected: float = pow(c.config.jump_velocity, 2) / (2.0 * c.config.gravity)
	near(peak, expected, 0.2, "Ćaki full jump height")
	await physics(30)
	lvl.party.switch_to(lvl.defko, true)
	await physics(40)
	var d: GameCharacter = lvl.party.active
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	var dpeak: float = await track_peak(d, 70)
	release(lvl, "jump_held")
	near(dpeak, pow(d.config.jump_velocity, 2) / (2.0 * d.config.gravity), 0.2, "Defko full jump height")
	check(dpeak < peak, "Defko jumps lower than Ćaki")
	await free_level(lvl)


func test_variable_jump_height() -> void:
	var lvl: LevelBase = await make_level(_flat)
	await physics(30)
	var c: GameCharacter = lvl.party.active
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	await physics(3)
	release(lvl, "jump_held")
	var peak: float = await track_peak(c, 60)
	check(peak < 1.5 and peak > 0.3, "short hop is lower (%.2f)" % peak)
	await free_level(lvl)


func test_coyote_time() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
		k.slab(Vector3(0, 0, 0), Vector2(4, 4), 2.0)
		k.slab(Vector3(0, -6, -12), Vector2(10, 20), 2.0))
	await physics(30)
	var c: GameCharacter = lvl.party.active
	press(lvl, "move", Vector2(0, -1))
	var left_floor: bool = false
	for i: int in 120:
		await physics(1)
		if not c.is_on_floor():
			left_floor = true
			break
	check(left_floor, "walked off the edge")
	await physics(3)  # 3 frames = 0.05 s < 0.12 s coyote
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	await physics(2)
	check(c.velocity.y > 5.0, "coyote jump executed after leaving the ledge (vy=%.2f)" % c.velocity.y)
	release(lvl, "move")
	release(lvl, "jump_held")
	await free_level(lvl)


func test_jump_buffer() -> void:
	var lvl: LevelBase = await make_level(_flat)
	await physics(30)
	var c: GameCharacter = lvl.party.active
	c.teleport_to(Vector3(0, 3.0, 0))
	var pressed: bool = false
	var jumped_after_landing: bool = false
	for i: int in 120:
		await physics(1)
		if not pressed and c.velocity.y < 0.0 and c.global_position.y < 0.45:
			press(lvl, "jump_pressed")
			press(lvl, "jump_held")
			pressed = true
		if pressed and c.velocity.y > 5.0:
			jumped_after_landing = true
			break
	check(pressed, "pressed jump just before landing")
	check(jumped_after_landing, "buffered jump fired on landing")
	release(lvl, "jump_held")
	await free_level(lvl)


func test_double_jump() -> void:
	var lvl: LevelBase = await make_level(_flat)
	await physics(30)
	var c: GameCharacter = lvl.party.active
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	var start: float = c.global_position.y
	await physics(20)
	press(lvl, "jump_pressed")
	var peak: float = start
	for i: int in 80:
		await physics(1)
		peak = maxf(peak, c.global_position.y)
	release(lvl, "jump_held")
	check(peak - start > 3.0, "Ćaki double jump reaches > 3 m (%.2f)" % (peak - start))
	await free_level(lvl)


func test_defko_has_no_double_jump() -> void:
	var lvl: LevelBase = await make_level(_flat, &"defko")
	await physics(30)
	var d: GameCharacter = lvl.party.active
	check(d.character_id == &"defko", "Defko active")
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	var start: float = d.global_position.y
	await physics(18)
	press(lvl, "jump_pressed")
	var peak: float = start
	for i: int in 80:
		await physics(1)
		peak = maxf(peak, d.global_position.y)
	release(lvl, "jump_held")
	check(peak - start < 1.9, "Defko cannot air-jump (%.2f)" % (peak - start))
	await free_level(lvl)


func test_run_speeds_and_sprint() -> void:
	var lvl: LevelBase = await make_level(_flat)
	await physics(30)
	var c: GameCharacter = lvl.party.active
	press(lvl, "move", Vector2(0, -1))
	await physics(60)
	near(c.horizontal_velocity().length(), c.config.run_speed, 0.3, "Ćaki run speed")
	press(lvl, "sprint")
	await physics(40)
	near(c.horizontal_velocity().length(), c.config.sprint_speed, 0.3, "Ćaki sprint speed")
	release(lvl, "sprint")
	release(lvl, "move")
	await physics(30)
	check(c.horizontal_velocity().length() < 0.1, "decelerates to a stop")
	await free_level(lvl)


func test_frame_rate_independence() -> void:
	var heights: Array[float] = []
	for hz: int in [60, 120]:
		Engine.physics_ticks_per_second = hz
		var lvl: LevelBase = await make_level(_flat)
		await physics(hz / 2)
		var c: GameCharacter = lvl.party.active
		press(lvl, "jump_pressed")
		press(lvl, "jump_held")
		heights.append(await track_peak(c, hz + 20))
		release(lvl, "jump_held")
		await free_level(lvl)
	Engine.physics_ticks_per_second = 60
	near(heights[0], heights[1], 0.12, "jump height equal at 60 Hz and 120 Hz")


func test_step_climb_and_moving_platform() -> void:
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
	release(lvl, "move")
	check(max_y > 0.25, "climbed the 0.3 m step (max y=%.2f, end %s, yaw %.2f)" % [max_y, c.global_position, float(lvl.camera_rig.yaw)])
	var plat: MovingPlatform = get_tree().get_nodes_in_group(&"moving_platforms")[0]
	c.teleport_to(plat.global_position + Vector3.UP * 0.6)
	await physics(10)
	var z0: float = c.global_position.z
	await physics(60)
	check(c.global_position.z < z0 - 1.0, "carried by moving platform (dz=%.2f)" % (c.global_position.z - z0))
	await free_level(lvl)


func test_ledge_grab_and_climb() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
		k.slab(Vector3(0, 0, 0), Vector2(10, 10), 2.0)
		k.slab(Vector3(0, 2.3, -4), Vector2(6, 2), 3.0))
	await physics(30)
	var c: GameCharacter = lvl.party.active
	press(lvl, "move", Vector2(0, -1))
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	var grabbed: bool = false
	for i: int in 90:
		await physics(1)
		if c.state == GameCharacter.State.LEDGE_HANG or c.state == GameCharacter.State.LEDGE_CLIMB or c.global_position.y > 2.2:
			grabbed = true
			break
	release(lvl, "jump_held")
	check(grabbed, "reached / grabbed the 2.3 m ledge")
	for i: int in 90:
		await physics(1)
		if c.state == GameCharacter.State.NORMAL and c.is_on_floor():
			break
	release(lvl, "move")
	await physics(10)
	check(c.global_position.y > 2.2, "ends standing on the ledge (y=%.2f)" % c.global_position.y)
	await free_level(lvl)
