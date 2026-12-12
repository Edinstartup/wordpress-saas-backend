extends LevelBase
## World 3 — Level 1: SIDEWAYS STREET
## Gravity-changing zones (purple low-gravity fields and gravity lifts),
## rotating street segments and spatial puzzles. Landmark: the upside-down
## clock tower hanging from a floating city block above the end of the street.
## Spatial puzzle: rotate the sideways street segments until their roads face
## up and form a bridge. Combined: Defko weighs down the neon billboard while
## Ćaki wall-jumps the billboard faces to the junction lever.


func build(k: LevelKit) -> void:
	var road := Color("8c86a8")
	var night := Color("2e2a5a")
	var neon := Color("ff4fd8")
	var cyan := Color("3ef2ff")
	# --- A. Street chunk start -----------------------------------------------------
	k.slab(Vector3(0, 0, 0), Vector2(16, 16), 4.0, {"top": road, "side": night})
	k.spawn(Vector3(0, 0, 5), Vector3(0, 0, -1))
	k.prop("street_light_modern", Vector3(-6, 0, 3), 0)
	k.prop("street_light_modern", Vector3(6, 0, -3), 180)
	k.prop("city_block_building", Vector3(-10, 0, -2), 90, 1.0, Vector3(6, 6, 6))
	k.prop("neon_sign_frame", Vector3(6, 0, 5), -60)
	k.sparks_line(Vector3(-3, 0, 2), Vector3(3, 0, 2), 5)
	# Low-gravity leap over the void (jumps become long and floaty).
	k.hint(Vector3(0, 0, -6), Vector3(10, 3, 4), "HINT_GRAVITY", 6.0)
	k.force_zone(Vector3(0, -2, -14), Vector3(10, 10, 14), Vector3.ZERO, 0.32)
	k.slab(Vector3(0, 0, -24), Vector2(12, 8), 4.0, {"top": road, "side": night})
	k.sparks_arc(Vector3(0, 0, -9), Vector3(0, 0, -19), 6, 3.5)
	k.route_point(Vector3(0, 0, -24), &"gravity", "low-gravity leap")
	k.checkpoint(Vector3(4, 0, -22), 180)
	# --- B. Rotating street segments (spatial puzzle) ----------------------------------
	k.hint(Vector3(0, 0, -26), Vector3(10, 3, 3), "HINT_RESET", 5.0)
	var seg_a: RotatingPlatform = k.rotating(Vector3(0, -0.3, -32), Vector3(4, 0.6, 7), 0.0, {"stepwise": true, "axis": Vector3(0, 0, 1), "top": cyan, "side": night})
	var seg_b: RotatingPlatform = k.rotating(Vector3(0, -0.3, -39.5), Vector3(4, 0.6, 7), 0.0, {"stepwise": true, "axis": Vector3(0, 0, 1), "top": neon, "side": night})
	seg_a.rotation_degrees.z = 90
	seg_b.rotation_degrees.z = 180
	var rot_lever_a: Lever = k.lever(Vector3(-4, 0, -27), 180, {"pulse": true})
	var rot_lever_b: Lever = k.lever(Vector3(4, 0, -27), 180, {"pulse": true})
	rot_lever_a.pulled.connect(seg_a.activate)
	rot_lever_b.pulled.connect(seg_b.activate)
	k.slab(Vector3(0, 0, -47), Vector2(12, 8), 4.0, {"top": road, "side": night})
	k.route_point(Vector3(0, 0, -32), &"puzzle", "rotate segments")
	k.route_point(Vector3(0, 0, -47), &"puzzle")
	k.sparks_line(Vector3(0, 0.2, -30), Vector3(0, 0.2, -43), 6)
	# --- C. Gravity lift + neon billboard (combined) -------------------------------------------
	k.force_zone(Vector3(-4, 0, -49), Vector3(2.5, 9, 2.5), Vector3(0, 9.5, 0))
	k.slab(Vector3(-4, 7.5, -53), Vector2(6, 4), 1.0, {"top": road, "side": night})
	k.route_point(Vector3(-4, 7.5, -53), &"wind", "gravity lift")
	var billboard_plate: PressurePlate = k.plate(Vector3(3, 0, -49), 3.0)
	k.wall_jump_wall(Vector3(5.5, 4.5, -53), Vector3(0.6, 9, 3))
	k.wall_jump_wall(Vector3(8.5, 4.5, -53), Vector3(0.6, 9, 3))
	k.slab(Vector3(7, 8.5, -56.5), Vector2(4, 3), 1.0, {"top": neon, "side": night})
	var junction: Lever = k.lever(Vector3(7, 8.5, -57.5), 0, {"complex": true})
	var neon_bridge: PoweredMover = k.bridge(Vector3(0, 7.25, -62), Vector3(3, 0.5, 14))
	k.puzzle("neon_bridge", &"all", [billboard_plate, junction], [neon_bridge], {"persistent": true, "hint": "HINT_HOLD_PLATE"})
	k.sparks_column(Vector3(7, 1.0, -53), 6.5, 5)
	k.enemy(&"gravity_orb", Vector3(-4, 7.5, -54))
	# --- D. Clock-tower plaza and exit ----------------------------------------------------------
	k.slab(Vector3(0, 7.5, -74), Vector2(14, 12), 1.0, {"top": road, "side": night})
	k.route_point(Vector3(0, 7.5, -62), &"any")
	k.route_point(Vector3(0, 7.5, -74))
	k.checkpoint(Vector3(-5, 7.5, -70), 180)
	var clock: Node3D = k.prop("clock_face_broken", Vector3(0, 22, -84), 0, 3.0)
	clock.rotation_degrees.z = 180
	k.prop("city_block_building", Vector3(0, 26, -86), 0, 2.0).rotation_degrees.z = 180
	k.enemy(&"gravity_orb", Vector3(3, 7.5, -75))
	k.slab(Vector3(0, 8.9, -80.5), Vector2(4, 3), 2.0, {"top": cyan, "side": night})
	k.route_point(Vector3(0, 8.9, -80.5))
	k.exit_portal(Vector3(0, 8.9, -81.5), 0)
	k.sparks_ring(Vector3(0, 7.5, -74), 4.0, 8)
	# --- Optional --------------------------------------------------------------------------------
	k.force_zone(Vector3(12, -2, -24), Vector3(6, 14, 6), Vector3.ZERO, 0.25)
	k.slab(Vector3(12, 5.0, -24), Vector2(3, 3), 1.0, {"top": neon, "side": night})
	k.ticket(Vector3(12, 5.0, -24))
	k.slab(Vector3(8, 0, -24), Vector2(3, 4), 4.0, {"top": road, "side": night})
	k.slab(Vector3(-12, 3.0, -47), Vector2(4, 4), 1.0, {"top": cyan, "side": night})
	k.anchor(Vector3(-9, 7.0, -45))
	k.ticket(Vector3(-12, 3.0, -47))
	k.slab(Vector3(10, 11.5, -74), Vector2(3, 3), 1.0, {"top": neon, "side": night})
	k.force_zone(Vector3(7, 7.5, -74), Vector3(2.5, 6, 2.5), Vector3(0, 8.0, 0))
	k.ticket(Vector3(10, 11.5, -74))
	k.heart(Vector3(-4, 0, -45))
	for p: Vector3 in [Vector3(-22, 10, -30), Vector3(24, 4, -50), Vector3(-20, -6, -70), Vector3(22, 14, -10)]:
		var b: Node3D = k.prop("city_block_building", p, randf() * 360.0, 1.6)
		b.rotation_degrees.z = randf_range(-40, 40) + (180.0 if p.y > 8 else 0.0)
	k.prop("train_car", Vector3(-18, 6, -60), 70, 1.0).rotation_degrees.z = 25
	k.sparks_trail_to_total([Vector3(-6, 0, -1), Vector3(-6, 0, 4), Vector3(8, 0, -22), Vector3(-6, 7.5, -78), Vector3(6, 7.5, -78)])
