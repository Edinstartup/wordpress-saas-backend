extends TestCase
## Settings persistence and runtime input rebinding with conflict swapping.


func test_settings_persist() -> void:
	var old: float = SettingsManager.get_float("audio", "music")
	SettingsManager.set_value("audio", "music", 0.33)
	SettingsManager.set_value("gameplay", "invert_y", true)
	SettingsManager._values = SettingsManager.DEFAULTS.duplicate(true)
	SettingsManager.load_settings()
	near(SettingsManager.get_float("audio", "music"), 0.33, 0.001, "music volume reloaded")
	check(SettingsManager.get_bool("gameplay", "invert_y"), "invert_y reloaded")
	SettingsManager.set_value("audio", "music", old)
	SettingsManager.set_value("gameplay", "invert_y", false)


func test_audio_bus_volume_applied() -> void:
	SettingsManager.set_value("audio", "sfx", 0.5)
	var db: float = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	near(db, linear_to_db(0.5), 0.05, "SFX bus volume follows setting")
	SettingsManager.set_value("audio", "sfx", 0.85)


func test_preset() -> void:
	SettingsManager.apply_preset("low")
	check(SettingsManager.get_int("graphics", "particle_quality") == 0, "low preset lowers particles")
	SettingsManager.apply_preset("high")
	check(SettingsManager.get_bool("graphics", "ssao"), "high preset enables SSAO")


func test_rebind_and_conflict() -> void:
	InputManager.restore_defaults()
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_G
	var conflict: StringName = InputManager.rebind(&"interact", ev)
	check(conflict == &"", "no conflict for free key")
	check(InputMap.action_has_event(&"interact", ev), "interact bound to G")
	var space := InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	conflict = InputManager.rebind(&"interact", space)
	check(conflict == &"jump", "conflict with jump detected")
	var jump_has_g: bool = false
	for e: InputEvent in InputMap.action_get_events(&"jump"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_G:
			jump_has_g = true
	check(jump_has_g, "jump received the old key (swap)")
	InputManager.restore_defaults()
	var restored: bool = false
	for e: InputEvent in InputMap.action_get_events(&"interact"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_E:
			restored = true
	check(restored, "defaults restored")


func test_event_serialization() -> void:
	for ev: InputEvent in [InputManager._key(KEY_Q), InputManager._joy(JOY_BUTTON_Y), InputManager._axis(JOY_AXIS_TRIGGER_RIGHT, 1.0), InputManager._mouse(MOUSE_BUTTON_RIGHT)]:
		var back: InputEvent = InputManager.deserialize_event(InputManager.serialize_event(ev))
		check(InputManager._events_equal(ev, back), "event round-trips: %s" % ev)


func test_prompts_exist() -> void:
	for a: StringName in InputManager.REBINDABLE_ACTIONS:
		check(InputManager.prompt(a) != "?", "prompt for %s" % a)
