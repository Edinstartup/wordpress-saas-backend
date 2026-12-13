extends Node
## Captures menus, overlays, dialogue and cinematic frames for visual QA.

const OUT: String = "res://documentation/screenshots/"


func _ready() -> void:
	await get_tree().process_frame
	var ph := Node.new()
	get_tree().root.add_child(ph)
	get_tree().current_scene = ph
	GameManager.test_mode = true
	ProgressionManager.state = ProgressionManager.new_state()
	ProgressionManager.set_flag(&"intro_done")
	ProgressionManager.restore_core(&"workshop")
	ProgressionManager.restore_core(&"candy")
	for i: int in 9:
		ProgressionManager.collect(&"ticket", "w1_l1:ticket_%d" % i)
	# Main menu (title, then main buttons, then slots).
	await _scene("res://scenes/menus/main_menu.tscn", 60)
	await _shot("ui_title")
	get_tree().current_scene.call("_show_main")
	await _frames(25)
	await _shot("ui_main_menu")
	get_tree().current_scene.call("_show_slots", "new")
	await _frames(20)
	await _shot("ui_save_slots")
	get_tree().current_scene.call("_open_settings")
	await _frames(30)
	await _shot("ui_settings")
	# Level with overlays.
	await _scene("res://scenes/worlds/workshop/w1_l1.tscn", 50)
	DialogueManager.play(&"w1_intro")
	await _frames(70)
	await _shot("ui_dialogue")
	DialogueManager.request_skip()
	if DialogueManager._box != null:
		DialogueManager._box.call("force_advance")
	await _frames(20)
	GameManager.open_pause_menu()
	await _frames(20)
	await _shot("ui_pause")
	for n: Node in get_tree().root.get_children():
		if n.name == "pause_menu":
			n.queue_free()
	await _frames(5)
	get_tree().paused = false
	GameManager.open_overlay("res://scenes/ui/world_map.tscn")
	await _frames(20)
	await _shot("ui_world_map")
	for n: Node in get_tree().root.get_children():
		if n.name == "world_map":
			n.queue_free()
	await _frames(5)
	get_tree().paused = false
	# Character close-up: camera near the heroes.
	var lvl: LevelBase = get_tree().current_scene as LevelBase
	lvl.camera_rig.distance = 2.6
	lvl.camera_rig.pitch = deg_to_rad(-8)
	lvl.camera_rig.yaw = PI
	await _frames(40)
	await _shot("char_closeup")
	# Level complete panel.
	var panel: Node = (load("res://scenes/ui/level_complete.tscn") as PackedScene).instantiate()
	panel.set("level_id", &"w1_l1")
	lvl.add_child(panel)
	await _frames(70)
	await _shot("ui_level_complete")
	# Intro cinematic frames.
	GameManager.test_mode = false
	await _scene("res://scenes/cinematics/intro.tscn", 30)
	await _frames(200)
	await _shot("cinematic_intro_1")
	await _frames(250)
	await _shot("cinematic_intro_2")
	get_tree().quit()


func _frames(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame


func _scene(path: String, settle: int) -> void:
	SceneManager.change_scene(path, false)
	await _frames(5)
	while SceneManager.is_busy():
		await get_tree().process_frame
	await _frames(settle)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("CAPTURED ", name)
