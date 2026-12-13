extends TestCase
## End-to-end flows: menus, new game, cinematic skip, level transitions,
## pause, dialogue, campaign progression to the ending and corrupt saves.


func _wait_scene(timeout: float = 20.0) -> void:
	var t: float = 0.0
	await get_tree().process_frame
	while (SceneManager.is_busy()) and t < timeout:
		await get_tree().process_frame
		t += get_process_delta_time()
	await physics(10)


func test_main_menu_loads() -> void:
	SceneManager.change_scene("res://scenes/menus/main_menu.tscn", false)
	await _wait_scene()
	var cs: Node = get_tree().current_scene
	check(cs != null and cs.name == "MainMenu", "main menu is the current scene")
	cs.call("_show_main")
	await physics(5)
	cs.call("_show_slots", "new")
	await physics(5)
	cs.call("_open_settings")
	await physics(10)
	var settings: Node = cs.get_node_or_null("settings_menu")
	check(cs.find_children("*", "CanvasLayer", false, false).size() >= 1, "settings overlay opened")


func test_new_game_intro_skip_reaches_hub() -> void:
	GameManager.test_mode = false
	ProgressionManager.start_new_game(1)
	SceneManager.change_scene("res://scenes/cinematics/intro.tscn")
	await _wait_scene()
	await seconds(1.0)
	var cine: CinematicPlayer = get_tree().current_scene.get("cine")
	check(cine != null and cine.is_running(), "opening cinematic running")
	DialogueManager.request_skip()
	if DialogueManager._box != null:
		DialogueManager._box.call("force_advance")
	cine.skip()
	for i: int in 400:
		await get_tree().process_frame
		var cs: Node = get_tree().current_scene
		if cs != null and cs.get("level_id") == &"hub" and not SceneManager.is_busy():
			break
		if DialogueManager.is_active() and DialogueManager._box != null:
			DialogueManager._box.call("force_advance")
	GameManager.test_mode = true
	check(ProgressionManager.has_flag(&"intro_done"), "skipping applied the intro story flag")
	check(get_tree().current_scene.get("level_id") == &"hub", "arrived in the hub")
	SaveManager.delete_slot(1)


func test_level_transition_and_pause() -> void:
	GameManager.test_mode = true
	ProgressionManager.state = ProgressionManager.new_state()
	ProgressionManager.set_flag(&"intro_done")
	GameManager.enter_level(&"w1_l1")
	await _wait_scene()
	check(get_tree().current_scene.get("level_id") == &"w1_l1", "entered W1-L1")
	check(GameManager.current_level_id == &"w1_l1", "game manager registered the level")
	GameManager.open_pause_menu()
	await get_tree().process_frame
	check(get_tree().paused, "pause menu pauses the game")
	for n: Node in get_tree().root.get_children():
		if n.name == "pause_menu":
			n.call("_resume")
	await physics(3)
	await get_tree().process_frame
	check(not get_tree().paused, "resume unpauses")


func test_dialogue_progression() -> void:
	var done: Array = [false]
	var f := func() -> void:
		await DialogueManager.play(&"w1_intro")
		done[0] = true
	f.call()
	for i: int in 12:
		await physics(10)
		if DialogueManager._box != null:
			DialogueManager._box.call("force_advance")
	check(done[0], "conversation advanced to the end")
	check(ProgressionManager.dialogue_seen(&"w1_intro"), "conversation marked as seen")


func test_full_campaign_progression() -> void:
	# Simulated progression through every level via the real unlock rules.
	ProgressionManager.state = ProgressionManager.new_state()
	ProgressionManager.set_flag(&"intro_done")
	for w: StringName in LevelCatalog.WORLDS:
		check(ProgressionManager.is_world_unlocked(w), "world %s unlocked in order" % w)
		for id: StringName in LevelCatalog.levels_in_world(w):
			var info: Dictionary = LevelCatalog.info(id)
			if info["kind"] == "challenge":
				continue
			check(ProgressionManager.is_level_unlocked(id), "%s unlocked when reached" % id)
			for a: StringName in info.get("teaches", []):
				ProgressionManager.unlock_ability(a)
			ProgressionManager.mark_level_complete(id, 60.0)
			if info["kind"] == "boss":
				ProgressionManager.restore_core(w)
	check(ProgressionManager.core_count() == 5, "five cores restored")
	check(ProgressionManager.is_level_unlocked(&"finale"), "finale unlocked")
	ProgressionManager.mark_level_complete(&"finale", 60.0)
	ProgressionManager.state["game_completed"] = true
	check(ProgressionManager.hub_stage() == 5, "hub fully restored")
	# Every level scene exists for the campaign.
	for id: StringName in LevelCatalog.LEVELS:
		check(ResourceLoader.exists(LevelCatalog.info(id)["scene"]), "scene exists for %s" % id)


func test_corrupt_save_menu_path() -> void:
	SaveManager.delete_slot(0)
	DirAccess.make_dir_recursive_absolute(SaveManager.SAVE_DIR)
	var f := FileAccess.open(SaveManager.slot_path(0), FileAccess.WRITE)
	f.store_string("not json at all")
	f.close()
	check(not ProgressionManager.load_game(0), "corrupted save refuses to load")
	var s: Dictionary = SaveManager.slot_summary(0)
	check(bool(s.get("corrupt", false)), "slot summary flags corruption for the menu")
	SaveManager.delete_slot(0)


func test_postgame_load_into_hub() -> void:
	ProgressionManager.start_new_game(1)
	ProgressionManager.state["game_completed"] = true
	for w: StringName in LevelCatalog.WORLDS:
		ProgressionManager.restore_core(w)
	ProgressionManager.save_game()
	check(ProgressionManager.load_game(1), "post-game save loads")
	GameManager.test_mode = true
	GameManager.enter_level(&"hub", "postgame")
	await _wait_scene()
	check(get_tree().current_scene.get("level_id") == &"hub", "post-game hub loads")
	check(get_tree().get_nodes_in_group(&"level_portals").size() >= 1, "finale portal present in restored hub")
	SaveManager.delete_slot(1)
