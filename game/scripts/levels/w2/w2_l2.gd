extends LevelBase
## World 2 — Level 2: CHOCOLATE RIVER
## Raft platforms drifting downriver, sweeping spoon bars, carrying the sugar
## crystal across the river (object transportation) and Defko's new
## COMPANION LAUNCH. Landmark: the chocolate waterfall and dam.
## Combined puzzle: Defko launches Ćaki onto the dam to pull the floodgate
## lever, then carries the crystal over on the raised raft.
## Secret: behind the waterfall. Shortcut: the dam walkway.


func build(k: LevelKit) -> void:
	var cream := Color("fff4e0")
	var biscuit := Color("e8b96a")
	var choc := Color("6b3e26")
	var mint := Color("a8e6cf")
	var choc_water := {"shallow": Color(0.55, 0.3, 0.18, 0.95), "deep": Color(0.32, 0.17, 0.1, 1.0)}
	# --- A. North bank ------------------------------------------------------------
	k.slab(Vector3(0, 0, 4), Vector2(22, 14), 3.0, {"top": mint, "side": biscuit})
	k.spawn(Vector3(0, 0, 8), Vector3(0, 0, -1))
	k.prop("lollipop_tree", Vector3(-8, 0, 6), 0, 1.4)
	k.prop("cupcake_house", Vector3(8, 0, 7), -100, 0.9, Vector3(4.5, 5, 4.5))
	k.scatter(["candy_cane", "balloon", "chocolate_bar"], Vector3(0, 0, 4), Vector2(9, 5), 10)
	k.sparks_line(Vector3(-4, 0, 5), Vector3(4, 0, 5), 5)
	# River bed + chocolate (swimmable but slow; rafts are better).
	k.slab(Vector3(0, -3.0, -16), Vector2(40, 26), 1.0, {"top": choc, "side": choc.darkened(0.2)})
	var river: WaterVolume = k.water(Vector3(0, -3.0, -16), Vector3(40, 2.6, 26), choc_water.merged({"raised": 3.6}))
	# Raft ferries drifting across (moving platforms at river level).
	k.moving(Vector3(-4, -0.6, -6), Vector3(3, 0.5, 3), [Vector3(0, 0, -18)], 2.2, {"wait": 1.2, "top": biscuit, "side": choc})
	k.moving(Vector3(4, -0.6, -24), Vector3(3, 0.5, 3), [Vector3(0, 0, 18)], 2.2, {"wait": 1.2, "top": biscuit, "side": choc})
	k.slab(Vector3(-4, -0.2, -3.0), Vector2(3, 2), 2.0, {"top": cream, "side": biscuit})  # jetty
	k.sparks_line(Vector3(-4, 0, -8), Vector3(-4, 0, -20), 5)
	# Spoon bars sweeping above the water.
	k.rotating(Vector3(0, 0.4, -14), Vector3(12, 0.4, 0.8), 40.0, {"top": Color("e0e0e8"), "side": Color("b0b0c0")})
	k.rotating(Vector3(0, 0.4, -20), Vector3(12, 0.4, 0.8), -35.0, {"top": Color("e0e0e8"), "side": Color("b0b0c0")})
	k.route_point(Vector3(-4, -0.2, -3.0))
	# --- B. South bank & launch cliffs ------------------------------------------------------
	k.slab(Vector3(0, 0, -34), Vector2(22, 10), 3.0, {"top": mint, "side": biscuit})
	k.route_point(Vector3(0, 0, -34), &"swim", "raft ferry or swim")
	k.checkpoint(Vector3(-6, 0, -32), 180)
	k.hint(Vector3(0, 0, -34), Vector3(8, 3, 4), "HINT_LAUNCH", 7.0)
	k.launch_pad(Vector3(3, 0, -36), Vector3(0, 6.0, -6.0))
	k.slab(Vector3(3, 6.0, -42), Vector2(5, 4), 9.0, {"top": cream, "side": choc})  # the dam top
	var floodgate: Lever = k.lever(Vector3(4, 6.0, -43), 0, {"complex": true})
	k.prop("waterfall_rock_lip", Vector3(-8, 6.0, -44), 180, 1.5)
	k.slab(Vector3(-8, 6.0, -42), Vector2(6, 4), 9.0, {"top": choc, "side": choc.darkened(0.15)})
	k.route_point(Vector3(3, 6.0, -42), &"caki", "companion launch")
	# Flood: lever raises the river so the raft dock reaches the far crystal island.
	k.puzzle("floodgate", &"all", [floodgate], [river], {"persistent": true, "hint": "HINT_WATER_LEVEL"})
	k.slab(Vector3(14, 0.6, -22), Vector2(6, 6), 4.0, {"top": cream, "side": biscuit})  # crystal island
	k.liftable(Vector3(14, 0.6, -22), 1, Color("8e6cff"), &"crystal", "gravity_crystal")
	k.moving(Vector3(10, 0.4, -30), Vector3(3, 0.5, 3), [Vector3(0, 0, 8)], 1.8, {"wait": 1.5, "top": biscuit, "side": choc})
	var crystal_socket: ObjectSocket = k.socket(Vector3(-6, 0, -37), Color("8e6cff"), &"crystal")
	var dam_door: PoweredMover = k.gate(Vector3(0, 0, -38.8), 4.0, 3.2)
	k.platform(Vector3(-6.5, 1.6, -38.8), Vector3(9, 3.2, 0.6), {"top": choc, "side": choc})
	k.platform(Vector3(7, 1.6, -38.8), Vector3(8, 3.2, 0.6), {"top": choc, "side": choc})
	k.puzzle("dam_door", &"all", [crystal_socket], [dam_door], {"persistent": true, "hint": "HINT_COLOR"})
	k.route_point(Vector3(14, 0.6, -22), &"swim", "raised river raft")
	# --- C. Waterfall basin & exit ---------------------------------------------------------------
	k.slab(Vector3(0, 0, -48), Vector2(16, 14), 3.0, {"top": cream, "side": biscuit})
	k.route_point(Vector3(0, 0, -48))
	k.enemy(&"candy_blob", Vector3(-4, 0, -48))
	k.enemy(&"flyer_bot", Vector3(4, 0, -50))
	k.slab(Vector3(0, 1.4, -56.5), Vector2(6, 3), 3.0, {"top": mint, "side": biscuit})
	k.slab(Vector3(0, 2.8, -60), Vector2(6, 4), 4.0, {"top": cream, "side": biscuit})
	k.route_point(Vector3(0, 1.4, -56.5))
	k.route_point(Vector3(0, 2.8, -60))
	k.exit_portal(Vector3(0, 2.8, -61), 0)
	k.sparks_ring(Vector3(0, 0, -48), 4.0, 8)
	# Secret behind the waterfall: walk through the falling chocolate.
	var fall := MeshInstance3D.new()
	fall.mesh = MeshFactory.rounded_box(Vector3(5, 7, 0.4), 0.1)
	fall.material_override = MaterialLibrary.energy(Color(0.4, 0.22, 0.12), Color(0.6, 0.35, 0.2), -1.5, 0.95)
	fall.position = Vector3(-8, 2.5, -39.8)
	k.decor_root.add_child(fall)
	k.slab(Vector3(-8, 0, -41.5), Vector2(4, 3), 3.0, {"top": choc, "side": choc})
	k.ticket(Vector3(-8, 0, -41.5))
	k.bark_zone(Vector3(-8, 0, -41.5), Vector3(3, 3, 2), &"defko", "BARK_SECRET_DEFKO")
	# Optional: launch to the candy-cane tower ticket; spoon-bar ticket.
	k.launch_pad(Vector3(-8, 0, 2), Vector3(-2, 7.0, -4))
	k.slab(Vector3(-10, 7.0, -2), Vector2(3, 3), 1.0, {"top": Color("ff6b6b"), "side": cream})
	k.ticket(Vector3(-10, 7.0, -2))
	k.slab(Vector3(0, 0.6, -17), Vector2(2, 2), 4.0, {"top": cream, "side": biscuit})
	k.ticket(Vector3(0, 0.6, -17))
	# Shortcut: dam walkway from the basin back to the north bank.
	k.slab(Vector3(-14, 0.6, -18), Vector2(3, 34), 4.0, {"top": choc, "side": choc.darkened(0.2)})
	var walk_gate: PoweredMover = k.gate(Vector3(-14, 0.6, -35.5), 3.0, 3.0)
	var walk_lever: Lever = k.lever(Vector3(-11, 0, -45), 90)
	k.puzzle("dam_walkway", &"all", [walk_lever], [walk_gate], {"persistent": true})
	k.heart(Vector3(6, 0, -32))
	k.prop("chocolate_bar", Vector3(18, -2, 2), 30, 2.4)
	k.prop("cloud_puff", Vector3(-22, -2, -50), 0, 4.0)
	k.sparks_trail_to_total([Vector3(-14, 0.6, -2), Vector3(-14, 0.6, -34), Vector3(6, 0, -45), Vector3(6, 0, -52)])
