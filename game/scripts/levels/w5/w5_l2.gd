extends LevelBase
## World 5 — Level 2: THE MEMORY ASSEMBLY
## Environmental state changes (the factory flips between PRESENT and MEMORY
## layouts), a pattern-memory sequence and character coordination.
## Landmark: the projector tower casting orange memory beams.
## Combined: Defko holds the projector plate (switching the layout) while Ćaki
## crosses the memory bridges to the sequence plates.


func build(k: LevelKit) -> void:
	var steel := Color("6e6a7c")
	var purple := Color("3b2350")
	var orange := Color("ff8c1a")
	var lav := Color("8e6cff")
	var warn := Color("f2c94c")
	# --- A. Archive entrance ----------------------------------------------------------
	k.slab(Vector3(0, 0, 4), Vector2(18, 12), 4.0, {"top": steel, "side": purple})
	k.spawn(Vector3(0, 0, 7), Vector3(0, 0, -1))
	k.prop("book_stack", Vector3(-6, 0, 6), 0, 1.6)
	k.prop("clock_face_broken", Vector3(7, 0, 7), -40, 1.2)
	k.prop("factory_crate_stack", Vector3(-7, 0, 0), 30)
	k.sparks_line(Vector3(-3, 0, 3), Vector3(3, 0, 3), 5)
	# --- B. State switching: PRESENT (orange) vs MEMORY (violet) platforms --------------
	var lever_state: Lever = k.lever(Vector3(4, 0, -1), 180)
	k.hint(Vector3(0, 0, -1), Vector3(8, 3, 3), "HINT_RESET", 4.0)
	var mem_bridges: Array = []
	var present_bridges: Array = []
	for i: int in 4:
		var z: float = -6.0 - i * 4.0
		var x: float = -3.0 if i % 2 == 0 else 3.0
		mem_bridges.append(k.mover(Vector3(x, -0.25, z), Vector3(3, 0.5, 3), Vector3.ZERO, {"appear": true, "top": lav, "side": purple}))
		present_bridges.append(k.mover(Vector3(-x, -0.25, z - 2.0), Vector3(3, 0.5, 3), Vector3.ZERO, {"appear": true, "top": orange, "side": purple, "powered": true}))
		k.spark(Vector3(x, 0, z))
	var inv: Inverter = k.inverter(present_bridges)
	var state_ctrl: PuzzleController = k.puzzle("memory_state", &"any", [lever_state], mem_bridges + [inv], {"latch": false, "celebrate": false})
	k.slab(Vector3(0, 0, -26), Vector2(16, 6), 4.0, {"top": steel, "side": purple})
	k.route_point(Vector3(0, 0, -26), &"puzzle", "memory bridges")
	k.checkpoint(Vector3(-5, 0, -25), 180)
	# --- C. Pattern memory sequence ----------------------------------------------------------
	k.slab(Vector3(0, 0, -36), Vector2(16, 14), 4.0, {"top": steel, "side": purple})
	var seq_plates: Array = []
	var spots: Array[Vector3] = [Vector3(4, 0, -38), Vector3(-4, 0, -34), Vector3(-4, 0, -40), Vector3(4, 0, -33)]
	for s: Vector3 in spots:
		seq_plates.append(k.plate(s, 1.0, false, Color("8e6cff")))
	var seq_gate: PoweredMover = k.gate(Vector3(0, 0, -43.2), 4.0, 3.4)
	k.platform(Vector3(-5, 1.7, -43.2), Vector3(6, 3.4, 0.6), {"top": steel, "side": purple, "stripes": 1.0})
	k.platform(Vector3(5, 1.7, -43.2), Vector3(6, 3.4, 0.6), {"top": steel, "side": purple, "stripes": 1.0})
	var seq: PuzzleController = k.puzzle("pattern", &"sequence", seq_plates, [seq_gate], {"persistent": true, "hint": "HINT_SEQUENCE"})
	k.pattern_display(Vector3(0, 0, -31), seq_plates, seq)
	k.route_point(Vector3(0, 0, -36))
	k.route_point(Vector3(0, 0, -46), &"puzzle")
	k.enemy(&"factory_inspector", Vector3(6, 0, -30))
	# --- D. Projector tower (combined) ---------------------------------------------------------
	k.slab(Vector3(0, 0, -52), Vector2(18, 12), 4.0, {"top": steel, "side": purple})
	k.checkpoint(Vector3(-6, 0, -48), 180)
	var proj_plate: PressurePlate = k.plate(Vector3(-6, 0, -53), 3.0)
	var stairs_mem: Array = []
	for i: int in 4:
		stairs_mem.append(k.mover(Vector3(4, 1.15 + i * 1.35, -55 - i * 2.5), Vector3(3, 0.5, 2.5), Vector3.ZERO, {"appear": true, "top": lav, "side": purple}))
	k.puzzle("projector", &"all", [proj_plate], stairs_mem, {"latch": false, "hint": "HINT_HOLD_PLATE"})
	k.slab(Vector3(4, 6.8, -67), Vector2(8, 6), 1.0, {"top": steel, "side": purple})
	var top_lever: Lever = k.lever(Vector3(6, 6.8, -68), 0, {"complex": true})
	var defko_lift: MovingPlatform = k.moving(Vector3(-4, -0.3, -60), Vector3(3, 0.6, 3), [Vector3(0, 6.8, 0)], 1.8, {"powered": false, "wait": 2.0, "top": orange, "side": purple})
	k.puzzle("defko_lift", &"all", [top_lever], [defko_lift], {"persistent": true})
	k.slab(Vector3(-4, 6.8, -64.5), Vector2(4, 4), 1.0, {"top": steel, "side": purple})
	k.slab(Vector3(0, 6.8, -67), Vector2(4, 3), 1.0, {"top": steel, "side": purple})
	k.route_point(Vector3(4, 6.8, -67), &"caki", "memory stairs held by companion")
	k.route_point(Vector3(-4, 6.8, -64.5), &"defko", "lift")
	k.slab(Vector3(4, 8.2, -72), Vector2(6, 4), 2.0, {"top": orange, "side": purple})
	k.route_point(Vector3(4, 8.2, -72))
	k.exit_portal(Vector3(4, 8.2, -73), 0)
	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.4
	cyl.bottom_radius = 1.5
	cyl.height = 14.0
	beam.mesh = cyl
	beam.material_override = MaterialLibrary.energy(orange, lav, 1.0, 0.6)
	beam.position = Vector3(-8, 7, -60)
	k.decor_root.add_child(beam)
	k.prop("smokestack", Vector3(-8, 0, -66), 0, 1.4)
	k.sparks_column(Vector3(4, 1.5, -56), 5.0, 5)
	# --- Optional ----------------------------------------------------------------------------------
	k.slab(Vector3(12, 0, -36), Vector2(4, 4), 4.0, {"top": steel, "side": purple})
	k.crawl_tunnel(Vector3(9, 0, -36), 2.5, 90)
	k.ticket(Vector3(12.5, 0, -36))
	k.anchor(Vector3(-10, 9.0, -36))
	k.slab(Vector3(-12, 7.0, -40), Vector2(3, 3), 1.0, {"top": warn, "side": purple})
	k.ticket(Vector3(-12, 7.0, -40))
	k.breakable(Vector3(0, -0.2, -52), Vector3(2.6, 0.4, 2.6), &"slam", "w5_l2:memory_vault")
	k.slab(Vector3(0, -4.0, -52), Vector2(4, 4), 1.0, {"top": lav, "side": purple})
	k.slab(Vector3(2.6, -2.0, -52), Vector2(1.4, 2), 1.0, {"top": lav, "side": purple})
	k.ticket(Vector3(-0.5, -4.0, -52.5))
	k.heart(Vector3(6, 0, -49))
	k.sparks_trail_to_total([Vector3(-7, 0, 1), Vector3(7, 0, 1), Vector3(6, 0, -24), Vector3(-6, 0, -36), Vector3(6, 0, -48), Vector3(0, 6.8, -66)])
