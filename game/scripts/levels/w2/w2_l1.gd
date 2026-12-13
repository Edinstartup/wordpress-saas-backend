extends LevelBase
## World 2 — Level 1: BISCUIT BOULEVARD
## Bouncy jelly, crumbling biscuits, hidden sugar paths and Defko's new
## CHARGE (smashes cracked candy barriers). Landmark: the tiered wedding-cake
## tower at the end of the boulevard. Combined puzzle: Defko charges into the
## gumdrop vault to stand on its heavy plate while Ćaki bounces up the jelly
## tower to pull the sprinkle lever — the wafer bridge appears.
## Secret: the hidden sugar ledge under the avenue. Shortcut: candy-cane slide.


func build(k: LevelKit) -> void:
	var cream := Color("fff4e0")
	var biscuit := Color("e8b96a")
	var pink := Color("ffb3c8")
	var mint := Color("a8e6cf")
	# --- A. Cupcake plaza ------------------------------------------------------------
	k.slab(Vector3(0, 0, 0), Vector2(20, 18), 2.0, {"top": cream, "side": biscuit})
	k.spawn(Vector3(0, 0, 6), Vector3(0, 0, -1))
	k.prop("cupcake_house", Vector3(-7, 0, 4), 60, 1.0, Vector3(5, 5, 5))
	k.prop("cupcake_house", Vector3(7, 0, 3), -70, 0.9, Vector3(4.5, 5, 4.5))
	k.prop("lollipop_tree", Vector3(-5, 0, -6), 0, 1.3)
	k.prop("lollipop_tree", Vector3(6, 0, -6), 0, 1.1)
	k.prop("candy_cane", Vector3(3, 0, 7), 20, 1.2)
	k.scatter(["balloon", "candy_cane", "cloud_puff"], Vector3(0, 0, 0), Vector2(8, 7), 10)
	k.sparks_line(Vector3(-3, 0, 3), Vector3(3, 0, 3), 5)
	k.hint(Vector3(0, 0, -5), Vector3(8, 3, 4), "HINT_CHARGE", 6.0)
	k.breakable(Vector3(0, 1.2, -9.4), Vector3(4, 2.4, 0.8), &"charge")
	k.platform(Vector3(-5.5, 1.2, -9.4), Vector3(7, 2.4, 0.8), {"top": pink, "side": pink.darkened(0.2)})
	k.platform(Vector3(5.5, 1.2, -9.4), Vector3(7, 2.4, 0.8), {"top": pink, "side": pink.darkened(0.2)})
	k.route_point(Vector3(0, 0, -8))
	# --- B. Crumbling biscuit bridge ------------------------------------------------------
	k.hint(Vector3(0, 0, -11), Vector3(8, 3, 3), "HINT_CRUMBLE", 5.0)
	for i: int in 5:
		k.crumble(Vector3((i % 2) * 2.0 - 1.0, -0.25, -13.5 - i * 3.0), Vector3(2.6, 0.5, 2.6))
		k.spark(Vector3((i % 2) * 2.0 - 1.0, 0, -13.5 - i * 3.0))
	k.slab(Vector3(0, 0, -31), Vector2(16, 8), 2.0, {"top": mint, "side": biscuit})
	k.checkpoint(Vector3(-5, 0, -29), 180)
	k.route_point(Vector3(0, 0, -31))
	# --- C. Jelly tower + gumdrop vault (combined) -------------------------------------------
	k.hint(Vector3(5, 0, -31), Vector3(4, 3, 4), "HINT_BOUNCE", 5.0)
	k.bounce(Vector3(5, 0, -32), 15.0, 1.1)
	k.slab(Vector3(5, 5.5, -37), Vector2(4, 4), 1.0, {"top": pink, "side": biscuit})
	var sprinkle: Lever = k.lever(Vector3(5, 5.5, -38), 0, {"complex": true})
	k.sparks_column(Vector3(5, 1.0, -32), 4.0, 4)
	k.slab(Vector3(-6, 0, -38), Vector2(6, 6), 2.0, {"top": cream, "side": biscuit})
	k.platform(Vector3(-6, 1.3, -34.7), Vector3(2, 2.6, 0.6), {"top": pink, "side": pink})
	k.platform(Vector3(-8.2, 1.3, -34.7), Vector3(1.6, 2.6, 0.6), {"top": pink, "side": pink})
	k.breakable(Vector3(-4.2, 1.2, -34.7), Vector3(2.2, 2.4, 0.6), &"charge")
	k.platform(Vector3(-9.3, 1.3, -38), Vector3(0.6, 2.6, 6.6), {"top": pink, "side": pink})
	k.platform(Vector3(-2.7, 1.3, -38), Vector3(0.6, 2.6, 6.6), {"top": pink, "side": pink})
	k.platform(Vector3(-6, 1.3, -41.3), Vector3(7.2, 2.6, 0.6), {"top": pink, "side": pink})
	var vault_plate: PressurePlate = k.plate(Vector3(-6, 0, -38.5), 3.0)
	k.slab(Vector3(0, -8, -46), Vector2(16, 8), 1.0, {"top": Color("ffd6e8"), "side": Color("ffb3c8")})
	k.hazard(Vector3(0, -8, -46), Vector3(16, 1, 8), &"respawn")
	var wafer: PoweredMover = k.bridge(Vector3(0, -0.25, -42.5), Vector3(3, 0.5, 15.2))
	k.puzzle("wafer_bridge", &"all", [vault_plate, sprinkle], [wafer], {"persistent": true})
	k.route_point(Vector3(0, 0, -46), &"any")
	# --- D. Boulevard & hidden sugar ledge ----------------------------------------------------------
	k.slab(Vector3(0, 0, -58), Vector2(14, 16), 2.0, {"top": cream, "side": biscuit})
	k.route_point(Vector3(0, 0, -58))
	k.enemy(&"candy_blob", Vector3(-3, 0, -56))
	k.enemy(&"candy_blob", Vector3(3, 0, -61))
	k.sparks_ring(Vector3(0, 0, -58), 3.5, 8)
	k.slab(Vector3(8.5, -2.5, -62), Vector2(3, 6), 1.0, {"top": Color("f4f0ff"), "side": mint})  # hidden ledge below the edge
	k.slab(Vector3(11, -2.5, -66), Vector2(4, 4), 1.0, {"top": Color("f4f0ff"), "side": mint})
	k.ticket(Vector3(11, -2.5, -66))
	k.bounce(Vector3(11.5, -2.5, -64), 13.0, 0.8, mint)
	k.sparks_line(Vector3(8.5, -2.5, -60), Vector3(8.5, -2.5, -64), 3)
	# --- E. Cake tower climb to the exit ------------------------------------------------------------
	k.checkpoint(Vector3(-5, 0, -63), 180)
	k.pillar(Vector3(0, 1.4, -70), 4.0, -2.0, {"top": pink, "side": cream})
	k.pillar(Vector3(0, 2.8, -74), 3.2, -2.0, {"top": mint, "side": cream})
	k.pillar(Vector3(0, 4.2, -77), 2.6, -2.0, {"top": cream, "side": pink})
	k.bounce(Vector3(1.5, 4.2, -77.5), 14.0, 0.9)
	k.slab(Vector3(0, 8.4, -82), Vector2(6, 6), 1.5, {"top": pink, "side": cream})
	k.slab(Vector3(-3.5, 5.6, -80), Vector2(3, 3), 1.0, {"top": cream, "side": biscuit})
	k.slab(Vector3(-3.5, 7.0, -83), Vector2(3, 3), 1.0, {"top": cream, "side": biscuit})
	k.route_point(Vector3(0, 1.4, -70))
	k.route_point(Vector3(0, 2.8, -74))
	k.route_point(Vector3(0, 4.2, -77))
	k.route_point(Vector3(-3.5, 5.6, -80))
	k.route_point(Vector3(-3.5, 7.0, -83))
	k.route_point(Vector3(0, 8.4, -82))
	k.exit_portal(Vector3(0, 8.4, -83.5), 0)
	k.sparks_arc(Vector3(0, 1.4, -70), Vector3(0, 4.2, -77), 5, 1.5)
	# Shortcut: candy-cane slide from the cake top back down to the boulevard checkpoint.
	k.ramp(Vector3(5, 8.4, -82), Vector3(6, 0.2, -58), 2.2, 0.5, {"top": Color("ff6b6b"), "side": Color("ffffff"), "slippery": true})
	# Optional: high balloon ticket and jelly mastery ticket.
	k.bounce(Vector3(-6, 0, -55), 18.0, 0.8, Color("c9b6f2"))
	k.slab(Vector3(-8, 8.0, -52), Vector2(3, 3), 1.0, {"top": Color("c9b6f2"), "side": cream})
	k.ticket(Vector3(-8, 8.0, -52))
	k.prop("balloon", Vector3(-9, 8.0, -51), 0, 1.5)
	k.slab(Vector3(-9, 3.0, -24), Vector2(3, 3), 1.0, {"top": pink, "side": biscuit})
	k.bounce(Vector3(-6.5, 0, -27.5), 12.0, 0.8)
	k.slab(Vector3(-12, 6.0, -21), Vector2(2.5, 2.5), 1.0, {"top": mint, "side": biscuit})
	k.ticket(Vector3(-12, 6.0, -21))
	k.heart(Vector3(4, 0, -28))
	k.prop("cloud_puff", Vector3(-18, -6, -40), 0, 3.0)
	k.prop("cloud_puff", Vector3(20, -5, -60), 0, 3.5)
	k.prop("cookie_platform_deco", Vector3(-14, -3, -70), 30, 2.0)
	k.prop("chocolate_bar", Vector3(14, -2, -30), 60, 2.0)
	k.sparks_trail_to_total([Vector3(-7, 0, -2), Vector3(-7, 0, -30), Vector3(7, 0, -52), Vector3(5, 7.0, -78)])
