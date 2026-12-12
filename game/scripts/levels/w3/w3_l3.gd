extends LevelBase
## World 3 — Level 3: THE IMPOSSIBLE TOWER
## Multi-directional traversal up a tower of rotating rooms. Perspective
## puzzle: rotate the ring floors so their gaps line up into a staircase.
## Advanced switching: Defko slams the gravity crystals loose, Ćaki grapples
## between floors, then both hold the twin plates of the observatory.
## Landmark: the inverted observatory dome floating above the tower.


func build(k: LevelKit) -> void:
	var road := Color("8c86a8")
	var night := Color("2e2a5a")
	var neon := Color("ff4fd8")
	var cyan := Color("3ef2ff")
	var gold := Color("ffc94a")
	# --- Ground floor ---------------------------------------------------------------
	k.slab(Vector3(0, 0, 0), Vector2(22, 22), 4.0, {"top": road, "side": night})
	k.spawn(Vector3(0, 0, 8), Vector3(0, 0, -1))
	k.prop("tower_round", Vector3(-9, 0, -9), 0, 1.0)
	k.prop("gravity_crystal", Vector3(8, 0, 6), 0, 1.4)
	k.prop("neon_sign_frame", Vector3(-8, 0, 6), 40)
	k.sparks_ring(Vector3(0, 0, 3), 3.0, 8)
	# Floor 1 (y 4): reached by stairs of ring segments that rotate (pulse lever).
	var ring1: RotatingPlatform = k.rotating(Vector3(0, 3.7, -4), Vector3(10, 0.6, 3), 0.0, {"stepwise": true, "step": 90.0, "top": cyan, "side": night})
	ring1.rotation_degrees.y = 90
	var r1_lever: Lever = k.lever(Vector3(4, 0, 2), 180, {"pulse": true})
	r1_lever.pulled.connect(ring1.activate)
	k.slab(Vector3(0, 1.4, 1.5), Vector2(4, 2), 4.0, {"top": road, "side": night})
	k.slab(Vector3(0, 2.7, -0.5), Vector2(4, 2), 4.0, {"top": road, "side": night})
	k.slab(Vector3(0, 5.2, -10.5), Vector2(10, 5), 1.0, {"top": road, "side": night})
	k.hint(Vector3(0, 0, 3), Vector3(8, 3, 4), "HINT_RESET", 5.0)
	k.route_point(Vector3(0, 1.4, 1.5), &"any")
	k.route_point(Vector3(0, 2.7, -0.5), &"any")
	k.route_point(Vector3(0, 4.0, -4), &"puzzle", "rotate ring floor")
	k.route_point(Vector3(0, 5.2, -10.5), &"any")
	k.checkpoint(Vector3(3, 5.2, -10.5), 180)
	# --- Floor 2 (y 9.5): Defko slams the crystal floor; Ćaki grapples ---------------------
	k.breakable(Vector3(-3, 5.0, -10.5), Vector3(2.6, 0.4, 2.6), &"slam", "w3_l3:crystal_floor")
	k.slab(Vector3(-3, 1.5, -10.5), Vector2(3, 3), 1.0, {"top": gold, "side": night})
	k.ticket(Vector3(-3, 1.5, -10.5))
	k.anchor(Vector3(6, 12.0, -14))
	k.slab(Vector3(8, 9.5, -18), Vector2(6, 5), 1.0, {"top": road, "side": night})
	k.route_point(Vector3(8, 9.5, -18), &"caki", "grapple")
	var lift: MovingPlatform = k.moving(Vector3(-4, 4.9, -15), Vector3(3, 0.6, 3), [Vector3(0, 4.6, 0)], 1.6, {"powered": false, "wait": 1.8, "top": neon, "side": night})
	var lift_lever: Lever = k.lever(Vector3(9, 9.5, -19.5), 0, {"complex": true})
	k.puzzle("tower_lift", &"all", [lift_lever], [lift], {"persistent": true})
	k.slab(Vector3(-4, 9.5, -20), Vector2(5, 5), 1.0, {"top": road, "side": night})
	k.slab(Vector3(2, 9.5, -20), Vector2(7, 3), 1.0, {"top": road, "side": night})
	k.route_point(Vector3(-4, 9.5, -20), &"defko", "lift")
	k.enemy(&"gravity_orb", Vector3(2, 9.5, -20))
	k.sparks_arc(Vector3(0, 5.2, -12), Vector3(8, 9.5, -18), 5, 3.0)
	# --- Floor 3 (y 14): rotating room, gaps align as a staircase -------------------------------
	var room: RotatingPlatform = k.rotating(Vector3(0, 12.0, -28), Vector3(12, 0.6, 12), 0.0, {"stepwise": true, "disc": true, "step": 90.0, "top": neon, "side": night})
	# The stair block rides on the room; rotate until it faces the observatory.
	var stair: StaticBody3D = k.platform(Vector3(0, 13.05, -32.5), Vector3(2.4, 1.5, 2.4), {"top": Color("ffc94a"), "side": night})
	stair.reparent.call_deferred(room)
	room.rotation_degrees.y = 90
	var room_lever: Lever = k.lever(Vector3(2, 9.5, -21), 180, {"pulse": true})
	room_lever.pulled.connect(room.activate)
	k.slab(Vector3(0, 10.9, -23.0), Vector2(4, 2.4), 1.0, {"top": cyan, "side": night})
	k.route_point(Vector3(0, 10.9, -23.0), &"any")
	k.route_point(Vector3(0, 12.3, -28), &"any")
	k.route_point(Vector3(0, 13.8, -32.5), &"puzzle", "room rotation aligns the stair block")
	k.checkpoint(Vector3(0, 10.9, -23.0), 180)
	# --- Observatory: twin plates ---------------------------------------------------------------
	k.slab(Vector3(0, 15.2, -38.5), Vector2(12, 8), 1.0, {"top": road, "side": night})
	var twin_a: PressurePlate = k.plate(Vector3(-3, 15.2, -37.5), 1.0)
	var twin_b: PressurePlate = k.plate(Vector3(3, 15.2, -37.5), 3.0)
	var dome_steps: PoweredMover = k.mover(Vector3(0, 16.35, -43.5), Vector3(4, 0.5, 2), Vector3.ZERO, {"appear": true, "top": gold, "side": night})
	var dome_bridge: PoweredMover = k.mover(Vector3(0, 17.75, -46.5), Vector3(4, 0.5, 4), Vector3.ZERO, {"appear": true, "top": gold, "side": night})
	k.puzzle("observatory", &"all", [twin_a, twin_b], [dome_steps, dome_bridge], {"persistent": true, "hint": "HINT_HOLD_PLATE"})
	k.slab(Vector3(0, 19.4, -52), Vector2(8, 7), 1.0, {"top": cyan, "side": night})
	k.route_point(Vector3(0, 15.2, -38.5))
	k.route_point(Vector3(0, 16.6, -43.5), &"any")
	k.route_point(Vector3(0, 18.0, -46.5), &"any")
	k.route_point(Vector3(0, 19.4, -52), &"any")
	k.exit_portal(Vector3(0, 19.4, -53.5), 0)
	var dome := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 7.0
	sph.height = 7.0
	sph.is_hemisphere = true
	dome.mesh = sph
	dome.material_override = MaterialLibrary.toon(Color("4a3f7a"), 0.0)
	dome.position = Vector3(0, 34, -51)
	dome.rotation_degrees.x = 180
	k.decor_root.add_child(dome)
	k.enemy(&"factory_inspector", Vector3(-3, 15.2, -40))
	k.sparks_line(Vector3(-4, 15.2, -36), Vector3(4, 15.2, -36), 5)
	# --- Optional --------------------------------------------------------------------------------
	k.wall_jump_wall(Vector3(12, 8.0, -4), Vector3(0.6, 8, 3))
	k.wall_jump_wall(Vector3(15, 8.0, -4), Vector3(0.6, 8, 3))
	k.slab(Vector3(13.5, 12.2, -8), Vector2(3, 3), 1.0, {"top": gold, "side": night})
	k.ticket(Vector3(13.5, 12.2, -8))
	k.force_zone(Vector3(-10, 9.5, -28), Vector3(4, 12, 4), Vector3.ZERO, 0.28)
	k.slab(Vector3(-10, 9.5, -28), Vector2(4, 4), 1.0, {"top": road, "side": night})
	k.slab(Vector3(-12, 19.0, -32), Vector2(3, 3), 1.0, {"top": gold, "side": night})
	k.ticket(Vector3(-12, 19.0, -32))
	k.heart(Vector3(-5, 9.5, -21))
	for p: Vector3 in [Vector3(-25, 10, -20), Vector3(25, 20, -30), Vector3(-22, 25, -50), Vector3(24, 0, -10)]:
		var b: Node3D = k.prop("city_block_building", p, randf() * 360.0, 1.8)
		b.rotation_degrees.x = randf_range(-90, 90)
	k.sparks_trail_to_total([Vector3(-8, 0, 2), Vector3(8, 0, 2), Vector3(8, 0, -6), Vector3(-10, 9.5, -26), Vector3(-6, 15.2, -40), Vector3(6, 15.2, -40)])
