extends LevelBase
## World 2 — Level 3: THE SKY BAKERY
## Wind currents, vertical traversal through a flying bakery, rotating whisk
## machinery and Ćaki's new AIR DASH. Landmark: the giant floating oven with
## a glowing door at the summit. Character sections: Ćaki dashes across the
## icing gaps; Defko slams through dough floors to drop counterweights.
## Combined puzzle: Defko's slam drops the dough counterweight while Ćaki
## rides the updraft to grapple the oven lever.


func build(k: LevelKit) -> void:
	var cream := Color("fff4e0")
	var biscuit := Color("e8b96a")
	var pink := Color("ffb3c8")
	var lav := Color("c9b6f2")
	# --- A. Cloud dock ---------------------------------------------------------------
	k.slab(Vector3(0, 0, 0), Vector2(18, 14), 2.0, {"top": Color("ffffff"), "side": Color("e8e0f0")})
	k.spawn(Vector3(0, 0, 4), Vector3(0, 0, -1))
	k.prop("cloud_puff", Vector3(-7, 0, 3), 0, 1.5)
	k.prop("balloon", Vector3(6, 0, 4), 0, 1.4)
	k.prop("cupcake_house", Vector3(-6, 0, -4), 30, 0.8, Vector3(4, 5, 4))
	k.sparks_line(Vector3(-3, 0, 2), Vector3(3, 0, 2), 5)
	k.hint(Vector3(0, 0, -4), Vector3(8, 3, 4), "HINT_WIND", 6.0)
	# Updraft column to the first bakery floor (y 8).
	k.force_zone(Vector3(4, 0, -6), Vector3(3, 10, 3), Vector3(0, 10.0, 0))
	k.slab(Vector3(4, 8.0, -11), Vector2(8, 5), 1.0, {"top": cream, "side": biscuit})
	k.route_point(Vector3(4, 8.0, -11), &"wind", "updraft")
	k.sparks_column(Vector3(4, 1.5, -6), 6.0, 5)
	# --- B. Icing gaps (air dash) + Defko's dough floor ----------------------------------------
	k.hint(Vector3(4, 8.0, -11), Vector3(8, 3, 4), "HINT_AIRDASH", 6.0)
	k.slab(Vector3(4, 8.0, -21), Vector2(4, 4), 1.0, {"top": pink, "side": cream})
	k.slab(Vector3(-4, 8.0, -25), Vector2(4, 4), 1.0, {"top": lav, "side": cream})
	k.sparks_line(Vector3(4, 8.6, -14), Vector3(4, 8.6, -19), 4)
	k.route_point(Vector3(4, 8.0, -21), &"caki", "air dash gap")
	# Defko's route: bridge appears when the counterweight drops (slam the dough floor).
	k.slab(Vector3(-6, 8.0, -12), Vector2(6, 5), 1.0, {"top": cream, "side": biscuit})
	k.breakable(Vector3(-6, 7.8, -12), Vector3(2.6, 0.4, 2.6), &"slam", "w2_l3:dough_floor")
	k.slab(Vector3(-6, 3.0, -12), Vector2(4, 4), 1.0, {"top": biscuit, "side": biscuit})
	var counter_plate: PressurePlate = k.plate(Vector3(-6, 3.0, -12), 3.0)
	k.liftable(Vector3(-7, 8.0, -10.5), 1, Color(0, 0, 0, 0), &"dough", "barrel")
	k.force_zone(Vector3(-9, 3.0, -12), Vector3(2.5, 7, 2.5), Vector3(0, 9.0, 0))
	var icing_bridge: PoweredMover = k.bridge(Vector3(0, 7.75, -18), Vector3(3, 0.5, 9))
	k.puzzle("counterweight", &"all", [counter_plate], [icing_bridge], {"persistent": true, "hint": "HINT_SLAM"})
	k.route_point(Vector3(0, 8.0, -18), &"any", "after counterweight bridge")
	k.checkpoint(Vector3(-4, 8.0, -25), 180)
	# --- C. Whisk machinery (rotating platforms) up to y 14 -------------------------------------
	k.rotating(Vector3(-4, 9.5, -31), Vector3(7, 0.5, 1.6), 30.0, {"top": Color("e0e0e8"), "side": Color("a0a0b0")})
	k.slab(Vector3(-4, 10.8, -37), Vector2(4, 4), 1.0, {"top": cream, "side": biscuit})
	k.rotating(Vector3(1, 12.0, -39), Vector3(4, 0.5, 4), 45.0, {"disc": true, "top": pink, "side": cream})
	k.slab(Vector3(6, 13.4, -40), Vector2(4, 4), 1.0, {"top": cream, "side": biscuit})
	k.route_point(Vector3(-4, 9.5, -31), &"any")
	k.route_point(Vector3(-4, 10.8, -37))
	k.route_point(Vector3(1, 12.2, -39))
	k.route_point(Vector3(6, 13.4, -40))
	k.enemy(&"flyer_bot", Vector3(-4, 10.8, -36))
	k.sparks_arc(Vector3(-4, 10.8, -37), Vector3(6, 13.4, -40), 6, 2.0)
	# --- D. Oven summit: combined lever ----------------------------------------------------------
	k.slab(Vector3(6, 13.4, -48), Vector2(10, 8), 1.0, {"top": cream, "side": biscuit})
	k.checkpoint(Vector3(8, 13.4, -45), 180)
	k.prop("generator", Vector3(9, 13.4, -50), 0, 1.6)
	var oven_plate: PressurePlate = k.plate(Vector3(3, 13.4, -46), 3.0)
	k.force_zone(Vector3(6, 13.4, -51), Vector3(2.5, 7, 2.5), Vector3(0, 9.0, 0))
	k.anchor(Vector3(6, 22.5, -54))
	k.slab(Vector3(6, 19.6, -57), Vector2(4, 3), 1.0, {"top": pink, "side": cream})
	var oven_lever: Lever = k.lever(Vector3(6, 19.6, -57.8), 0, {"complex": true})
	var oven_lift: MovingPlatform = k.moving(Vector3(2, 13.1, -51), Vector3(3, 0.5, 3), [Vector3(0, 6.5, 0)], 2.0, {"powered": false, "wait": 2.0, "top": pink, "side": cream})
	k.slab(Vector3(2, 19.6, -55), Vector2(3, 3), 1.0, {"top": pink, "side": cream})
	var exit_portal: ExitPortal = null
	k.slab(Vector3(4, 19.6, -60), Vector2(8, 4), 1.0, {"top": cream, "side": biscuit})
	k.puzzle("oven", &"all", [oven_plate, oven_lever], [oven_lift], {"persistent": true, "hint": "HINT_HOLD_PLATE"})
	k.route_point(Vector3(6, 19.6, -57), &"caki", "updraft + grapple")
	k.route_point(Vector3(2, 19.6, -55), &"defko", "oven lift")
	k.prop("generator", Vector3(1, 19.6, -61), 0, 2.2)
	exit_portal = k.exit_portal(Vector3(6, 19.6, -61), 0)
	# --- Optional ---------------------------------------------------------------------------------
	k.slab(Vector3(14, 8.0, -21), Vector2(3, 3), 1.0, {"top": lav, "side": cream})
	k.slab(Vector3(20, 9.0, -24), Vector2(3, 3), 1.0, {"top": lav, "side": cream})
	k.ticket(Vector3(20, 9.0, -24))  # double air-dash mastery
	k.force_zone(Vector3(-12, 8.0, -30), Vector3(2.5, 12, 2.5), Vector3(0, 10.0, 0))
	k.slab(Vector3(-12, 18.5, -34), Vector2(3, 3), 1.0, {"top": pink, "side": cream})
	k.ticket(Vector3(-12, 18.5, -34))
	k.slab(Vector3(-6, 3.0, -16.5), Vector2(3, 3), 1.0, {"top": biscuit, "side": biscuit})
	k.ticket(Vector3(-6, 3.0, -16.5))  # down through the dough floor (Defko's secret)
	k.heart(Vector3(9, 13.4, -46))
	for p: Vector3 in [Vector3(-20, -4, -20), Vector3(22, 2, -40), Vector3(-18, 6, -60), Vector3(16, -6, 0)]:
		k.prop("cloud_puff", p, randf() * 360.0, 4.0)
	k.sparks_trail_to_total([Vector3(-6, 0, -2), Vector3(-6, 0, 4), Vector3(14, 8.6, -21), Vector3(20, 9.6, -24), Vector3(10, 14.0, -50)])
