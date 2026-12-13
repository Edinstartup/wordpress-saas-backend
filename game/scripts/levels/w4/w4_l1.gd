extends LevelBase
## World 4 — Level 1: THE FLOODED ENTRANCE
## Swimming, water-level switches and bobbing buoys. Landmark: the half-sunken
## striped carnival gate with its broken marquee. Environmental puzzle: the
## pump lever drains the ticket plaza to reveal the turnstile path; the
## combined puzzle has Defko sink onto the underwater heavy plate (he is too
## heavy to float) while Ćaki swims up to the marquee valve.


func build(k: LevelKit) -> void:
	var sand := Color("f2d6a2")
	var red := Color("e63946")
	var white := Color("ffffff")
	var deep := Color("1b6ca8")
	# --- A. Boardwalk start ---------------------------------------------------------
	k.slab(Vector3(0, 0, 4), Vector2(18, 12), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.prop("ticket_booth", Vector3(-6, 0, 6), 40, 1.0, Vector3(3, 3, 3))
	k.prop("carnival_tent", Vector3(7, 0, 6), -50, 0.9, Vector3(5, 5, 5))
	k.prop("buoy", Vector3(4, 0, 1), 0)
	k.scatter(["seashell", "coral_a", "buoy"], Vector3(0, 0, 4), Vector2(7, 4), 10)
	k.sparks_line(Vector3(-3, 0, 4), Vector3(3, 0, 4), 5)
	# Flooded plaza (water 3 m deep) with bobbing buoys.
	k.slab(Vector3(0, -3.0, -14), Vector2(26, 24), 1.0, {"top": sand, "side": deep})
	var plaza_water: WaterVolume = k.water(Vector3(0, -3.0, -14), Vector3(26, 2.8, 24))
	k.hint(Vector3(0, 0, -1), Vector3(10, 3, 3), "HINT_SWIM", 7.0)
	for i: int in 4:
		k.moving(Vector3(-4.0 + (i % 2) * 6.0, -0.5, -6 - i * 4.5), Vector3(2.4, 0.5, 2.4), [Vector3(0, 0.35, 0)], 0.4, {"wait": 0.0, "cylinder": true, "top": red, "side": white})
		k.spark(Vector3(-4.0 + (i % 2) * 6.0, 0, -6 - i * 4.5))
	k.route_point(Vector3(0, -0.2, -14), &"swim", "swim or buoys")
	# --- B. Sunken gate: combined underwater plate + marquee valve ------------------------
	k.slab(Vector3(0, 0, -30), Vector2(18, 8), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.checkpoint(Vector3(-6, 0, -28), 180)
	k.prop("festival_arch", Vector3(0, 0, -34), 0, 1.3)
	var sunk_plate: PressurePlate = k.plate(Vector3(-6, -3.0, -18), 3.0)
	k.hint(Vector3(-5, 0, -26), Vector3(6, 3, 4), "HINT_WEIGHT", 6.0)
	k.slab(Vector3(6, 4.0, -26), Vector2(3, 3), 1.0, {"top": red, "side": white})
	var marquee_valve: Lever = k.lever(Vector3(6, 4.0, -26.8), 0, {"complex": true})
	k.slab(Vector3(6, 2.2, -23.5), Vector2(2.4, 2.4), 1.0, {"top": white, "side": red})
	k.slab(Vector3(8.5, 0.8, -22), Vector2(2.4, 2.4), 1.0, {"top": white, "side": red})
	var gate: PoweredMover = k.gate(Vector3(0, 0, -34.2), 4.0, 3.6)
	k.platform(Vector3(-5.5, 1.8, -34.2), Vector3(7, 3.6, 0.6), {"top": red, "side": white, "stripes": 1.0})
	k.platform(Vector3(5.5, 1.8, -34.2), Vector3(7, 3.6, 0.6), {"top": red, "side": white, "stripes": 1.0})
	k.puzzle("sunken_gate", &"all", [sunk_plate, marquee_valve], [gate], {"persistent": true, "hint": "HINT_HOLD_PLATE"})
	k.route_point(Vector3(0, 0, -30), &"swim")
	# --- C. Ticket plaza: drain lever reveals the turnstile path ------------------------------
	k.slab(Vector3(0, -2.5, -43.5), Vector2(20, 19), 1.0, {"top": sand, "side": deep})
	var plaza2: WaterVolume = k.water(Vector3(0, -2.5, -43.5), Vector3(20, 2.6, 19), {"raised": 0.3})
	var drain: Lever = k.lever(Vector3(5, 0, -32), 180)
	k.puzzle("drain", &"all", [drain], [plaza2], {"persistent": true, "hint": "HINT_WATER_LEVEL"})
	for i: int in 4:
		k.slab(Vector3(-6 + i * 4, -1.0, -46), Vector2(2.4, 2.4), 1.0, {"top": white, "side": red})
		k.spark(Vector3(-6 + i * 4, -1.0, -46))
	k.enemy(&"mech_fish", Vector3(0, -2.0, -44))
	k.slab(Vector3(0, -1.0, -51.5), Vector2(14, 3), 1.0, {"top": sand, "side": red})
	k.slab(Vector3(0, 0.3, -55), Vector2(14, 4), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.route_point(Vector3(0, -1.0, -51.5), &"swim", "drained plaza")
	k.route_point(Vector3(0, 0.3, -55))
	# --- D. Carousel courtyard + exit -----------------------------------------------------------
	k.slab(Vector3(0, 0.3, -65), Vector2(18, 16), 3.0, {"top": sand, "side": Color("c9a26a"), "surface": "wood"})
	k.checkpoint(Vector3(6, 0.3, -60), 180)
	k.rotating(Vector3(0, 0.6, -66), Vector3(8, 0.5, 8), 20.0, {"disc": true, "top": red, "side": white})
	k.prop("carousel_horse", Vector3(0, 0.85, -63), 0, 1.0)
	k.enemy(&"carnival_puppet", Vector3(-5, 0.3, -68))
	k.slab(Vector3(0, 1.7, -74.5), Vector2(6, 3), 3.0, {"top": white, "side": red})
	k.route_point(Vector3(0, 0.85, -66), &"any")
	k.route_point(Vector3(0, 1.7, -74.5))
	k.exit_portal(Vector3(0, 1.7, -75.5), 0)
	k.sparks_ring(Vector3(0, 0.85, -66), 2.8, 8)
	# --- Optional ---------------------------------------------------------------------------------
	k.slab(Vector3(-10, -3.0, -10), Vector2(3, 3), 0.6, {"top": Color("ff7f6b"), "side": deep})
	k.ticket(Vector3(-10, -2.4, -10))  # sunken treasure (dive)
	k.air_pocket(Vector3(-10, -1.4, -14), 1.0)
	k.slab(Vector3(11, 5.6, -30), Vector2(3, 3), 1.0, {"top": red, "side": white})
	k.slab(Vector3(8, 4.8, -28.5), Vector2(0.01, 0.01), 0.01)
	k.ticket(Vector3(11, 5.6, -30))  # marquee roof (from the valve platform)
	k.slab(Vector3(8, 3.0, -66), Vector2(2.5, 2.5), 1.0, {"top": white, "side": red})
	k.slab(Vector3(10, 4.4, -70), Vector2(2.5, 2.5), 1.0, {"top": white, "side": red})
	k.ticket(Vector3(10, 4.4, -70))
	k.heart(Vector3(-6, 0.3, -62))
	k.prop("coral_b", Vector3(-12, -3, -20), 0, 1.6)
	k.prop("coral_a", Vector3(12, -3, -8), 0, 1.6)
	k.prop("carnival_tent", Vector3(-16, -1, -64), 60, 1.6)
	k.prop("ferris_cabin", Vector3(16, 2, -40), 30, 2.0)
	k.sparks_trail_to_total([Vector3(-7, 0, 8), Vector3(-7, 0, 1), Vector3(-6, 0, -28), Vector3(6, 0, -28), Vector3(6, 0.3, -62), Vector3(-6, 0.3, -62)])
