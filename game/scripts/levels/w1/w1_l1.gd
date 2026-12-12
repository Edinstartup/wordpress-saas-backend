extends LevelBase
## World 1 — Level 1: THE FORGOTTEN ENTRANCE (tutorial)
## Teaches: movement, camera, jumping, character switching, collecting,
## interaction, Ćaki's double jump, Defko's lift/throw and weight.
## Landmark: the giant canopy tree beside the overgrown workshop gate.
## Rhythm: meadow (safe) → steps (jump) → cliff (switch + double jump,
## lever-powered lift for Defko) → terrace (lift/throw + heavy plate gate)
## → stream crossing with first enemies → courtyard climb to the exit.
## Shortcut: courtyard lever opens the side ramp back to the meadow.
## Secrets: ticket behind the workshop; pillar chain; floating mastery route.


func build(k: LevelKit) -> void:
	# --- A. Start meadow (establishing view toward the canopy tree) -------------
	k.slab(Vector3(0, 0, 0), Vector2(26, 30), 3.0)
	k.spawn(Vector3(0, 0, 10), Vector3(0, 0, -1))
	k.prop("tree_canopy_large", Vector3(-8, 0, -8), 20, 1.0, Vector3(2.2, 6, 2.2))
	k.prop("workshop_building", Vector3(9, 0, 9), -110, 0.9, Vector3(7, 6, 7))
	k.prop("festival_arch", Vector3(0, 0, -13.5), 0, 1.0)
	k.prop("sign_post", Vector3(3, 0, 6), -20)
	for p: Vector3 in [Vector3(-10, 0, 4), Vector3(-6, 0, 12), Vector3(11, 0, -4), Vector3(-11, 0, -12), Vector3(6, 0, -11)]:
		k.prop("flower_daisy", p, randf() * 360.0, 1.2)
	k.scatter(["bush_a", "bush_b", "mushroom_cluster", "flower_tulip"], Vector3(0, 0, 0), Vector2(12, 14), 26)
	k.grass_field(Vector3(0, 0, 0), Vector2(12, 14), 1400)
	k.hint(Vector3(0, 0, 9), Vector3(8, 3, 6), "HINT_MOVE", 6.0)
	k.hint(Vector3(0, 0, -6), Vector3(10, 3, 4), "HINT_JUMP", 5.0)
	k.sparks_line(Vector3(0, 0, 6), Vector3(0, 0, -9), 8)  # 8
	# Secret 1: behind the workshop building.
	k.ticket(Vector3(12, 0, 13.5))
	k.sparks_line(Vector3(8, 0, 14), Vector3(11, 0, 14), 3)  # 11
	# --- B. Stepping platforms -----------------------------------------------------
	k.slab(Vector3(0, 1.0, -18), Vector2(4, 4), 4.0)
	k.slab(Vector3(-2, 2.0, -22.5), Vector2(4, 4), 5.0)
	k.slab(Vector3(3, 2.0, -27), Vector2(4, 4), 5.0, {"alt": true})
	k.slab(Vector3(0, 1.4, -32), Vector2(7, 5), 4.0)
	k.sparks_arc(Vector3(0, 1, -16.5), Vector3(-2, 2, -21.5), 3, 1.2)  # 14
	k.sparks_arc(Vector3(-1, 2, -23.5), Vector3(2.5, 2, -26.5), 3, 1.0)  # 17
	k.sparks_line(Vector3(-2, 1.4, -32), Vector3(2, 1.4, -32), 3)  # 20
	k.route_point(Vector3(0, 1.0, -18))
	k.route_point(Vector3(-2, 2.0, -22.5))
	k.route_point(Vector3(3, 2.0, -27))
	k.route_point(Vector3(0, 1.4, -32))
	# --- C. The cliff: switch to Ćaki, double jump, power Defko's lift ------------
	k.slab(Vector3(0, 4.4, -44), Vector2(22, 12), 6.0)
	k.hint(Vector3(0, 1.4, -32), Vector3(7, 3, 5), "HINT_SWITCH", 7.0)
	k.sparks_column(Vector3(-1.5, 1.4, -34.2), 2.8, 4)  # 24
	k.route_point(Vector3(-1, 4.4, -38.5), &"caki", "double jump up the cliff")
	k.slab(Vector3(5.5, 1.4, -34.5), Vector2(4, 3), 4.0)
	var lift: MovingPlatform = k.moving(Vector3(6.5, 1.4 - 0.3, -36.5), Vector3(3, 0.6, 3), [Vector3(0, 3.0, 0)], 1.6, {"powered": false, "wait": 2.0})
	var cliff_lever: Lever = k.lever(Vector3(4.5, 4.4, -40.5), 180, {"complex": true})
	k.puzzle("cliff_lift", &"all", [cliff_lever], [lift])
	k.hint(Vector3(3, 4.4, -40), Vector3(6, 3, 4), "HINT_MECHANISM", 5.0)
	k.route_point(Vector3(6.5, 4.4, -36.5), &"defko", "lift powered by Ćaki's lever")
	k.prop("gear_large", Vector3(9.5, 4.4, -40), 90, 0.8)
	k.prop("pipe_straight", Vector3(9, 4.4, -46), 0, 1.0)
	# Secret 2: pillar chain for double-jump mastery.
	k.pillar(Vector3(-9.5, 5.8, -41), 0.9, 0.0)
	k.pillar(Vector3(-10, 7.2, -37.8), 0.9, 0.0)
	k.pillar(Vector3(-7, 8.4, -35.5), 1.1, 0.0)
	k.ticket(Vector3(-7, 8.4, -35.5))
	k.sparks_line(Vector3(-9.5, 6.3, -41), Vector3(-10, 7.7, -37.8), 2)  # 26
	# --- D. Terrace: lift & throw + heavy plate gate ----------------------------------
	k.hint(Vector3(-5, 4.4, -42), Vector3(6, 3, 5), "HINT_LIFT", 6.0)
	k.liftable(Vector3(-5, 4.4, -42), 1)
	k.liftable(Vector3(-3, 4.4, -40.5), 1)
	# Socket on an island behind a ditch: has to be thrown in.
	k.slab(Vector3(-7, 4.9, -48), Vector2(3, 3), 6.5, {"alt": true})
	var sock: ObjectSocket = k.socket(Vector3(-7, 4.9, -48))
	var heavy: PressurePlate = k.plate(Vector3(5.5, 4.4, -47), 3.0)
	k.hint(Vector3(5.5, 4.4, -46), Vector3(4, 3, 4), "HINT_WEIGHT", 6.0)
	var terrace_gate: PoweredMover = k.gate(Vector3(0, 4.4, -49.8), 5.0, 3.4)
	k.platform(Vector3(-6.75, 4.4 + 1.7, -49.8), Vector3(8.5, 3.4, 0.6), {"alt": true})
	k.platform(Vector3(6.75, 4.4 + 1.7, -49.8), Vector3(8.5, 3.4, 0.6), {"alt": true})
	k.puzzle("terrace_gate", &"all", [sock, heavy], [terrace_gate], {"hint": "HINT_TERRACE_GATE"})
	k.sparks_ring(Vector3(0, 4.4, -44), 3.0, 8)  # 34
	k.sparks_line(Vector3(3, 4.4, -46.5), Vector3(4.5, 4.4, -46.5), 2)  # 36
	k.route_point(Vector3(0, 4.4, -44))
	k.route_point(Vector3(0, 4.4, -51))
	k.heart(Vector3(8, 4.4, -42))
	# --- E. Stream crossing + first enemies ---------------------------------------------
	k.checkpoint(Vector3(-3, 4.4, -52.5), 180)
	k.slab(Vector3(0, 4.4, -52.5), Vector2(22, 5), 6.0)
	k.slab(Vector3(0, 1.0, -59), Vector2(22, 8), 3.0, {"top": Color("8a7a5a"), "side": Color("6b5a3a")})
	k.water(Vector3(0, 1.0, -59), Vector3(22, 2.2, 8))
	for i: int in 4:
		var x: float = -3.0 + float(i % 2) * 4.0
		var z: float = -56.0 - float(i) * 2.0
		k.pillar(Vector3(x * 0.5, 4.4, z), 0.85, 1.0, {"top": Color("5dbb4c"), "side": Color("7b6a4a")})
		k.spark(Vector3(x * 0.5, 4.4, z))  # 40
		k.prop("lily_pad", Vector3(x * 0.5 + 2.0, 3.2, z + 0.5), randf() * 360.0)
	k.stairs(Vector3(8, 1.0, -61), Vector3(0, 0, 1), 0, 0.3)
	k.slab(Vector3(9.5, 2.6, -59), Vector2(3, 3), 3.0, {"alt": true})  # climb-out step from the water
	k.route_point(Vector3(-1.5, 4.4, -56))
	k.route_point(Vector3(0.5, 4.4, -58))
	k.route_point(Vector3(-1.5, 4.4, -60))
	k.route_point(Vector3(0.5, 4.4, -62))
	k.prop("waterfall_rock_lip", Vector3(-11, 4.4, -59), 90, 1.4)
	# --- F. Courtyard ------------------------------------------------------------------------
	k.slab(Vector3(0, 4.4, -74), Vector2(24, 20), 6.0)
	k.hint(Vector3(0, 4.4, -66), Vector3(10, 3, 4), "HINT_STOMP", 5.0)
	k.enemy(&"spring_bot", Vector3(-4, 4.4, -70), [Vector3(4, 0, 0), Vector3(0, 0, 0)])
	k.enemy(&"spring_bot", Vector3(5, 4.4, -74))
	k.sparks_line(Vector3(-6, 4.4, -66), Vector3(6, 4.4, -66), 7)  # 47
	k.sparks_ring(Vector3(0, 4.4, -74), 4.0, 10)  # 57
	k.prop("gear_large", Vector3(-10, 4.4, -80), 0, 1.2)
	k.prop("piston", Vector3(-8, 4.4, -70), 0)
	k.prop("generator", Vector3(9, 4.4, -82), -30)
	k.prop("barrel", Vector3(-9, 4.4, -66), 0)
	k.prop("crate", Vector3(-10, 4.4, -67.5), 15)
	k.scatter(["flower_daisy", "mushroom_a", "bush_a", "grass_clump"], Vector3(0, 4.4, -74), Vector2(11, 9), 18)
	k.grass_field(Vector3(0, 4.4, -74), Vector2(11, 9), 900)
	# Final climb on giant tree stumps.
	k.pillar(Vector3(-3, 5.6, -79), 1.3, 4.4, {"top": Color("c87533"), "side": Color("8a5a2b")})
	k.pillar(Vector3(0, 6.8, -81.5), 1.3, 4.4, {"top": Color("c87533"), "side": Color("8a5a2b")})
	k.pillar(Vector3(3.5, 8.0, -82), 2.0, 4.4, {"top": Color("c87533"), "side": Color("8a5a2b")})
	k.sparks_arc(Vector3(-3, 5.6, -79), Vector3(0, 6.8, -81.5), 3, 1.2)  # 60
	k.sparks_arc(Vector3(0, 6.8, -81.5), Vector3(3.5, 8.0, -82), 3, 1.2)  # 63
	k.route_point(Vector3(-3, 5.6, -79))
	k.route_point(Vector3(0, 6.8, -81.5))
	k.route_point(Vector3(3.5, 8.0, -82))
	k.exit_portal(Vector3(3.5, 8.0, -82.5), 0)
	# Mastery route over a pit: floating stones to the third ticket.
	k.pillar(Vector3(14, 4.8, -68), 0.8, -6.0, {"alt": true})
	k.pillar(Vector3(17.5, 5.6, -71), 0.8, -6.0, {"alt": true})
	k.pillar(Vector3(20, 6.4, -75), 0.8, -6.0, {"alt": true})
	k.slab(Vector3(21, 6.6, -80), Vector2(3, 3), 1.0, {"alt": true})
	k.ticket(Vector3(21, 6.6, -80))
	k.sparks_line(Vector3(14, 5.3, -68), Vector3(20, 6.9, -75), 6)  # 69
	# --- G. Shortcut ramp back to the meadow (opened from the courtyard) -----------------
	k.ramp(Vector3(-16, 0, -14), Vector3(-16, 4.4, -62), 3.0, 1.0)
	k.slab(Vector3(-16, 4.4, -66), Vector2(4, 8), 6.0)
	k.slab(Vector3(-13, 4.4, -68), Vector2(3, 4), 6.0)
	var sc_gate: PoweredMover = k.gate(Vector3(-16, 4.4, -62.3), 3.2, 3.0)
	var sc_lever: Lever = k.lever(Vector3(-13, 4.4, -69), 0)
	k.puzzle("shortcut", &"all", [sc_lever], [sc_gate], {"persistent": true})
	k.sparks_line(Vector3(-16, 0.4, -18), Vector3(-16, 4.0, -58), 12)  # 81
	# Extra exploration sparks around the meadow and terrace edges.
	k.sparks_ring(Vector3(-8, 0, -8), 3.5, 8)  # 89 (around the canopy tree)
	k.sparks_line(Vector3(-9, 4.4, -46), Vector3(-9, 4.4, -40), 4)  # 93
	k.sparks_line(Vector3(7, 4.4, -64.5), Vector3(10, 4.4, -60), 4)  # 97
	k.sparks_line(Vector3(9.5, 2.6, -59), Vector3(9.5, 2.6, -57.5), 3)  # 100
	# Background landmarks for depth.
	k.prop("tree_canopy_large", Vector3(-26, -2, -60), 0, 1.6)
	k.prop("tree_canopy_large", Vector3(26, -2, -40), 140, 1.4)
	k.prop("cliff_chunk", Vector3(24, -3, -85), 30, 2.5)
	k.prop("cliff_chunk", Vector3(-24, -3, -88), 200, 2.8)
	k.camera_zone(Vector3(0, 1.4, -33), Vector3(8, 6, 6), 6.5, -22.0)
