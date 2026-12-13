extends LevelBase
## World 5 — Level 1: THE SORTING DEPARTMENT
## Precision platforming through moving machinery: crushers, sorting belts
## that run in opposite directions, pistons. Landmark: the enormous sorting
## wheel with orange energy tubes. Combined puzzle: Defko stands on the
## sorter scale while Ćaki times the crusher run to the routing lever, which
## flips the belts so a crate rides into the gate socket.


func build(k: LevelKit) -> void:
	var steel := Color("6e6a7c")
	var purple := Color("3b2350")
	var orange := Color("ff8c1a")
	var warn := Color("f2c94c")
	# --- A. Intake hall -----------------------------------------------------------
	k.slab(Vector3(0, 0, 4), Vector2(18, 12), 4.0, {"top": steel, "side": purple})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.prop("smokestack", Vector3(-8, 0, 7), 0, 1.0, Vector3(3, 8, 3))
	k.prop("factory_crate_stack", Vector3(7, 0, 7), 0)
	k.prop("warning_sign", Vector3(4, 0, 0), 180)
	k.sparks_line(Vector3(-3, 0, 3), Vector3(3, 0, 3), 5)
	# Crusher corridor (precision timing). Crushers are safe to stand on top of.
	k.slab(Vector3(0, 0, -12), Vector2(6, 22), 4.0, {"top": steel, "side": purple})
	for i: int in 4:
		k.crusher(Vector3(0, 0.6, -5 - i * 4.5), Vector3(3.6, 1.0, 2.6), 3.2, 2.6, i * 0.65)
		k.spark(Vector3(1.9 if i % 2 == 0 else -1.9, 0, -5 - i * 4.5))
	k.route_point(Vector3(0, 0, -12))
	k.route_point(Vector3(0, 0, -22))
	k.checkpoint(Vector3(2, 0, -23), 180)
	# --- B. Sorting belts + routing lever (combined) -----------------------------------------
	k.slab(Vector3(0, 0, -32), Vector2(22, 10), 4.0, {"top": steel, "side": purple})
	var belt_a: Conveyor = k.conveyor(Vector3(-5, 0.25, -32), Vector3(2.4, 0.5, 8), Vector3(0, 0, 1), 3.5)
	var belt_b: Conveyor = k.conveyor(Vector3(5, 0.25, -32), Vector3(2.4, 0.5, 8), Vector3(0, 0, -1), 3.5)
	k.hint(Vector3(0, 0, -28), Vector3(8, 3, 3), "HINT_CONVEYOR", 6.0)
	var scale: PressurePlate = k.plate(Vector3(-9, 0, -30), 3.0)
	k.slab(Vector3(9, 3.0, -28), Vector2(3, 3), 1.0, {"top": warn, "side": purple})
	k.crusher(Vector3(9, 0.6, -31.5), Vector3(2.6, 1.0, 2.6), 2.6, 3.0, 0.4)
	var router: Lever = k.lever(Vector3(9, 3.0, -28.8), 0, {"complex": true})
	k.slab(Vector3(9, 1.5, -24.5), Vector2(2.4, 2.4), 1.0, {"top": warn, "side": purple})
	belt_a.reverse_on_power = true
	k.puzzle("router", &"all", [scale, router], [belt_a], {"latch": true, "hint": "HINT_HOLD_PLATE"})
	k.liftable(Vector3(-5, 0.5, -29), 1)
	var gate_socket: ObjectSocket = k.socket(Vector3(-5, 0, -37.5))
	var sort_gate: PoweredMover = k.gate(Vector3(0, 0, -37.2), 4.0, 3.4)
	k.platform(Vector3(-6, 1.7, -37.2), Vector3(8, 3.4, 0.6), {"top": steel, "side": purple, "stripes": 1.0})
	k.platform(Vector3(6, 1.7, -37.2), Vector3(8, 3.4, 0.6), {"top": steel, "side": purple, "stripes": 1.0})
	k.puzzle("sort_gate", &"all", [gate_socket], [sort_gate], {"persistent": true, "hint": "HINT_CONVEYOR"})
	k.route_point(Vector3(0, 0, -32))
	k.route_point(Vector3(0, 0, -40))
	k.sparks_line(Vector3(-5, 0.6, -35), Vector3(-5, 0.6, -29), 4)
	k.sparks_line(Vector3(5, 0.6, -29), Vector3(5, 0.6, -35), 4)
	# --- C. Piston climb & exit ------------------------------------------------------------------
	k.slab(Vector3(0, 0, -46), Vector2(16, 12), 4.0, {"top": steel, "side": purple})
	k.checkpoint(Vector3(-5, 0, -42), 180)
	k.enemy(&"factory_inspector", Vector3(4, 0, -46))
	k.enemy(&"roller_clock", Vector3(-4, 0, -48))
	k.moving(Vector3(-3, -0.3, -54), Vector3(2.8, 0.6, 2.8), [Vector3(0, 1.3, 0)], 1.2, {"wait": 0.8, "top": orange, "side": purple})
	k.moving(Vector3(0, 1.0, -57.5), Vector3(2.8, 0.6, 2.8), [Vector3(0, 1.3, 0)], 1.2, {"wait": 0.8, "top": orange, "side": purple})
	k.moving(Vector3(3, 2.3, -61), Vector3(2.8, 0.6, 2.8), [Vector3(0, 1.3, 0)], 1.2, {"wait": 0.8, "top": orange, "side": purple})
	k.slab(Vector3(0, 4.0, -67), Vector2(10, 6), 4.0, {"top": steel, "side": purple})
	k.route_point(Vector3(-3, 0.0, -54), &"piston")
	k.route_point(Vector3(0, 4.0, -67), &"piston")
	k.exit_portal(Vector3(0, 4.0, -68.5), 0)
	k.prop("gear_large", Vector3(0, 4.0, -72), 0, 3.0)
	k.prop("energy_tube", Vector3(-6, 4.0, -69), 0, 1.5)
	k.prop("energy_tube", Vector3(6, 4.0, -69), 0, 1.5)
	k.sparks_arc(Vector3(-3, 0.3, -54), Vector3(3, 3.6, -61), 6, 1.0)
	# --- Optional ---------------------------------------------------------------------------------
	k.wall_jump_wall(Vector3(-10.5, 4.0, -46), Vector3(0.6, 8, 3))
	k.wall_jump_wall(Vector3(-13.5, 4.0, -46), Vector3(0.6, 8, 3))
	k.slab(Vector3(-12, 8.2, -50), Vector2(3, 3), 1.0, {"top": warn, "side": purple})
	k.ticket(Vector3(-12, 8.2, -50))
	k.crawl_tunnel(Vector3(11, 0, -46), 4.0, 90)
	k.slab(Vector3(15, 0, -46), Vector2(4, 4), 4.0, {"top": steel, "side": purple})
	k.ticket(Vector3(15, 0, -46))
	k.slab(Vector3(9, 4.4, -24.5), Vector2(0.01, 0.01), 0.01)
	k.slab(Vector3(12, 4.6, -24), Vector2(2.5, 2.5), 1.0, {"top": warn, "side": purple})
	k.ticket(Vector3(12, 4.6, -24))
	k.heart(Vector3(6, 0, -42))
	for p: Vector3 in [Vector3(-22, -2, -20), Vector3(22, -2, -50), Vector3(-20, -2, -70)]:
		k.prop("smokestack", p, 0, 2.0)
	k.prop("assembly_arm", Vector3(10, 0, -54), -90, 1.4)
	k.sparks_trail_to_total([Vector3(-7, 0, 1), Vector3(7, 0, 1), Vector3(9, 0, -34), Vector3(-6, 0, -50), Vector3(6, 0, -50), Vector3(-4, 4.0, -66), Vector3(4, 4.0, -66)])
