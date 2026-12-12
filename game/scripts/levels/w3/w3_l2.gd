extends LevelBase
## World 3 — Level 2: THE FLOATING METRO
## Floating trains on schedules, timed hops between stations, a route switch
## that changes which line runs, and companion positioning. Landmark: the
## glowing central interchange ring. Combined puzzle: the companion holds the
## signal plate (keeps the express stopped at the platform) while the player
## rides the shuttle to throw the route switch.


func build(k: LevelKit) -> void:
	var road := Color("8c86a8")
	var night := Color("2e2a5a")
	var neon := Color("ff4fd8")
	var cyan := Color("3ef2ff")
	var lime := Color("c6ff4a")
	# --- A. Station 1 -------------------------------------------------------------
	k.slab(Vector3(0, 0, 0), Vector2(16, 10), 4.0, {"top": road, "side": night})
	k.spawn(Vector3(0, 0, 3), Vector3(0, 0, -1))
	k.prop("street_light_modern", Vector3(-6, 0, 2), 0)
	k.prop("neon_sign_frame", Vector3(5, 0, 3), -30)
	k.prop("train_car", Vector3(-12, 0, 0), 0, 0.9)
	k.sparks_line(Vector3(-4, 0, 1), Vector3(4, 0, 1), 5)
	k.hint(Vector3(0, 0, -3), Vector3(10, 3, 3), "HINT_TRAIN", 6.0)
	# Train 1: a long car shuttling between station 1 and station 2.
	k.moving(Vector3(0, -0.4, -9), Vector3(4, 0.6, 7), [Vector3(0, 0, -16)], 4.0, {"wait": 2.2, "top": cyan, "side": night})
	k.slab(Vector3(0, 0, -32), Vector2(16, 10), 4.0, {"top": road, "side": night})
	k.route_point(Vector3(0, 0, -32), &"train", "metro car")
	k.checkpoint(Vector3(-5, 0, -30), 180)
	k.sparks_line(Vector3(0, 0.2, -9), Vector3(0, 0.2, -24), 6)
	# --- B. Route switching ----------------------------------------------------------------
	# Line A (east) runs by default; the switch stops it and starts Line B (west).
	var line_a: MovingPlatform = k.moving(Vector3(10, -0.4, -32), Vector3(4, 0.6, 6), [Vector3(10, 0, 0)], 5.0, {"wait": 1.5, "top": neon, "side": night})
	var line_b: MovingPlatform = k.moving(Vector3(-10, -0.4, -32), Vector3(4, 0.6, 6), [Vector3(0, 0, -14)], 3.5, {"wait": 2.0, "top": lime, "side": night, "powered": false})
	k.slab(Vector3(24, 0, -32), Vector2(6, 6), 4.0, {"top": road, "side": night})  # dead-end platform (ticket)
	k.ticket(Vector3(25, 0, -32))
	var route_switch: Lever = k.lever(Vector3(5, 0, -35), 180, {"complex": true})
	var inv: Inverter = k.inverter([line_a])
	k.puzzle("route_switch", &"any", [route_switch], [line_b, inv], {"latch": false})
	k.slab(Vector3(-10, 0, -52), Vector2(8, 8), 4.0, {"top": road, "side": night})
	k.route_point(Vector3(-10, 0, -52), &"train", "line B")
	k.sparks_line(Vector3(-10, 0.2, -36), Vector3(-10, 0.2, -47), 5)
	# --- C. Signal plate + express (combined) -------------------------------------------------
	var signal_plate: PressurePlate = k.plate(Vector3(-12, 0, -50), 1.0)
	k.hint(Vector3(-10, 0, -52), Vector3(6, 3, 6), "HINT_HOLD_PLATE", 7.0)
	var express: MovingPlatform = k.moving(Vector3(-6, -0.4, -58), Vector3(4, 0.6, 6), [Vector3(12, 4.0, -10)], 6.0, {"wait": 0.4, "top": cyan, "side": night})
	var hold_express := k.inverter([express])
	k.puzzle("signal", &"all", [signal_plate], [hold_express], {"latch": false, "celebrate": false})
	k.slab(Vector3(10, 4.0, -72), Vector2(10, 8), 4.0, {"top": road, "side": night})
	k.route_point(Vector3(10, 4.0, -72), &"train", "express (held by companion)")
	k.checkpoint(Vector3(6, 4.0, -70), 180)
	k.enemy(&"factory_inspector", Vector3(12, 4.0, -73))
	# --- D. Interchange ring & exit ------------------------------------------------------------
	k.rotating(Vector3(10, 4.2, -81), Vector3(8, 0.5, 8), 18.0, {"disc": true, "top": neon, "side": night})
	k.slab(Vector3(10, 5.4, -90), Vector2(6, 6), 2.0, {"top": road, "side": night})
	k.route_point(Vector3(10, 4.45, -81), &"any")
	k.route_point(Vector3(10, 5.4, -90))
	k.exit_portal(Vector3(10, 5.4, -91), 0)
	var ring := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 6.5
	tor.outer_radius = 7.2
	tor.rings = 64
	ring.mesh = tor
	ring.material_override = MaterialLibrary.toon(cyan, 2.0)
	ring.position = Vector3(10, 12, -88)
	ring.rotation_degrees.x = 90
	k.decor_root.add_child(ring)
	k.sparks_ring(Vector3(10, 4.45, -81), 3.0, 8)
	# --- Optional ---------------------------------------------------------------------------------
	k.slab(Vector3(-4, 3.0, -16), Vector2(3, 3), 1.0, {"top": neon, "side": night})
	k.force_zone(Vector3(-4, -2, -14), Vector3(4, 10, 4), Vector3.ZERO, 0.3)
	k.ticket(Vector3(-4, 3.0, -16))
	k.anchor(Vector3(0, 10.0, -60))
	k.slab(Vector3(-2, 9.0, -64), Vector2(3, 3), 1.0, {"top": lime, "side": night})
	k.ticket(Vector3(-2, 9.0, -64))
	k.heart(Vector3(-13, 0, -54))
	for i: int in 6:
		var t: Node3D = k.prop("train_car", Vector3(-30 + i * 12, randf_range(-8, 14), -40 - i * 9), randf() * 360.0, 1.0)
		t.rotation_degrees.z = randf_range(-30, 30)
	k.sparks_trail_to_total([Vector3(-6, 0, -2), Vector3(6, 0, -2), Vector3(6, 0, -30), Vector3(14, 4.0, -70), Vector3(14, 4.0, -74)])
