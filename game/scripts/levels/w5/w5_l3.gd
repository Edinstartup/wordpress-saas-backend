extends LevelBase
## World 5 — Level 3: THE IMAGINATION ENGINE
## A huge cinematic engine room combining every ability: grapple across the
## cogs, charge through the regulator wall, launch Ćaki to the governor, slam
## the stabiliser and finally free the engine (three-stage puzzle).
## Landmark: the imprisoned imagination core pulsing in its cage high above.


func build(k: LevelKit) -> void:
	var steel := Color("6e6a7c")
	var purple := Color("3b2350")
	var orange := Color("ff8c1a")
	var brass := Color("c9a227")
	var lav := Color("8e6cff")
	# --- A. Boiler floor --------------------------------------------------------------
	k.slab(Vector3(0, 0, 4), Vector2(20, 12), 4.0, {"top": steel, "side": purple})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.prop("generator", Vector3(-7, 0, 6), 0, 1.4)
	k.prop("smokestack", Vector3(8, 0, 7), 0, 1.2)
	k.sparks_line(Vector3(-4, 0, 3), Vector3(4, 0, 3), 5)
	# Stage 1: Defko charges the regulator wall.
	k.hint(Vector3(0, 0, -1), Vector3(8, 3, 3), "HINT_CHARGE", 5.0)
	k.breakable(Vector3(0, 1.4, -2.4), Vector3(4, 2.8, 0.8), &"charge", "w5_l3:regulator")
	k.platform(Vector3(-6, 1.4, -2.4), Vector3(8, 2.8, 0.8), {"top": steel, "side": purple})
	k.platform(Vector3(6, 1.4, -2.4), Vector3(8, 2.8, 0.8), {"top": steel, "side": purple})
	k.slab(Vector3(0, 0, -12), Vector2(20, 18), 4.0, {"top": steel, "side": purple})
	k.route_point(Vector3(0, 0, -6))
	k.checkpoint(Vector3(-6, 0, -6), 180)
	# Rotating cog bridge + grapple rest to the cog gallery (y 5).
	k.rotating(Vector3(0, 0.6, -14), Vector3(6, 0.5, 6), 28.0, {"disc": true, "top": brass, "side": purple})
	k.enemy(&"roller_clock", Vector3(-6, 0, -16))
	k.enemy(&"factory_inspector", Vector3(6, 0, -12))
	k.sparks_ring(Vector3(0, 0.85, -14), 2.2, 6)
	# Stage 2: launch pad → governor (Ćaki), lever lowers the gallery lift for Defko.
	k.launch_pad(Vector3(5, 0, -19), Vector3(0, 6.0, -5.5))
	k.slab(Vector3(5, 6.0, -25), Vector2(5, 4), 1.0, {"top": steel, "side": purple})
	var governor: Lever = k.lever(Vector3(6, 6.0, -26), 0, {"complex": true})
	var gal_lift: MovingPlatform = k.moving(Vector3(-5, -0.3, -20), Vector3(3, 0.6, 3), [Vector3(0, 6.0, 0)], 1.8, {"powered": false, "wait": 2.0, "top": orange, "side": purple})
	k.puzzle("governor", &"all", [governor], [gal_lift], {"persistent": true})
	k.slab(Vector3(-5, 6.0, -25), Vector2(5, 6), 1.0, {"top": steel, "side": purple})
	k.slab(Vector3(0, 6.0, -26), Vector2(5, 3), 1.0, {"top": steel, "side": purple})
	k.route_point(Vector3(5, 6.0, -25), &"caki", "companion launch")
	k.route_point(Vector3(-5, 6.0, -25), &"defko", "gallery lift")
	k.checkpoint(Vector3(0, 6.0, -26), 180)
	# --- B. Cog gallery: grapple across to the stabiliser deck (y 6 → 9) ----------------------
	k.anchor(Vector3(0, 11.0, -32))
	k.slab(Vector3(0, 8.6, -38), Vector2(10, 6), 1.0, {"top": steel, "side": purple})
	k.route_point(Vector3(0, 8.6, -38), &"caki", "grapple")
	# Defko's route: belt elevator (pistons) from the gallery.
	k.moving(Vector3(-6, 5.7, -31), Vector3(2.8, 0.6, 2.8), [Vector3(0, 1.3, 0)], 1.0, {"wait": 0.6, "top": orange, "side": purple})
	k.moving(Vector3(-6, 7.0, -34.5), Vector3(2.8, 0.6, 2.8), [Vector3(0, 1.3, 0)], 1.0, {"wait": 0.6, "top": orange, "side": purple})
	k.route_point(Vector3(-6, 6.0, -31), &"piston")
	k.route_point(Vector3(-3, 8.6, -37), &"piston")
	k.sparks_arc(Vector3(0, 6.0, -27), Vector3(0, 8.6, -37), 6, 3.0)
	# Stage 3: Defko slams the stabiliser while Ćaki holds the core-cage plate.
	var stabiliser: PressurePlate = k.slam_plate(Vector3(-3, 8.6, -39))
	var cage_plate: PressurePlate = k.plate(Vector3(3, 8.6, -39), 1.0)
	var engine_lift: PoweredMover = k.mover(Vector3(0, 9.85, -43), Vector3(4, 0.5, 2), Vector3.ZERO, {"appear": true, "top": lav, "side": purple})
	var engine_lift2: PoweredMover = k.mover(Vector3(0, 11.35, -45.5), Vector3(4, 0.5, 3), Vector3.ZERO, {"appear": true, "top": lav, "side": purple})
	k.puzzle("engine_free", &"all", [stabiliser, cage_plate], [engine_lift, engine_lift2], {"persistent": true, "hint": "HINT_SLAM"})
	k.route_point(Vector3(0, 10.1, -43), &"any")
	k.route_point(Vector3(0, 11.6, -45.5), &"any")
	k.slab(Vector3(0, 13.0, -51), Vector2(10, 8), 1.0, {"top": brass, "side": purple})
	k.route_point(Vector3(0, 13.0, -51), &"any")
	k.checkpoint(Vector3(-3, 13.0, -48), 180)
	k.enemy(&"flyer_bot", Vector3(3, 13.0, -51))
	k.exit_portal(Vector3(0, 13.0, -54), 0)
	var cage := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 2.2
	s.height = 4.4
	cage.mesh = s
	cage.material_override = MaterialLibrary.energy(lav, orange, 1.5, 0.85)
	cage.position = Vector3(0, 22, -56)
	k.decor_root.add_child(cage)
	k.prop("gear_large", Vector3(-9, 13.0, -56), 30, 2.5)
	k.prop("gear_large", Vector3(9, 13.0, -56), -30, 2.5)
	k.prop("energy_tube", Vector3(0, 13.0, -57), 0, 2.4)
	k.sparks_line(Vector3(-4, 13.0, -49), Vector3(4, 13.0, -49), 5)
	# --- Optional -----------------------------------------------------------------------------------
	k.wall_jump_wall(Vector3(10.5, 3.5, -12), Vector3(0.6, 7, 3))
	k.wall_jump_wall(Vector3(13.5, 3.5, -12), Vector3(0.6, 7, 3))
	k.slab(Vector3(12, 7.2, -16), Vector2(3, 3), 1.0, {"top": brass, "side": purple})
	k.ticket(Vector3(12, 7.2, -16))
	k.crawl_tunnel(Vector3(-12, 0, -12), 4.0, 90)
	k.slab(Vector3(-16, 0, -12), Vector2(4, 4), 4.0, {"top": steel, "side": purple})
	k.ticket(Vector3(-16.5, 0, -12))
	k.anchor(Vector3(10, 15.0, -42))
	k.slab(Vector3(12, 12.0, -44), Vector2(3, 3), 1.0, {"top": brass, "side": purple})
	k.ticket(Vector3(12, 12.0, -44))
	k.heart(Vector3(5, 0, -6))
	k.heart(Vector3(-4, 8.6, -37))
	for p: Vector3 in [Vector3(-24, 0, -30), Vector3(24, 0, -20), Vector3(0, -4, -70)]:
		k.prop("gear_large", p, randf() * 360.0, 3.5)
	k.sparks_trail_to_total([Vector3(-8, 0, 1), Vector3(8, 0, 1), Vector3(8, 0, -18), Vector3(-8, 0, -18), Vector3(-6, 6.0, -24), Vector3(4, 8.6, -37), Vector3(-4, 13.0, -52)])
