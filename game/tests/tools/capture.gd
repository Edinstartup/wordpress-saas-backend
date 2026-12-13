extends Node
## Renders a scene and saves screenshots. Usage:
## godot --path . res://tests/tools/capture.tscn -- <scene> <out_prefix> [frames] [yaw_deg,...]

func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("capture: need <scene> <out>")
		get_tree().quit(1)
		return
	var scene_path: String = args[0]
	var out: String = args[1]
	var frames: int = int(args[2]) if args.size() > 2 else 90
	var yaws: PackedStringArray = args[3].split(",") if args.size() > 3 else PackedStringArray([""])
	GameManager.test_mode = true
	SettingsManager.set_value("accessibility", "navigation_hints", false, false)
	ProgressionManager.state = ProgressionManager.new_state()
	ProgressionManager.set_flag(&"intro_done")
	var inst: Node = (load(scene_path) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(inst)
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().current_scene = inst
	for i: int in frames:
		await get_tree().process_frame
	var idx: int = 0
	for y: String in yaws:
		if y.begins_with("aerial"):
			# Bird's-eye view: high behind the spawn, looking across the level.
			var sp: Vector3 = inst.get("spawn_point") if inst.get("spawn_point") != null else Vector3.ZERO
			var yaw_a: float = deg_to_rad(float(y.substr(6))) if y.length() > 6 else 0.0
			var cam := Camera3D.new()
			cam.far = 900.0
			cam.fov = 70.0
			inst.add_child(cam)
			var back := Vector3(sin(yaw_a), 0, cos(yaw_a))
			cam.global_position = sp + back * 55.0 + Vector3.UP * 42.0
			cam.look_at(sp - back * 40.0, Vector3.UP)
			cam.make_current()
			for i: int in 6:
				await get_tree().process_frame
		elif y != "" and inst.get("camera_rig") != null:
			(inst.get("camera_rig") as Node3D).set("yaw", deg_to_rad(float(y)))
			for i: int in 20:
				await get_tree().process_frame
		var img: Image = get_viewport().get_texture().get_image()
		var path: String = "%s_%d.png" % [out, idx] if yaws.size() > 1 else out + ".png"
		img.save_png(path)
		print("CAPTURED ", path, " fps=", Engine.get_frames_per_second(), " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		idx += 1
	get_tree().quit()
