extends TestCase
## Character switching and companion AI behaviour.


func _field(k: LevelKit) -> void:
	k.spawn(Vector3(0, 0, 0), Vector3(0, 0, -1))
	k.slab(Vector3(0, 0, -20), Vector2(30, 60), 2.0)


func test_switching_preserves_state() -> void:
	var lvl: LevelBase = await make_level(_field)
	await physics(30)
	var p: Party = lvl.party
	var caki_pos: Vector3 = lvl.caki.global_position
	var defko_pos: Vector3 = lvl.defko.global_position
	GameManager.health = 3
	check(p.request_switch(), "switch accepted")
	await physics(5)
	check(p.active == lvl.defko, "Defko now active")
	check(lvl.defko.is_player_controlled and not lvl.caki.is_player_controlled, "exactly one player-controlled hero")
	check(lvl.caki.global_position.distance_to(caki_pos) < 0.5, "Ćaki stayed in place")
	check(lvl.defko.global_position.distance_to(defko_pos) < 0.5, "Defko position preserved")
	check(GameManager.health == 3, "shared health preserved")
	check(p.brain.character == lvl.defko, "player brain moved to Defko")
	check(get_tree().get_nodes_in_group(&"characters").size() == 2, "no duplicated characters")
	await physics(20)
	check(p.request_switch(), "switch back")
	await free_level(lvl)


func test_switch_denied_in_cinematic() -> void:
	var lvl: LevelBase = await make_level(_field)
	await physics(20)
	GameManager.in_cinematic = true
	check(not lvl.party.request_switch(), "switch refused during a cinematic")
	check(lvl.party.switch_block_reason() == &"cinematic", "reason reported")
	GameManager.in_cinematic = false
	await physics(20)
	check(lvl.party.request_switch(), "switch allowed afterwards")
	await free_level(lvl)


func test_companion_follows() -> void:
	var lvl: LevelBase = await make_level(_field)
	await physics(30)
	var leader: GameCharacter = lvl.party.active
	press(lvl, "move", Vector2(0, -1))
	await seconds(2.5)
	release(lvl, "move")
	await seconds(3.0)
	var d: float = lvl.defko.global_position.distance_to(leader.global_position)
	check(d < 5.0, "companion caught up (%.2f m)" % d)
	check(lvl.defko.global_position.distance_to(leader.global_position) > 1.2, "companion keeps personal space")
	await free_level(lvl)


func test_companion_stay_and_follow_commands() -> void:
	var lvl: LevelBase = await make_level(_field)
	await physics(30)
	var ai: CompanionAI = lvl.party.companion_ai()
	var hold: Vector3 = lvl.defko.global_position
	lvl.party.command_stay()
	press(lvl, "move", Vector2(0, -1))
	await seconds(2.0)
	release(lvl, "move")
	await seconds(1.0)
	check(ai.is_holding(), "companion in hold state")
	check(lvl.defko.global_position.distance_to(hold) < 1.0, "companion stayed put")
	lvl.party.command_short()
	await seconds(4.0)
	check(lvl.defko.global_position.distance_to(lvl.caki.global_position) < 5.0, "companion follows after the command")
	await free_level(lvl)


func test_companion_recovers_when_far() -> void:
	var lvl: LevelBase = await make_level(_field)
	await physics(30)
	lvl.caki.teleport_to(Vector3(0, 0.1, -45))
	lvl.caki.last_safe_position = lvl.caki.global_position
	await physics(5)
	for i: int in 8:
		press(lvl, "move", Vector2(0, 0.05))
		await physics(10)
	release(lvl, "move")
	await seconds(1.5)
	var ai: CompanionAI = lvl.party.companion_ai()
	check(ai.recover_count >= 1, "companion used a bond-warp recovery")
	check(lvl.defko.global_position.distance_to(lvl.caki.global_position) < 12.0, "companion is near the player again")
	await free_level(lvl)


func test_companion_holds_plate_when_switched_away() -> void:
	var plate_ref: Array = []
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		_field(k)
		plate_ref.append(k.plate(Vector3(4, 0, -4), 3.0)), &"defko")
	await physics(30)
	lvl.defko.teleport_to(Vector3(4, 0.2, -4))
	await physics(20)
	check((plate_ref[0] as PressurePlate).is_active(), "Defko activates the heavy plate")
	lvl.party.request_switch()
	await physics(5)
	press(lvl, "move", Vector2(0, -1))
	await seconds(2.0)
	release(lvl, "move")
	await physics(30)
	check((plate_ref[0] as PressurePlate).is_active(), "AI Defko holds his puzzle position after the switch")
	await free_level(lvl)


func test_companion_assist_command() -> void:
	var plate_ref: Array = []
	var lvl: LevelBase = await make_level(func(k: LevelKit) -> void:
		_field(k)
		plate_ref.append(k.plate(Vector3(-4, 0, -3), 1.0)))
	await physics(30)
	lvl.party.command_short()  # nearby plate → assist
	await seconds(4.0)
	check((plate_ref[0] as PressurePlate).is_active(), "companion went to the plate on command")
	await free_level(lvl)
