extends Node
## Performance probe: loads each level, lets it settle, samples Performance
## monitors for 120 frames and writes documentation/performance_report.json.
## NOTE: when run on software rendering (llvmpipe/lavapipe) FPS and GPU time
## are NOT representative of real hardware; CPU script/physics times, draw
## calls, primitive counts, node counts, memory and load times are.

func _ready() -> void:
	await get_tree().process_frame
	GameManager.test_mode = true
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var rows: Array = []
	for id: StringName in LevelCatalog.all_level_ids():
		if not only.is_empty() and not only.has(String(id)):
			continue
		ProgressionManager.state = ProgressionManager.new_state()
		ProgressionManager.set_flag(&"intro_done")
		var t0: int = Time.get_ticks_usec()
		var lvl: Node = (load(LevelCatalog.info(id)["scene"]) as PackedScene).instantiate()
		get_tree().root.add_child(lvl)
		await get_tree().process_frame
		var load_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		for i: int in 60:
			await get_tree().process_frame
		var acc: Dictionary = {"process_ms": 0.0, "physics_ms": 0.0, "draws": 0.0, "prims": 0.0, "objects": 0.0, "frame_ms": 0.0}
		var n: int = 120
		var peak_frame: float = 0.0
		for i: int in n:
			var f0: int = Time.get_ticks_usec()
			await get_tree().process_frame
			var fm: float = float(Time.get_ticks_usec() - f0) / 1000.0
			peak_frame = maxf(peak_frame, fm)
			acc["frame_ms"] += fm
			acc["process_ms"] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			acc["physics_ms"] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			acc["draws"] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			acc["prims"] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			acc["objects"] += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		var row: Dictionary = {"level": String(id), "load_ms": snappedf(load_ms, 0.1), "build_ms": lvl.get("build_ms")}
		for k: String in acc:
			row[k] = snappedf(float(acc[k]) / n, 0.01)
		row["peak_frame_ms"] = snappedf(peak_frame, 0.1)
		row["nodes"] = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		row["static_mem_mb"] = snappedf(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, 0.1)
		row["video_mem_mb"] = snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, 0.1)
		row["nav_regions"] = Performance.get_monitor(Performance.NAVIGATION_3D_REGION_COUNT)
		row["nav_polygons"] = Performance.get_monitor(Performance.NAVIGATION_3D_POLYGON_COUNT)
		row["nav_ms"] = snappedf(Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0, 0.01)
		rows.append(row)
		print("PERF ", JSON.stringify(row))
		lvl.queue_free()
		for i: int in 5:
			await get_tree().process_frame
	var report: Dictionary = {"generated": Time.get_datetime_string_from_system(), "renderer": RenderingServer.get_current_rendering_method(), "adapter": RenderingServer.get_video_adapter_name(), "cpu": OS.get_processor_name(), "cores": OS.get_processor_count(), "levels": rows}
	var f := FileAccess.open("res://documentation/performance_report.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(report, "  "))
	print("PERF DONE")
	get_tree().quit()
