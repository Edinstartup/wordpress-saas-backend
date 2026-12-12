extends LevelBase
## World 1 — Level 3: ROOTS OF THE MACHINE
## Vertical exploration up a colossal root column. Introduces the grapple,
## wall jumps and Ćaki's narrow passages. Environmental transformation:
## restoring water to the pump makes roots grow into bridges.
## Multi-stage cooperative puzzle: (1) Defko pushes the counterweight onto the
## pump plate, (2) Ćaki crawls behind the wall to open Defko's gate, (3) both
## heroes hold twin plates so the root bridge grows to the summit.
## Landmark: the glowing core-flower at the summit.


func build(k: LevelKit) -> void:
	var bark_top: Color = Color("5dbb4c")
	var bark_side: Color = Color("8a5a2b")
	# --- Tier 0: root basin (y 0) ---------------------------------------------------
	k.slab(Vector3(0, 0, -2), Vector2(30, 30), 3.0)
	k.spawn(Vector3(0, 0, 10), Vector3(0, 0, -1))
	k.pillar(Vector3(0, 30, -6), 5.5, 0.0, {"top": bark_top, "side": bark_side, "no_ledge": true})  # the giant root column
	k.prop("root_arch", Vector3(-8, 0, 4), 30, 1.4)
	k.prop("root_arch", Vector3(9, 0, 2), -40, 1.2)
	k.prop("mushroom_cluster", Vector3(-10, 0, 9), 0, 1.4)
	k.scatter(["flower_daisy", "mushroom_a", "bush_a", "vine_hanging"], Vector3(0, 0, 4), Vector2(13, 9), 18)
	k.grass_field(Vector3(0, 0, 4), Vector2(13, 9), 900)
	k.sparks_line(Vector3(-3, 0, 7), Vector3(3, 0, 7), 4)
	# Stage 1: pump. Defko pushes the counterweight onto the pump plate → water rises.
	var water: WaterVolume = k.water(Vector3(9, -3.0, -6), Vector3(6, 2.0, 6), {"raised": 6.2})
	k.slab(Vector3(9, -3.0, -6), Vector2(6, 6), 1.0, {"top": Color("6b5a3a"), "side": Color("4a3a2a")})
	k.platform(Vector3(12.2, 0.0, -6), Vector3(0.4, 6, 6.4), {"alt": true})
	k.platform(Vector3(9, 0.0, -9.2), Vector3(6.4, 6, 0.4), {"alt": true})
	k.platform(Vector3(9, 0.0, -2.8), Vector3(6.4, 6, 0.4), {"alt": true})
	k.liftable(Vector3(9, 3.0, -6), 1, Color(0, 0, 0, 0), &"float", "barrel")  # floats up with the water
	k.push_block(Vector3(-4, 0, -14), Vector3(1, 0, 0))
	var pump_plate: PressurePlate = k.plate(Vector3(-8, 0, -14), 3.0)
	k.prop("valve_wheel", Vector3(6, 0, -10.5), 0)
	k.puzzle("pump", &"all", [pump_plate], [water], {"persistent": true, "hint": "HINT_PUSH"})
	k.hint(Vector3(-6, 0, -12), Vector3(6, 3, 5), "HINT_PUSH", 5.0)
	k.sparks_line(Vector3(-2, 0, -14), Vector3(-7, 0, -14), 4)
	# Floating on the risen water you can step onto tier 1 at y 3.2.
	k.slab(Vector3(9, 3.2, -12), Vector2(6, 3), 4.0, {"top": bark_top, "side": bark_side})
	k.route_point(Vector3(0, 0, -14))
	k.checkpoint(Vector3(-4, 0, 8), 180)
	# --- Tier 1: grapple ring around the column (y 3.2 .. 7) -----------------------------
	k.hint(Vector3(9, 3.2, -12), Vector3(6, 3, 3), "HINT_GRAPPLE", 6.0)
	k.slab(Vector3(4, 4.6, -14.5), Vector2(4, 3), 6.0, {"top": bark_top, "side": bark_side})
	k.anchor(Vector3(-2, 9.5, -15))
	k.slab(Vector3(-7, 7.0, -13), Vector2(5, 4), 8.0, {"top": bark_top, "side": bark_side})
	k.sparks_arc(Vector3(4, 4.6, -14.5), Vector3(-7, 7.0, -13), 6, 3.0)
	k.route_point(Vector3(9, 3.2, -12), &"swim", "float up on the risen pump water")
	k.route_point(Vector3(4, 4.6, -14.5))
	k.route_point(Vector3(-7, 7.0, -13), &"caki", "grapple")
	# Stage 2: Ćaki crawls through the root tunnel to open Defko's lift gate.
	k.hint(Vector3(-7, 7.0, -13), Vector3(5, 3, 4), "HINT_CRAWL", 6.0)
	k.slab(Vector3(-10.5, 7.0, -6), Vector2(4, 10), 8.0, {"top": bark_top, "side": bark_side})
	k.crawl_tunnel(Vector3(-10.5, 7.0, -6), 5.0, 0.0)
	k.slab(Vector3(-10.5, 7.0, 2), Vector2(5, 5), 8.0, {"top": bark_top, "side": bark_side})
	var lift_lever: Lever = k.lever(Vector3(-11.5, 7.0, 3), 0, {"complex": true})
	var defko_lift: MovingPlatform = k.moving(Vector3(-2, -0.3 + 0.0, 8.5), Vector3(3, 0.6, 3), [Vector3(0, 7.0, 0)], 1.8, {"powered": false, "wait": 2.0})
	k.slab(Vector3(-2, 7.0, 4.5), Vector2(4, 5), 8.0, {"top": bark_top, "side": bark_side})
	k.slab(Vector3(-6.5, 7.0, 2), Vector2(5, 3), 8.0, {"top": bark_top, "side": bark_side})
	k.puzzle("defko_lift", &"all", [lift_lever], [defko_lift])
	k.sparks_line(Vector3(-10.5, 7.2, -8), Vector3(-10.5, 7.2, -4), 4)
	k.route_point(Vector3(-10.5, 7.0, 2), &"caki", "crawl")
	k.route_point(Vector3(-2, 7.0, 4.5), &"defko", "lift")
	k.checkpoint(Vector3(-6.5, 7.0, 2), 90)
	# --- Tier 2: wall-jump chimney (y 7 → 13) ------------------------------------------------
	k.hint(Vector3(4, 7.0, 6), Vector3(5, 3, 4), "HINT_WALLJUMP", 6.0)
	k.slab(Vector3(4, 7.0, 6), Vector2(5, 4), 8.0, {"top": bark_top, "side": bark_side})
	k.wall_jump_wall(Vector3(6.4, 11.5, 2.5), Vector3(0.6, 9, 3))
	k.wall_jump_wall(Vector3(9.6, 11.5, 2.5), Vector3(0.6, 9, 3))
	k.slab(Vector3(8, 13.0, -1.5), Vector2(5, 4), 1.0, {"top": bark_top, "side": bark_side})
	k.sparks_column(Vector3(8, 8.0, 2.5), 4.5, 5)
	# Defko's way up tier 2: the root stairs (grown by the pump water).
	var roots: PoweredMover = k.mover(Vector3(2, 8.05, 2), Vector3(3, 0.5, 3), Vector3.ZERO, {"appear": true, "top": bark_top, "side": bark_side, "powered": false})
	var roots2: PoweredMover = k.mover(Vector3(1.5, 9.35, -1.5), Vector3(3, 0.5, 3), Vector3.ZERO, {"appear": true, "top": bark_top, "side": bark_side, "powered": false})
	var roots3: PoweredMover = k.mover(Vector3(0.5, 10.65, -4.5), Vector3(3, 0.5, 3), Vector3.ZERO, {"appear": true, "top": bark_top, "side": bark_side, "powered": false})
	var roots4: PoweredMover = k.mover(Vector3(3.5, 11.75, -4.0), Vector3(3, 0.5, 3), Vector3.ZERO, {"appear": true, "top": bark_top, "side": bark_side, "powered": false})
	k.puzzle("pump_roots", &"all", [pump_plate], [roots, roots2, roots3, roots4], {"persistent": true, "celebrate": false})
	k.route_point(Vector3(4, 7.0, 6))
	k.route_point(Vector3(2, 8.3, 2), &"any")
	k.route_point(Vector3(1.5, 9.6, -1.5), &"any")
	k.route_point(Vector3(0.5, 10.9, -4.5), &"any")
	k.route_point(Vector3(3.5, 12.0, -4.0), &"any")
	k.route_point(Vector3(8, 13.0, -1.5), &"any")
	# --- Tier 3: twin plates grow the summit bridge (y 13 → 19) --------------------------------
	k.slab(Vector3(4, 13.0, -9), Vector2(10, 6), 1.0, {"top": bark_top, "side": bark_side})
	var twin_a: PressurePlate = k.plate(Vector3(1, 13.0, -9), 1.0)
	var twin_b: PressurePlate = k.plate(Vector3(7, 13.0, -9), 3.0)
	var summit_bridge: PoweredMover = k.bridge(Vector3(4, 15.55, -15), Vector3(3, 0.5, 4))
	var summit_steps: PoweredMover = k.mover(Vector3(4, 14.15, -12.5), Vector3(3, 0.5, 2), Vector3.ZERO, {"appear": true, "top": bark_top, "side": bark_side})
	k.puzzle("twin_plates", &"all", [twin_a, twin_b], [summit_bridge, summit_steps], {"persistent": true, "hint": "HINT_HOLD_PLATE"})
	k.slab(Vector3(4, 17.2, -20), Vector2(9, 6), 2.0, {"top": bark_top, "side": bark_side})
	k.route_point(Vector3(4, 13.0, -9))
	k.route_point(Vector3(4, 14.4, -12.5), &"any")
	k.route_point(Vector3(4, 15.8, -15), &"any")
	k.route_point(Vector3(4, 17.2, -20), &"any")
	k.checkpoint(Vector3(6, 13.0, -6.5), 180)
	k.sparks_line(Vector3(1, 13.0, -7), Vector3(7, 13.0, -7), 5)
	k.enemy(&"mech_plant", Vector3(-1, 13.0, -10))
	k.enemy(&"flyer_bot", Vector3(4, 17.2, -18))
	# Summit core-flower + exit.
	k.prop("flower_daisy", Vector3(1, 17.2, -21.5), 0, 3.0)
	k.prop("flower_tulip", Vector3(7, 17.2, -21.5), 0, 2.6)
	k.exit_portal(Vector3(4, 17.2, -21.5), 0)
	# --- Optional exploration & secrets ---------------------------------------------------------
	k.anchor(Vector3(14, 11.0, -12))
	k.slab(Vector3(16, 9.0, -16), Vector2(4, 4), 1.0, {"alt": true})
	k.ticket(Vector3(16, 9.0, -16))  # grapple detour from tier 1
	k.crawl_tunnel(Vector3(-13, 0.0, -2), 4.0, 90.0)
	k.slab(Vector3(-17, 0.0, -2), Vector2(4, 4), 3.0, {"alt": true})
	k.platform(Vector3(-17, 1.2, -4.3), Vector3(4.6, 2.4, 0.6), {"alt": true})
	k.platform(Vector3(-17, 1.2, 0.3), Vector3(4.6, 2.4, 0.6), {"alt": true})
	k.platform(Vector3(-19.3, 1.2, -2), Vector3(0.6, 2.4, 4.6), {"alt": true})
	k.platform(Vector3(-17, 2.65, -2), Vector3(4.6, 0.5, 4.6), {"alt": true})
	k.ticket(Vector3(-17.5, 0.0, -2))  # secret root hollow, Ćaki only
	k.bark_zone(Vector3(-17, 0, -2), Vector3(3, 2, 3), &"caki", "BARK_SECRET_CAKI")
	k.wall_jump_wall(Vector3(-4.5, 16.0, -18), Vector3(0.6, 6, 3))
	k.wall_jump_wall(Vector3(-7.5, 16.0, -18), Vector3(0.6, 6, 3))
	k.slab(Vector3(-6, 19.2, -21.5), Vector2(3, 3), 1.0, {"alt": true})
	k.ticket(Vector3(-6, 19.2, -21.5))  # summit mastery chimney
	k.heart(Vector3(-10.5, 7.0, 3.2))
	k.prop("tree_canopy_large", Vector3(-24, -3, -20), 0, 1.8)
	k.prop("tree_canopy_large", Vector3(22, -3, 10), 120, 1.6)
	k.prop("waterfall_rock_lip", Vector3(14, 3.2, -6), -90, 1.4)
	k.camera_zone(Vector3(8, 7.0, 2.5), Vector3(5, 8, 5), 7.5, -10.0)
	k.sparks_trail_to_total([Vector3(-12, 0, 8), Vector3(12, 0, 8), Vector3(12, 0, -1), Vector3(14, 9.0, -14), Vector3(4, 17.2, -18)])
