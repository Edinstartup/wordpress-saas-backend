extends TestCase
## Character-specific abilities tested through real physics and level objects.


func test_wall_jump() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 0), Vector3(1, 0, 0))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		k.wall_jump_wall(Vector3(2.0, 3, 0), Vector3(0.6, 6, 4)))
	await physics(30)
	var c: GameCharacter = lvl.party.active
	press(lvl, "move", Vector2(0, -1))
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	var touched: bool = false
	for i: int in 60:
		await physics(1)
		var wj: WallJumpAbility = c.get_ability(&"wall_jump") as WallJumpAbility
		if wj.touching_wall() and not c.is_on_floor():
			touched = true
			break
	check(touched, "touched the wall-jump wall in the air")
	press(lvl, "jump_pressed")
	await physics(2)
	check(c.velocity.x < -3.0 and c.velocity.y > 5.0, "kicked off the wall (vx=%.2f vy=%.2f)" % [c.velocity.x, c.velocity.y])
	release(lvl, "move")
	release(lvl, "jump_held")
	await free_level(lvl)


func test_air_dash() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(40, 40), 2.0))
	await physics(30)
	var c: GameCharacter = lvl.party.active
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	await physics(12)
	press(lvl, "move", Vector2(0, -1))
	press(lvl, "secondary")
	await physics(4)
	check(c.horizontal_velocity().length() > 12.0, "air dash burst (%.2f m/s)" % c.horizontal_velocity().length())
	release(lvl, "move")
	release(lvl, "jump_held")
	await free_level(lvl)


func test_ground_slam_breaks_floor() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 3), Vector3(0, 0, -1))
		k.slab(Vector3(0, 0, 4), Vector2(10, 4), 2.0)
		k.breakable(Vector3(0, -0.2, 0), Vector3(3, 0.4, 3), &"slam")
		k.slab(Vector3(0, -4, 0), Vector2(10, 10), 1.0), &"defko")
	await physics(30)
	var d: GameCharacter = lvl.party.active
	d.teleport_to(Vector3(0, 0.2, 0))
	await physics(20)
	check(get_tree().get_nodes_in_group(&"breakables").size() == 1, "cracked floor present")
	press(lvl, "jump_pressed")
	press(lvl, "jump_held")
	await physics(14)
	press(lvl, "secondary")
	await physics(60)
	release(lvl, "jump_held")
	check(get_tree().get_nodes_in_group(&"breakables").size() == 0, "slam broke the floor")
	check(d.global_position.y < -2.0, "Defko fell through to the cellar (y=%.2f)" % d.global_position.y)
	await free_level(lvl)


func test_charge_breaks_barrier() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 4), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(12, 20), 2.0)
		k.breakable(Vector3(0, 1.2, -2), Vector3(4, 2.4, 0.8), &"charge"), &"defko")
	await physics(30)
	press(lvl, "move", Vector2(0, -0.2))
	await physics(5)
	press(lvl, "secondary")
	await physics(70)
	release(lvl, "move")
	check(get_tree().get_nodes_in_group(&"breakables").is_empty(), "charge smashed the barrier")
	await free_level(lvl)


func test_lift_and_throw_into_socket() -> void:
	var sock_ref: Array = []
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 2), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		k.liftable(Vector3(0, 0, 0.6), 1)
		sock_ref.append(k.socket(Vector3(0, 0, -6))), &"defko")
	await physics(40)
	var d: GameCharacter = lvl.party.active
	press(lvl, "interact")
	await physics(10)
	check(d.held_object != null, "Defko lifted the crate")
	press(lvl, "primary")
	await physics(150)
	check(d.held_object == null, "crate thrown")
	check((sock_ref[0] as ObjectSocket).is_active(), "auto-aimed throw landed in the socket")
	await free_level(lvl)


func test_caki_cannot_lift_heavy() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 2), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		k.liftable(Vector3(0, 0, 0.8), 1))
	await physics(40)
	press(lvl, "interact")
	await physics(10)
	check(lvl.party.active.held_object == null, "Ćaki can't lift a heavy crate")
	await free_level(lvl)


func test_push_block_onto_plate() -> void:
	var plate_ref: Array = []
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 3.5), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		k.push_block(Vector3(0, 0, 1.5))
		plate_ref.append(k.plate(Vector3(0, 0, -3.5), 3.0)), &"defko")
	await physics(30)
	lvl.party.active.teleport_to(Vector3(0, 0.1, 3.5))
	await physics(10)
	press(lvl, "move", Vector2(0, -1))
	var activated: bool = false
	for i: int in 240:
		await physics(1)
		if (plate_ref[0] as PressurePlate).is_active():
			activated = true
			break
	release(lvl, "move")
	check(activated, "pushed block weighs down the heavy plate")
	await free_level(lvl)


func test_crawl_tunnel_caki_only() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 5), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(12, 20), 2.0)
		k.crawl_tunnel(Vector3(0, 0, 0), 4.0, 0.0))
	await physics(30)
	var c: GameCharacter = lvl.party.active
	c.teleport_to(Vector3(0, 0.1, 5))
	await physics(10)
	press(lvl, "move", Vector2(0, -1))
	var crawled: bool = false
	for i: int in 200:
		await physics(1)
		crawled = crawled or c.crawling
	release(lvl, "move")
	check(crawled, "Ćaki crawled")
	check(c.global_position.z < -2.5, "Ćaki passed through the tunnel (z=%.2f)" % c.global_position.z)
	lvl.party.switch_to(lvl.defko, true)
	var d: GameCharacter = lvl.party.active
	d.teleport_to(Vector3(0, 0.1, 5))
	await physics(10)
	press(lvl, "move", Vector2(0, -1))
	await physics(150)
	release(lvl, "move")
	check(d.global_position.z > 2.0, "Defko is too big for the tunnel (z=%.2f)" % d.global_position.z)
	await free_level(lvl)


func test_grapple() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(10, 10), 2.0)
		k.anchor(Vector3(0, 6.0, -8))
		k.slab(Vector3(0, 4.0, -10), Vector2(4, 4), 1.0))
	await physics(30)
	var c: GameCharacter = lvl.party.active
	press(lvl, "special")
	var traveled: bool = false
	for i: int in 120:
		await physics(1)
		if c.global_position.y > 3.5:
			traveled = true
	check(traveled, "grapple pulled Ćaki up toward the anchor")
	await free_level(lvl)


func test_companion_launch_switches_to_caki() -> void:
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		k.spawn(Vector3(0, 0, 2), Vector3(0, 0, -1))
		k.slab(Vector3.ZERO, Vector2(20, 20), 2.0)
		k.launch_pad(Vector3(0, 0, 0), Vector3(0, 5.0, -6.0))
		k.slab(Vector3(0, 5.0, -6), Vector2(4, 4), 1.0), &"defko")
	await physics(30)
	var d: GameCharacter = lvl.party.active
	d.teleport_to(Vector3(0, 0.1, 0))
	lvl.caki.teleport_to(Vector3(1.2, 0.1, 0.8))
	await physics(20)
	press(lvl, "special")
	await physics(150)
	check(lvl.party.active == lvl.caki, "control switched to the launched Ćaki")
	check(lvl.caki.global_position.y > 4.5, "Ćaki landed on the high platform (y=%.2f)" % lvl.caki.global_position.y)
	await free_level(lvl)
