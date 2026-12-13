extends LevelBase
## World 4 — Level 3: THE SUNKEN SHOW
## Underwater exploration of a drowned theatre: air pockets, mechanical valves
## that lower the water in stages, and character routes — Ćaki squeezes
## through the prop-room tunnels, Defko slams the trapdoor and weighs down the
## stage plate. Landmark: the giant clamshell stage with spotlights.


func build(k: LevelKit) -> void:
	var sand := Color("f2d6a2")
	var red := Color("e63946")
	var white := Color("ffffff")
	var deep := Color("1b6ca8")
	var coral := Color("ff7f6b")
	# --- A. Lobby (dry) --------------------------------------------------------------
	k.slab(Vector3(0, 0, 4), Vector2(16, 10), 3.0, {"top": red, "side": Color("8a2a33"), "surface": "wood"})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.prop("ticket_booth", Vector3(-5, 0, 5), 30, 1.0, Vector3(3, 3, 3))
	k.prop("street_lamp", Vector3(5, 0, 6), 0)
	k.sparks_line(Vector3(-3, 0, 2), Vector3(3, 0, 2), 5)
	# The flooded auditorium: water fills it to y 6; valves lower it in stages.
	k.slab(Vector3(0, -6.0, -21.5), Vector2(30, 41), 1.0, {"top": sand, "side": deep})
	var hall: WaterVolume = k.water(Vector3(0, -6.0, -21.5), Vector3(30, 12.0, 41), {"raised": 7.0})
	k.platform(Vector3(-15.2, 0, -21.5), Vector3(0.4, 12, 41), {"top": red, "side": Color("8a2a33")})
	k.platform(Vector3(15.2, 0, -21.5), Vector3(0.4, 12, 41), {"top": red, "side": Color("8a2a33")})
	k.hint(Vector3(0, 0, -1), Vector3(8, 3, 3), "HINT_SWIM", 6.0)
	# Seats rows underwater with air pockets above them.
	for row: int in 4:
		k.slab(Vector3(0, -5.0 + row * 0.6, -10 - row * 4.0), Vector2(20, 2.0), 1.0, {"top": red, "side": Color("8a2a33")})
		k.air_pocket(Vector3(-8 + row * 5.0, -3.0 + row * 0.6, -10 - row * 4.0), 1.2)
		k.spark(Vector3(-6 + row * 4.0, -5.0 + row * 0.6, -10 - row * 4.0))
	# Valve 1 (underwater lever) — lowers the water so the balcony opens.
	var valve1: Lever = k.lever(Vector3(-10, -6.0, -26), 90, {"complex": true})
	k.puzzle("valve1", &"all", [valve1], [hall], {"persistent": true, "hint": "HINT_WATER_LEVEL"})
	k.route_point(Vector3(-10, -6.0, -26), &"swim", "dive to valve 1")
	k.checkpoint(Vector3(4, 0, 2), 180)
	# --- B. Character routes to the stage -----------------------------------------------------
	k.slab(Vector3(0, 1.0, -44), Vector2(28, 10), 8.0, {"top": Color("f4e1c1"), "side": Color("8a2a33"), "surface": "wood"})  # stage
	k.prop("seashell", Vector3(0, 1.0, -48), 0, 6.0)
	# Ćaki route: crawl tunnel through the prop room to the stage-left lever.
	k.slab(Vector3(-12, 1.0, -36), Vector2(6, 6), 8.0, {"top": red, "side": Color("8a2a33")})
	k.crawl_tunnel(Vector3(-12, 1.0, -36), 5.0, 0.0)
	var stage_left: Lever = k.lever(Vector3(-12, 1.0, -41), 0, {"complex": true})
	# Defko route: slam the trapdoor to reach the stage-right weight plate below.
	k.slab(Vector3(12, 1.0, -36), Vector2(6, 6), 8.0, {"top": red, "side": Color("8a2a33")})
	k.breakable(Vector3(12, 0.8, -36), Vector3(2.6, 0.4, 2.6), &"slam", "w4_l3:trapdoor")
	k.slab(Vector3(12, -2.5, -36), Vector2(2.6, 2.6), 1.0, {"top": white, "side": red})
	var stage_right: PressurePlate = k.plate(Vector3(12, -2.5, -36), 3.0)
	var curtain: PoweredMover = k.gate(Vector3(0, 1.0, -49.2), 8.0, 4.5)
	k.puzzle("curtain", &"all", [stage_left, stage_right], [curtain], {"persistent": true})
	k.route_point(Vector3(0, 1.0, -44), &"swim", "stage after valve")
	k.checkpoint(Vector3(0, 1.0, -41), 180)
	k.enemy(&"mech_fish", Vector3(0, -3, -26))
	k.enemy(&"mech_fish", Vector3(6, -4, -18))
	# --- C. Backstage & exit ----------------------------------------------------------------------
	k.slab(Vector3(0, 1.0, -55), Vector2(14, 12), 8.0, {"top": Color("f4e1c1"), "side": Color("8a2a33"), "surface": "wood"})
	k.slab(Vector3(0, 2.4, -62.5), Vector2(6, 3), 3.0, {"top": red, "side": white})
	k.route_point(Vector3(0, 1.0, -56))
	k.route_point(Vector3(0, 2.4, -62.5))
	k.exit_portal(Vector3(0, 2.4, -63.5), 0)
	k.enemy(&"carnival_puppet", Vector3(3, 1.0, -56))
	for s: float in [-1.0, 1.0]:
		var spot := SpotLight3D.new()
		spot.position = Vector3(s * 9, 9, -40)
		spot.light_color = Color("ffe066")
		spot.spot_range = 20
		spot.light_energy = 3.0
		spot.look_at_from_position(spot.position, Vector3(0, 1, -46), Vector3.UP)
		k.decor_root.add_child(spot)
	k.sparks_line(Vector3(-5, 1.0, -44), Vector3(5, 1.0, -44), 6)
	# --- Optional -----------------------------------------------------------------------------------
	k.slab(Vector3(10, -6.0, -12), Vector2(3, 3), 0.6, {"top": coral, "side": deep})
	k.ticket(Vector3(10, -5.4, -12))  # orchestra pit treasure
	k.slab(Vector3(-12, -2.4, -36.0), Vector2(0.01, 0.01), 0.01)
	k.slab(Vector3(-13, 5.0, -44), Vector2(3, 3), 1.0, {"top": white, "side": red})
	k.anchor(Vector3(-10, 8.0, -44))
	k.ticket(Vector3(-13, 5.0, -44))  # balcony box (grapple)
	k.slab(Vector3(12, -2.5, -32.5), Vector2(2.6, 2.6), 1.0, {"top": white, "side": red})
	k.ticket(Vector3(12, -2.5, -32.5))  # under the trapdoor (Defko's route)
	k.heart(Vector3(-5, 1.0, -56))
	k.prop("coral_a", Vector3(-10, -6, -16), 0, 1.6)
	k.prop("coral_b", Vector3(8, -6, -30), 0, 1.8)
	k.prop("carousel_horse", Vector3(6, 1.0, -46), -30, 1.2)
	k.sparks_trail_to_total([Vector3(-6, 0, 5), Vector3(6, 0, 5), Vector3(-8, -5.0, -30), Vector3(8, -5.0, -30), Vector3(6, 1.6, -38.6), Vector3(6, 1.0, -46), Vector3(4, 1.0, -58)])
