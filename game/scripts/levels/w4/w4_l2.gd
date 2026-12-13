extends LevelBase
## World 4 — Level 2: THE SILENT FERRIS WHEEL
## A giant stopped Ferris wheel, water pumps that power it, weight puzzles and
## rotating carousel platforms. Landmark: the wheel itself, lit up once
## restored. Weight puzzle: the scale plate needs 4 units — Defko plus a
## crate. Combined: the companion holds pump plate A while the player works
## pump B; then ride the cabins to the high pier.


func build(k: LevelKit) -> void:
	var sand := Color("f2d6a2")
	var red := Color("e63946")
	var white := Color("ffffff")
	var bulb := Color("ffe066")
	var deep := Color("1b6ca8")
	# --- A. Pier ----------------------------------------------------------------------
	k.slab(Vector3(0, 0, 4), Vector2(20, 12), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.prop("ticket_booth", Vector3(7, 0, 6), -40, 1.0, Vector3(3, 3, 3))
	k.prop("street_lamp", Vector3(-6, 0, 6), 0)
	k.scatter(["buoy", "seashell", "coral_b"], Vector3(0, 0, 4), Vector2(8, 4), 8)
	k.sparks_line(Vector3(-3, 0, 3), Vector3(3, 0, 3), 5)
	k.slab(Vector3(0, -3.0, -20), Vector2(40, 36), 1.0, {"top": sand, "side": deep})
	k.water(Vector3(0, -3.0, -20), Vector3(40, 2.8, 36))
	# --- B. Scale plate (weight 4 = Defko + crate) --------------------------------------------
	k.slab(Vector3(-8, 0, -6), Vector2(8, 8), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.liftable(Vector3(-10, 0, -4), 1)
	var scale_plate: PressurePlate = k.plate(Vector3(-7, 0, -8), 4.5)
	k.hint(Vector3(-8, 0, -6), Vector3(6, 3, 6), "HINT_WEIGHT", 6.0)
	var dock_bridge: PoweredMover = k.bridge(Vector3(-8, -0.25, -14), Vector3(3, 0.5, 8.4))
	k.puzzle("scale", &"all", [scale_plate], [dock_bridge], {"persistent": true})
	k.slab(Vector3(-8, 0, -22), Vector2(8, 8), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.route_point(Vector3(-8, 0, -6))
	k.route_point(Vector3(-8, 0, -14), &"any")
	k.route_point(Vector3(-8, 0, -22))
	k.checkpoint(Vector3(-10, 0, -20), 180)
	k.sparks_line(Vector3(-8, 0.2, -11), Vector3(-8, 0.2, -17), 4)
	# --- C. Twin pumps (combined) power the wheel ------------------------------------------------
	k.slab(Vector3(8, 0, -22), Vector2(8, 8), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.slab(Vector3(0, 0, -22), Vector2(8, 3), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	var pump_a: PressurePlate = k.plate(Vector3(-9, 0, -24), 1.0)
	var pump_b: Lever = k.lever(Vector3(9, 0, -24), 180, {"complex": true})
	k.prop("generator", Vector3(-10, 0, -25.5), 0)
	k.prop("generator", Vector3(10, 0, -25.5), 0)
	var wheel: FerrisWheel = k.ferris_wheel(Vector3(0, 9.5, -32), 8.5, 8, 9.0, 0.0, false)
	k.puzzle("pumps", &"all", [pump_a, pump_b], [wheel], {"persistent": true, "hint": "HINT_HOLD_PLATE"})
	k.hint(Vector3(0, 0, -22), Vector3(8, 3, 3), "HINT_COMPANION", 6.0)
	k.sparks_ring(Vector3(0, 0, -22), 2.0, 6)
	# Wheel loading platform (cabins pass at y ~ 0.6) and the high pier (y 14).
	k.slab(Vector3(0, 0, -28), Vector2(4, 4), 3.0, {"top": white, "side": red})
	k.slab(Vector3(-6, 13.6, -42), Vector2(8, 6), 1.0, {"top": sand, "side": red, "surface": "wood"})
	k.route_point(Vector3(0, 0, -28), &"any")
	k.route_point(Vector3(-6, 13.6, -42), &"ride", "ferris cabin")
	k.sparks_column(Vector3(-4, 14.0, -40), 2.0, 3)
	# --- D. High pier: carousel discs to the exit ---------------------------------------------------
	k.checkpoint(Vector3(-8, 13.6, -41), 180)
	k.rotating(Vector3(-6, 13.9, -49), Vector3(5, 0.5, 5), 30.0, {"disc": true, "top": red, "side": bulb})
	k.rotating(Vector3(0, 14.6, -54), Vector3(5, 0.5, 5), -30.0, {"disc": true, "top": white, "side": red})
	k.slab(Vector3(6, 15.4, -58), Vector2(6, 6), 1.0, {"top": sand, "side": red, "surface": "wood"})
	k.route_point(Vector3(-6, 14.15, -49), &"any")
	k.route_point(Vector3(0, 14.85, -54), &"any")
	k.route_point(Vector3(6, 15.4, -58), &"any")
	k.exit_portal(Vector3(6, 15.4, -59.5), 0)
	k.enemy(&"carnival_puppet", Vector3(6, 15.4, -57))
	k.sparks_arc(Vector3(-6, 14.2, -49), Vector3(6, 15.4, -58), 6, 1.5)
	# --- Optional -----------------------------------------------------------------------------------
	k.slab(Vector3(10, 12.0, -36), Vector2(3, 3), 1.0, {"top": bulb, "side": red})
	k.ticket(Vector3(10, 12.0, -36))  # jump off a cabin near the top
	k.slab(Vector3(14, -3.0, -6), Vector2(3, 3), 0.6, {"top": Color("ff7f6b"), "side": deep})
	k.ticket(Vector3(14, -2.4, -6))
	k.air_pocket(Vector3(12, -1.4, -9), 1.0)
	k.launch_pad(Vector3(8, 0, -20), Vector3(4, 6.5, 2))
	k.slab(Vector3(12, 6.5, -18), Vector2(3, 3), 1.0, {"top": white, "side": red})
	k.ticket(Vector3(12, 6.5, -18))
	k.heart(Vector3(6, 0, -24))
	k.prop("carnival_tent", Vector3(-20, -1, -10), 60, 1.6)
	k.prop("carnival_tent", Vector3(20, -1, -48), -60, 1.6)
	k.prop("coral_a", Vector3(-16, -3, -30), 0, 2.0)
	k.sparks_trail_to_total([Vector3(-12, 0, -2), Vector3(-12, 0, -9), Vector3(12, 0, -20), Vector3(12, 0, -25), Vector3(-9, 13.6, -44)])
