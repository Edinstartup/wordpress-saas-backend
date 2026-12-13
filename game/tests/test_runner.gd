extends Node
## Runs every test suite and writes documentation/test_results.json.
## Usage: godot --headless --path . res://tests/test_runner.tscn [-- suite_name ...]

const SUITES: Array[String] = [
	"res://tests/unit/test_save.gd",
	"res://tests/unit/test_settings_input.gd",
	"res://tests/unit/test_progression.gd",
	"res://tests/unit/test_localization.gd",
	"res://tests/gameplay/test_movement.gd",
	"res://tests/gameplay/test_abilities.gd",
	"res://tests/gameplay/test_party_companion.gd",
	"res://tests/gameplay/test_world_systems.gd",
	"res://tests/integration/test_flow.gd",
]


func _ready() -> void:
	await get_tree().process_frame
	# Scene changes during integration tests must not free the runner itself.
	var placeholder := Node.new()
	placeholder.name = "Placeholder"
	get_tree().root.add_child(placeholder)
	get_tree().current_scene = placeholder
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var results: Array = []
	var total_fail: int = 0
	var total_tests: int = 0
	var total_asserts: int = 0
	for path: String in SUITES:
		var suite_name: String = path.get_file().get_basename()
		if not only.is_empty() and not only.has(suite_name):
			continue
		var tc: TestCase = (load(path) as GDScript).new()
		add_child(tc)
		for m: Dictionary in tc.get_method_list():
			var mn: String = m["name"]
			if not mn.begins_with("test_"):
				continue
			tc.current = mn
			var before: int = tc.failures.size()
			var t0: int = Time.get_ticks_msec()
			await tc.call(mn)
			var ok: bool = tc.failures.size() == before
			total_tests += 1
			if not ok:
				total_fail += 1
			var dt: int = Time.get_ticks_msec() - t0
			print("%s %s.%s (%d ms)" % ["PASS" if ok else "FAIL", suite_name, mn, dt])
			for f: String in tc.failures.slice(before):
				print("    ", f)
			results.append({"suite": suite_name, "test": mn, "passed": ok, "ms": dt, "failures": tc.failures.slice(before)})
		total_asserts += tc.asserts
		tc.queue_free()
		await get_tree().process_frame
	var report: Dictionary = {"generated": Time.get_datetime_string_from_system(), "engine": Engine.get_version_info()["string"], "tests": total_tests, "failed": total_fail, "asserts": total_asserts, "results": results}
	var f := FileAccess.open("res://documentation/test_results.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "  "))
	print("TESTS DONE %d tests, %d failed, %d asserts" % [total_tests, total_fail, total_asserts])
	get_tree().quit(1 if total_fail > 0 else 0)
