extends LevelBase
## World 1 — Level 2: THE LIVING CONVEYOR
## Introduces conveyors, moving platforms, heavy pushing, Defko's ground slam,
## timed switches and companion positioning (hold a plate while the other
## hero acts). Landmark: the colossal brass flywheel above the exit.
## Combined puzzle: Defko holds the press plate, Ćaki pulls the timed lever
## and races the moving platforms before the gate closes.
## Secret: the slam-floor cellar. Shortcut: the conveyor return belt lever.


func build(k: LevelKit) -> void:
	# --- A. Loading yard -------------------------------------------------------
	k.slab(Vector3(0, 0, 4), Vector2(18, 16), 3.0)
	k.spawn(Vector3(0, 0, 8), Vector3(0, 0, -1))
	k.prop("workshop_building", Vector3(-12, 0, 6), 90, 1.0, Vector3(7, 7, 7))
	k.prop("factory_crate_stack", Vector3(7, 0, 9), 20)
	k.prop("gear_large", Vector3(-6, 0, -2), 0, 0.8)
	k.scatter(["barrel", "crate", "pipe_straight", "bush_a", "flower_daisy"], Vector3(0, 0, 4), Vector2(8, 7), 14)
	k.sparks_line(Vector3(-3, 0, 6), Vector3(3, 0, 6), 5)
	k.hint(Vector3(0, 0, -2), Vector3(10, 3, 4), "HINT_CONVEYOR", 6.0)
	# Conveyor bridge carrying you toward the hall (and back if you stand still).
	k.conveyor(Vector3(0, -0.25, -8), Vector3(3, 0.5, 8), Vector3(0, 0, -1), 2.5)
	k.slab(Vector3(0, 0, -16), Vector2(14, 8), 3.0)
	k.sparks_line(Vector3(0, 0.1, -5), Vector3(0, 0.1, -11), 4)
	k.route_point(Vector3(0, 0, -16))
	# --- B. Push-block press -------------------------------------------------------
	k.hint(Vector3(-4, 0, -16), Vector3(6, 3, 6), "HINT_PUSH", 6.0)
	k.push_block(Vector3(-4, 0, -14), Vector3(0, 0, 1))
	var press_plate: PressurePlate = k.plate(Vector3(-4, 0, -19.5), 3.0)
	var hall_gate: PoweredMover = k.gate(Vector3(0, 0, -20.2), 4.0, 3.4)
	k.platform(Vector3(-4.5, 1.7, -20.2), Vector3(5, 3.4, 0.6), {"alt": true})
	k.platform(Vector3(4.5, 1.7, -20.2), Vector3(5, 3.4, 0.6), {"alt": true})
	k.puzzle("hall_gate", &"any", [press_plate], [hall_gate])
	k.sparks_ring(Vector3(3, 0, -16), 1.6, 6)
	k.checkpoint(Vector3(5, 0, -14), 180)
	# --- C. Slam floor + cellar secret ---------------------------------------------------
	k.slab(Vector3(0, 0, -30), Vector2(18, 18), 3.0)
	k.route_point(Vector3(0, 0, -24))
	k.hint(Vector3(-5, 0, -27), Vector3(6, 3, 5), "HINT_SLAM", 6.0)
	# Cracked floor patch over a cellar (the slab has a hole under it).
	k.slab(Vector3(-11, 0, -30), Vector2(4, 18), 3.0)
	k.breakable(Vector3(-7.5, -0.2, -30), Vector3(3, 0.4, 3), &"slam", "w1_l2:cellar_floor")
	k.slab(Vector3(-7.5, 0, -26.75), Vector2(3, 3.5), 3.0)
	k.slab(Vector3(-7.5, 0, -33.25), Vector2(3, 3.5), 3.0)
	k.slab(Vector3(-7.5, -4.0, -30), Vector2(6, 6), 1.0, {"top": Color("8a5a2b"), "side": Color("6b4a2a")})
	k.ticket(Vector3(-8.5, -4.0, -31))
	k.sparks_ring(Vector3(-7.5, -4.0, -30), 1.6, 5)
	k.slab(Vector3(-5.2, -2.0, -30), Vector2(1.6, 2.2), 1.0, {"alt": true})  # step out of the cellar
	# Heavy slam plate raises the bridge across the belt pit.
	var slam_plate: PressurePlate = k.slam_plate(Vector3(4, 0, -32))
	k.slab(Vector3(0, -6.0, -45), Vector2(18, 10), 1.0, {"top": Color("3a3346"), "side": Color("2a2230")})
	k.hazard(Vector3(0, -6.0, -45), Vector3(18, 1, 10), &"respawn")
	var bridge: PoweredMover = k.bridge(Vector3(0, -0.25, -45), Vector3(3, 0.5, 12.2))
	k.puzzle("slam_bridge", &"all", [slam_plate], [bridge], {"hint": "HINT_SLAM"})
	k.sparks_line(Vector3(2, 0, -29), Vector3(6, 0, -34), 5)
	k.route_point(Vector3(0, 0, -38))
	k.route_point(Vector3(0, 0, -50.5))
	# --- D. Hold-and-race: Defko holds the plate, Ćaki pulls the timed lever ----------------
	k.slab(Vector3(0, 0, -56), Vector2(18, 10), 3.0)
	k.checkpoint(Vector3(-6, 0, -52.5), 180)
	k.hint(Vector3(0, 0, -54), Vector3(10, 3, 4), "HINT_HOLD_PLATE", 7.0)
	var hold_plate: PressurePlate = k.plate(Vector3(-5, 0, -57), 1.0)
	var timed: Lever = k.lever(Vector3(5, 0, -58), 180, {"timed": true, "duration": 9.0, "complex": true})
	var race_gate: PoweredMover = k.gate(Vector3(0, 0, -61.2), 4.0, 3.4)
	k.platform(Vector3(-5.5, 1.7, -61.2), Vector3(7, 3.4, 0.6), {"alt": true})
	k.platform(Vector3(5.5, 1.7, -61.2), Vector3(7, 3.4, 0.6), {"alt": true})
	k.puzzle("race_gate", &"all", [hold_plate, timed], [race_gate], {"latch": false, "hint": "HINT_TIMED"})
	# Beyond the gate: moving platforms over a pit, then a ledge that latches the gate open.
	k.slab(Vector3(0, -6.0, -72), Vector2(20, 18), 1.0, {"top": Color("3a3346"), "side": Color("2a2230")})
	k.hazard(Vector3(0, -6.0, -72), Vector3(20, 1, 18), &"respawn")
	k.moving(Vector3(0, -0.3, -64.5), Vector3(3, 0.6, 3), [Vector3(0, 0, -6)], 3.0, {"wait": 0.5})
	k.moving(Vector3(-3, -0.3, -73), Vector3(3, 0.6, 3), [Vector3(6, 0, 0)], 3.0, {"wait": 0.5})
	k.moving(Vector3(0, -0.3, -77), Vector3(3, 0.6, 3), [Vector3(0, 2.0, -3.5)], 2.0, {"wait": 0.6})
	k.sparks_line(Vector3(0, 0.3, -64.5), Vector3(0, 0.3, -70), 4)
	k.sparks_line(Vector3(-3, 0.3, -73), Vector3(3, 0.3, -73), 4)
	k.slab(Vector3(0, 2.0, -85), Vector2(16, 10), 8.0)
	var latch_plate: PressurePlate = k.plate(Vector3(-4, 2.0, -82), 1.0, true)
	var latch_gate: PoweredMover = k.gate(Vector3(6, 0, -61.2), 3.0, 3.4)
	k.puzzle("return_gate", &"all", [latch_plate], [race_gate, latch_gate], {"persistent": true})
	k.route_point(Vector3(0, 2.0, -82), &"caki", "moving platform race")
	# --- E. Flywheel climb to the exit ------------------------------------------------------
	k.prop("gear_large", Vector3(0, 2.0, -92), 0, 2.4)
	k.prop("piston", Vector3(-6, 2.0, -88), 0)
	k.prop("generator", Vector3(6, 2.0, -88), 0)
	k.rotating(Vector3(0, 3.0, -89.5), Vector3(5, 0.5, 1.6), 25.0, {"disc": false})
	k.slab(Vector3(4, 3.4, -91), Vector2(3, 3), 2.0, {"alt": true})
	k.slab(Vector3(0, 4.8, -93), Vector2(5, 3), 3.0)
	k.route_point(Vector3(4, 3.4, -91))
	k.route_point(Vector3(0, 4.8, -93))
	k.exit_portal(Vector3(0, 4.8, -93.5), 0)
	k.sparks_arc(Vector3(0, 2.0, -86), Vector3(4, 3.4, -91), 4, 1.4)
	# --- Optional: shelf loop ticket + conveyor-end ticket ------------------------------------
	k.moving(Vector3(7, 0.6, -24), Vector3(2.5, 0.5, 2.5), [Vector3(0, 3.0, 0), Vector3(0, 3.0, -6)], 2.0, {"loop": true, "wait": 0.8})
	k.slab(Vector3(7, 3.8, -34), Vector2(3, 4), 1.0, {"alt": true})
	k.ticket(Vector3(7, 3.8, -35))
	k.sparks_column(Vector3(7, 1.0, -24), 2.6, 4)
	k.slab(Vector3(-8, 2.0, -86), Vector2(3, 3), 1.0, {"alt": true})
	k.slab(Vector3(-11, 3.5, -88), Vector2(2.5, 2.5), 1.0, {"alt": true})
	k.ticket(Vector3(-11, 3.5, -88))
	k.enemy(&"clean_bot", Vector3(3, 0, -55), [Vector3(-6, 0, 0), Vector3(0, 0, 0)])
	k.enemy(&"spring_bot", Vector3(-3, 2.0, -86))
	k.heart(Vector3(6, 0, -52.5))
	k.scatter(["gear_small", "pipe_elbow", "valve_wheel", "barrel", "crate"], Vector3(0, 0, -56), Vector2(8, 4), 10)
	k.scatter(["flower_daisy", "bush_b", "mushroom_a"], Vector3(0, 0, -30), Vector2(8, 8), 12)
	k.grass_field(Vector3(0, 0, -30), Vector2(8, 8), 500)
	k.prop("tree_canopy_large", Vector3(24, -4, -40), 0, 1.5)
	k.prop("tree_canopy_large", Vector3(-26, -4, -70), 90, 1.6)
	k.sparks_trail_to_total([Vector3(-6, 0, 2), Vector3(-6, 0, -10), Vector3(6, 0, -12), Vector3(6, 2.0, -86), Vector3(-4, 2.0, -88)])
