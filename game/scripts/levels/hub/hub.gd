extends LevelBase
## CENTRAL HUB — Festival Town Maštovac.
## Landmark: the Heart of Imagination machine in the festival square.
## Five world portals ring the square; each restored core visibly repairs the
## town (fountain, bakery, bridge, underground passage, rooftop path, lights),
## adds NPCs/dialogue and finally opens the finale portal.

const PORTAL_RADIUS: float = 21.0

var _stage: int = 0
var _heart_core: Node3D = null


func build(k: LevelKit) -> void:
	_stage = ProgressionManager.hub_stage()
	var done: bool = bool(ProgressionManager.state.get("game_completed", false))
	# --- Ground (with a hole for the underground hatch at (12, 0, 18)) ---------
	k.slab(Vector3(0, 0, -12), Vector2(96, 52), 3.0)            # z -38..14
	k.slab(Vector3(-27, 0, 25), Vector2(42, 22), 3.0)           # x -48..-6, z 14..36
	k.slab(Vector3(3, 0, 16), Vector2(18, 4), 3.0)              # x -6..12, z 14..18
	k.slab(Vector3(3, 0, 29), Vector2(18, 14), 3.0)             # x -6..12, z 22..36 (canal z 18..22)
	k.slab(Vector3(33, 0, 25), Vector2(30, 22), 3.0)            # x 18..48
	k.slab(Vector3(15, 0, 16), Vector2(6, 4), 3.0)              # x 12..18, z 14..18
	k.slab(Vector3(15, 0, 30), Vector2(6, 12), 3.0)             # x 12..18, z 24..36 (hatch hole z 18..24)
	# Plaza
	k.platform(Vector3(0, 0.05, 0), Vector3(30, 0.3, 30), {"cylinder": true, "top": Color("d8c7a8"), "side": Color("9c8a74"), "stripes": 0.0, "surface": "stone"})
	k.spawn(Vector3(0, 0.2, 10), Vector3(0, 0, -1))
	# Heart of Imagination machine (solid) with its core slot glowing by stage.
	var machine: Node3D = k.prop("heart_machine", Vector3(0, 0.2, -2), 0, 1.0, Vector3(5, 9, 5))
	_heart_core = Props.part(machine, "CoreSlot")
	_update_heart()
	var fountain: Node3D = k.prop("fountain", Vector3(-7, 0.2, 5), 0, 1.0, Vector3(4, 1.0, 4))
	if _stage >= 1:
		var w := MeshInstance3D.new()
		w.mesh = MeshFactory.rounded_cylinder(1.6, 0.1, 0.05)
		w.material_override = MaterialLibrary.water(Color(0.4, 0.8, 0.95, 0.8), Color(0.2, 0.5, 0.8, 0.9))
		w.position = Vector3(0, 0.75, 0)
		fountain.add_child(w)
		var spout := CPUParticles3D.new()
		spout.amount = int(40 * SettingsManager.particle_scale())
		spout.lifetime = 1.2
		spout.direction = Vector3.UP
		spout.spread = 12.0
		spout.initial_velocity_min = 3.0
		spout.initial_velocity_max = 4.0
		var q := SphereMesh.new()
		q.radius = 0.08
		q.height = 0.16
		spout.mesh = q
		spout.material_override = MaterialLibrary.toon(Color(0.7, 0.9, 1.0, 0.8), 0.4)
		spout.position.y = 1.8
		fountain.add_child(spout)
	k.prop("bench", Vector3(-3, 0.2, 8), 170)
	k.prop("bench", Vector3(4, 0.2, 8), 190)
	k.prop("street_lamp", Vector3(9, 0.2, 9), 0)
	k.prop("street_lamp", Vector3(-10, 0.2, -8), 0)
	k.prop("festival_arch", Vector3(6, 0, 27), 180)
	# --- World portals ---------------------------------------------------------------
	var i: int = 0
	for w: StringName in LevelCatalog.WORLDS:
		var a: float = deg_to_rad(-64.0 + i * 32.0)
		var p := Vector3(sin(a) * PORTAL_RADIUS, 0, -cos(a) * PORTAL_RADIUS)
		var wp := WorldPortal.new()
		wp.world = w
		wp.position = p
		wp.rotation.y = a + PI
		k.gameplay_root.add_child(wp)
		k.platform(p + Vector3.DOWN * 0.1 + Vector3(0, 0.15, 0), Vector3(5, 0.5, 5), {"cylinder": true, "alt": true, "radius": 0.2})
		var marker := Marker3D.new()
		marker.position = p + (Vector3.ZERO - p).normalized() * 3.5
		marker.look_at_from_position(marker.position, marker.position + (Vector3.ZERO - p).normalized(), Vector3.UP)
		marker.rotate_object_local(Vector3.UP, PI)
		k.gameplay_root.add_child(marker)
		register_checkpoint("portal_" + String(w), marker)
		# Decoration themed per world, appears when the world is restored.
		if ProgressionManager.has_core(w):
			var deco: Array = WorldThemes.get_theme(w)["decor"]
			for j: int in 2:
				k.prop(deco[j % deco.size()], p + Vector3(cos(a) * (3.5 if j == 0 else -3.5), 0, sin(a) * (3.5 if j == 0 else -3.5)), randf() * 360.0, 0.6)
		i += 1
	var post := Marker3D.new()
	post.position = Vector3(0, 0.2, 9)
	k.gameplay_root.add_child(post)
	register_checkpoint("postgame", post)
	# Finale portal in front of the machine once all five cores are back.
	if ProgressionManager.core_count() >= 5:
		var fp: LevelPortal = k.level_portal(Vector3(0, 0.2, 4.0), &"finale", 0)
		fp.scale = Vector3(1.2, 1.2, 1.2)
	# --- Houses, market, rooftops ------------------------------------------------------
	var house_specs: Array = [["house_a", Vector3(-30, 0, -8), 70.0, 1], ["house_b", Vector3(-32, 0, 6), 100.0, 0], ["house_a", Vector3(32, 0, -6), -70.0, 2],
		["house_b", Vector3(34, 0, 8), -100.0, 0], ["house_a", Vector3(-18, 0, 30), 160.0, 4], ["house_b", Vector3(-30, 0, 28), 140.0, 0],
		["workshop_building", Vector3(28, 0, 30), -150.0, 1], ["tower_round", Vector3(-40, 0, -28), 0.0, 0], ["tower_round", Vector3(42, 0, -26), 0.0, 3]]
	for hs: Array in house_specs:
		var needed: int = int(hs[3])
		var pos: Vector3 = hs[1]
		if _stage >= needed:
			k.prop(hs[0], pos, hs[2], 1.0, Vector3(6, 6, 6) if hs[0] != "tower_round" else Vector3(4, 10, 4))
		else:
			# Missing houses float high above town (the broken dimension).
			var n: Node3D = k.prop(hs[0], pos + Vector3.UP * (18.0 + needed * 3.0), hs[2] + 25.0, 0.9)
			n.rotation.z = 0.3
			n.set_meta(&"floating", true)
	if _stage >= 2:
		k.prop("market_stall", Vector3(10, 0.2, -10), -40)
		k.prop("market_stall", Vector3(-12, 0.2, -12), 40)
		k.npc("npc_citizen_a", Vector3(10, 0.2, -7.5), 200, &"baker", &"hub_core_2", [], ["BARK_NPC_TOWN_4"])
	else:
		k.prop("crate", Vector3(10, 0.2, -10), 20)
	# Rooftop path (stairs + roof walk + secret room) — complete from stage 4.
	k.stairs(Vector3(-24, 0, 18), Vector3(0, 0, 1), 10, 0.5, 0.7, 2.5)
	k.slab(Vector3(-24, 5.0, 26), Vector2(4, 4), 0.6, {"alt": true})
	if _stage >= 4:
		k.slab(Vector3(-30, 5.0, 26), Vector2(8, 2), 0.4, {"alt": true})
	else:
		k.slab(Vector3(-28.5, 5.0, 26), Vector2(1.5, 2), 0.4, {"alt": true})
		k.slab(Vector3(-32, 5.0, 26), Vector2(1.5, 2), 0.4, {"alt": true})
	k.slab(Vector3(-36, 5.4, 26), Vector2(5, 5), 0.6, {"alt": true})
	k.platform(Vector3(-36, 6.9, 23.6), Vector3(5, 3, 0.4), {"alt": true})
	k.platform(Vector3(-36, 6.9, 28.4), Vector3(5, 3, 0.4), {"alt": true})
	k.platform(Vector3(-38.4, 6.9, 26), Vector3(0.4, 3, 5), {"alt": true})
	k.platform(Vector3(-36, 8.6, 26), Vector3(5.4, 0.4, 5.4), {"alt": true})
	k.heart(Vector3(-36.5, 5.4, 26))
	k.bark_zone(Vector3(-36, 5.4, 26), Vector3(4, 3, 4), &"caki", "BARK_SECRET_CAKI")
	# --- Tutorial playground -------------------------------------------------------------
	k.prop("sign_post", Vector3(-20, 0, 8), 30)
	k.bark_zone(Vector3(-20, 0, 8), Vector3(4, 3, 4), &"narrator", "BARK_SIGN_PLAYGROUND")
	k.talk(Vector3(-24, 0, 4), Vector3(6, 3, 6), &"tutorial_playground")
	k.slab(Vector3(-26, 1.0, 0), Vector2(3, 3), 1.5, {"alt": true})
	k.slab(Vector3(-28.5, 2.0, -3), Vector2(3, 3), 2.5, {"alt": true})
	k.slab(Vector3(-25.5, 3.3, -6), Vector2(3, 3), 3.8, {"alt": true})
	k.wall_jump_wall(Vector3(-20, 3, -4), Vector3(0.6, 6, 3))
	k.wall_jump_wall(Vector3(-17, 3, -4), Vector3(0.6, 6, 3))
	k.slab(Vector3(-18.5, 6.2, -7), Vector2(4, 2.5), 0.6)
	k.liftable(Vector3(-22, 0, 1), 1)
	k.liftable(Vector3(-23.5, 0, 3), 0)
	k.push_block(Vector3(-17, 0, 2))
	k.plate(Vector3(-17, 0, 5.5), 3.0)
	k.anchor(Vector3(-28, 7.5, -10))
	k.bounce(Vector3(-21, 0, -10), 16.0)
	# --- Museum ---------------------------------------------------------------------------
	k.prop("museum_building", Vector3(26, 0, 14), -90, 1.0, Vector3(9, 7, 9))
	k.npc("npc_citizen_c", Vector3(20.5, 0, 12), -90, &"kid", &"museum", [], ["BARK_MUSEUM_1"])
	var tickets: int = ProgressionManager.total_tickets()
	for d: int in 9:
		var on: bool = tickets >= (d + 1) * 5
		var ped := MeshInstance3D.new()
		ped.mesh = MeshFactory.rounded_cylinder(0.45, 1.0, 0.1)
		ped.material_override = MaterialLibrary.toon(Color("c9a227") if on else Color("6e6a7c"), 0.6 if on else 0.0)
		ped.position = Vector3(19.5, 0, 6.0 + d * 1.4) if d < 5 else Vector3(21.0, 0, 6.0 + (d - 5) * 1.4)
		k.decor_root.add_child(ped)
		if on:
			var tk: Node3D = Props.instance("golden_ticket")
			tk.position = ped.position + Vector3.UP * 1.3
			k.decor_root.add_child(tk)
	# Challenge trophies (cosmetic reward for completing bonus challenges).
	var ti: int = 0
	for id: StringName in LevelCatalog.LEVELS:
		if LevelCatalog.info(id)["kind"] != "challenge":
			continue
		var tp := Vector3(30.5, 0, 4.0 + ti * 2.2)
		var ped := MeshInstance3D.new()
		ped.mesh = MeshFactory.rounded_cylinder(0.6, 0.8, 0.12)
		ped.material_override = MaterialLibrary.toon(Color("5a3a78"))
		ped.position = tp
		k.decor_root.add_child(ped)
		if ProgressionManager.is_level_complete(id):
			var trophy: Node3D = Props.instance("dimensional_core")
			trophy.position = tp + Vector3.UP * 0.8
			trophy.scale = Vector3(0.7, 0.7, 0.7)
			MaterialLibrary.toonify(trophy)
			for mi: Node in trophy.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = MaterialLibrary.collectible(Color("ffd35c"), Color("ffb020"), 1.0)
			k.decor_root.add_child(trophy)
		ti += 1
	# --- Canal + bridges ---------------------------------------------------------------------
	k.slab(Vector3(3, -2.0, 20), Vector2(18, 4), 1.0, {"top": Color("8a7a5a"), "side": Color("6b5a3a")})
	k.water(Vector3(3, -2.0, 20), Vector3(18, 1.6, 4))
	k.prop("bridge_planks", Vector3(-2, 0, 20), 0, 1.0)
	k.slab(Vector3(-2, -0.15, 20), Vector2(2.6, 4.2), 0.3, {"top": Color("b7793f"), "side": Color("8a5a2b"), "surface": "wood"})
	# --- Underground passage (opens at stage 3) -------------------------------------------------
	var hatch: PoweredMover = k.mover(Vector3(15, -0.2, 21), Vector3(6, 0.4, 6), Vector3(6, -0.6, 0), {"powered": _stage >= 3, "top": Color("6e6a7c"), "side": Color("4a4458"), "duration": 1.5})
	hatch.name = "UndergroundHatch"
	k.stairs(Vector3(15, -6.0, 24.0), Vector3(0, 0, -1), 12, 0.5, 0.5, 2.8, {"top": Color("9c8a74"), "side": Color("6b5a3a")})
	k.slab(Vector3(15, -6.0, 29), Vector2(10, 10), 1.0, {"top": Color("6e6a7c"), "side": Color("4a4458")})
	for wall: Array in [[Vector3(15, -4.0, 34.2), Vector3(10.4, 4, 0.4)], [Vector3(10, -4.0, 29), Vector3(0.4, 4, 10)], [Vector3(20, -4.0, 29), Vector3(0.4, 4, 10)]]:
		k.platform(wall[0], wall[1], {"top": Color("6e6a7c"), "side": Color("4a4458")})
	k.prop("generator", Vector3(18, -6, 32), -30)
	k.prop("book_stack", Vector3(12, -6, 32), 0)
	k.prop("table", Vector3(13, -6, 30), 0)
	k.prop("wrench", Vector3(13, -5.2, 30), 45)
	k.heart(Vector3(16, -6, 31))
	var lab_light := OmniLight3D.new()
	lab_light.position = Vector3(15, -3.5, 29)
	lab_light.light_color = Color("ffcf8a")
	lab_light.omni_range = 9.0
	k.decor_root.add_child(lab_light)
	if _stage >= 3:
		k.npc("npc_professor_skripac", Vector3(14, -6, 32.5), 180, &"professor", &"hub_core_3", [], [])
	k.bark_zone(Vector3(15, 0, 16.5), Vector3(4, 3, 2), &"narrator", "BARK_SIGN_UNDERGROUND")
	k.route_point(Vector3(15, 0, 16.5))
	k.route_point(Vector3(15, -3.0, 21.0), &"any", "lab stairs (hatch open)")
	k.route_point(Vector3(15, -6.0, 27))
	# --- NPCs (progress-dependent) ---------------------------------------------------------------
	k.npc("npc_mayor", Vector3(3, 0.2, 6), 200, &"mayor", &"hub_core_1" if _stage >= 1 else &"hub_welcome", [], ["BARK_NPC_TOWN_1", "BARK_NPC_TOWN_3"])
	if _stage >= 1:
		var hat_done: bool = ProgressionManager.has_flag(&"side_hat_done")
		k.npc("npc_citizen_b", Vector3(-12, 0.2, 2), 90, &"grandpa", &"hub_core_4" if _stage >= 4 else &"", [Vector3(0, 0, 0), Vector3(0, 0, 6)], ["BARK_NPC_TOWN_6"] if hat_done else ["BARK_HAT_GRANDPA"])
		# Side objective: return Grandpa Đuro's floating hat from the rooftop room.
		if not hat_done:
			var hat: Liftable = k.liftable(Vector3(-35, 5.4, 25.5), 0, Color(0, 0, 0, 0), &"hat", "@top_hat")
			hat.box_size = Vector3(0.8, 0.5, 0.8)
			var hat_socket: ObjectSocket = k.socket(Vector3(-13, 0.2, -1.5), Color(0, 0, 0, 0), &"hat")
			hat_socket.changed.connect(func(on: bool) -> void:
				if on and not ProgressionManager.has_flag(&"side_hat_done"):
					ProgressionManager.set_flag(&"side_hat_done")
					DialogueManager.bark(&"grandpa", "BARK_HAT_THANKS", 3.0)
					Effects.confetti(hat_socket.global_position + Vector3.UP * 2.0, 30)
					k.heart(hat_socket.global_position + Vector3(1.5, 0, 0))
					GameManager.autosave())
	if _stage >= 2:
		k.npc("npc_citizen_c", Vector3(6, 0.2, -12), 0, &"kid", &"", [Vector3(0, 0, 0), Vector3(6, 0, 0), Vector3(6, 0, 4)], ["BARK_NPC_TOWN_5"])
	if _stage >= 3:
		k.npc("npc_professor_skripac", Vector3(-4, 0.2, -6), 30, &"professor", &"hub_core_5" if _stage >= 5 else &"", [], ["BARK_NPC_TOWN_7"])
	if _stage >= 4:
		k.npc("npc_citizen_a", Vector3(-26, 0.2, -18), 45, &"baker", &"", [Vector3(0, 0, 0), Vector3(-6, 0, 2)], ["BARK_NPC_TOWN_8"])
	if done:
		k.npc("npc_citizen_b", Vector3(12, 0.2, 4), 220, &"grandpa", &"postgame", [], ["BARK_NPC_TOWN_8"])
	# --- Decoration density ----------------------------------------------------------------------
	k.scatter(["tree_round", "tree_pine", "bush_a", "bush_b", "flower_tulip"], Vector3(0, 0, -30), Vector2(44, 6), 26)
	k.scatter(["tree_round", "bush_b", "flower_daisy"], Vector3(-38, 0, 0), Vector2(8, 30), 16)
	k.scatter(["tree_round", "bush_a", "flower_tulip"], Vector3(40, 0, 0), Vector2(6, 30), 16)
	k.grass_field(Vector3(-28, 0, -10), Vector2(16, 18), 1200)
	k.grass_field(Vector3(30, 0, -10), Vector2(14, 18), 1100)
	var flags: int = 4 + _stage * 3
	for f: int in flags:
		var a: float = TAU * float(f) / float(flags)
		k.prop("flag_pole", Vector3(cos(a) * 16.5, 0.2, sin(a) * 16.5), rad_to_deg(-a))
	if _stage >= 1:
		for b: int in mini(_stage * 2, 8):
			var a: float = TAU * float(b) / 8.0
			var bn: Node3D = k.prop("banner_string", Vector3(cos(a) * 10.0, 4.5, sin(a) * 10.0), rad_to_deg(-a) + 90.0, 1.0)
			bn.scale = Vector3(1.4, 1, 1)
	# Broken-dimension debris floating above town (fewer with each core).
	for d: int in maxi(0, 10 - _stage * 2):
		var n: Node3D = k.prop(["rock_a", "crate", "barrel", "roof_piece", "wall_segment"][d % 5], Vector3(randf_range(-35, 35), randf_range(14, 26), randf_range(-35, 30)), randf() * 360.0, randf_range(0.8, 1.6))
		n.set_meta(&"floating", true)
	k.camera_zone(Vector3(0, 0, 0), Vector3(30, 10, 30), 7.0)
	k.hint(Vector3(0, 0.2, 10), Vector3(8, 3, 6), "HINT_HUB_PORTALS", 6.0)
	k.hint(Vector3(0, 0.2, 13), Vector3(10, 3, 3), "HINT_COMPANION", 6.0)


func _update_heart() -> void:
	if _heart_core == null:
		return
	var glow: float = 0.15 + 0.35 * float(ProgressionManager.core_count())
	var c: Color = Color("8e6cff").lerp(Color("ffd35c"), float(ProgressionManager.core_count()) / 5.0)
	for mi: Node in _heart_core.find_children("*", "MeshInstance3D", true, false) + ([_heart_core] if _heart_core is MeshInstance3D else []):
		(mi as MeshInstance3D).material_override = MaterialLibrary.toon(c, glow)


func _process(delta: float) -> void:
	for n: Node in $Decor.get_children():
		if n is Node3D and (n as Node3D).has_meta(&"floating"):
			var n3 := n as Node3D
			n3.position.y += sin(Time.get_ticks_msec() / 1000.0 + n3.position.x) * 0.25 * delta
			n3.rotation.y += delta * 0.05


func on_level_started() -> void:
	# Restoration beats after returning with a new core.
	for w: int in range(1, 6):
		var flag := StringName("core_scene_pending_%d" % w)
		if ProgressionManager.has_flag(flag):
			ProgressionManager.set_flag(flag, false)
			if not GameManager.test_mode:
				await _restoration_cinematic(w)
	if not ProgressionManager.dialogue_seen(&"hub_welcome") and not GameManager.test_mode:
		await get_tree().create_timer(0.8).timeout
		await DialogueManager.play(&"hub_welcome", true)
	if bool(ProgressionManager.state.get("game_completed", false)) and not ProgressionManager.dialogue_seen(&"postgame") and not GameManager.test_mode:
		await DialogueManager.play(&"postgame", true)
	GameManager.autosave()


func _restoration_cinematic(w: int) -> void:
	var cine := CinematicPlayer.new()
	add_child(cine)
	var conv: StringName = StringName("hub_core_%d" % w)
	var steps: Array = [
		{"cut": [Vector3(0, 14, 24), Vector3(0, 4, -2)]},
		{"sfx": "core_collect"},
		{"call": func() -> void:
			Effects.shockwave(Vector3(0, 1, -2), 18.0, Color(1, 0.9, 0.5, 0.9))
			Effects.confetti(Vector3(0, 8, -2), 70)},
		{"orbit": [Vector3(0, 3, -2), 16.0, 7.0, 20.0, 90.0], "t": 4.0},
		{"say": conv},
	]
	if w == 3:
		steps.append({"cut": [Vector3(22, 4, 14), Vector3(15, 0, 20)]})
		steps.append({"call": func() -> void: EventBus.tutorial_hint.emit(tr("HINT_UNDERGROUND"), 4.0)})
		steps.append({"wait": 2.0})
	cine.play(steps)
	await cine.finished
	cine.queue_free()
