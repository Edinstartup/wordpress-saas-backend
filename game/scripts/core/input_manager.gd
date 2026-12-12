extends Node
## Input actions, default bindings, runtime rebinding, device detection and
## dynamic button prompts. Bindings are persisted to user://input.cfg.

const INPUT_PATH: String = "user://input.cfg"
const STICK_DEADZONE: float = 0.2

enum Device { KEYBOARD, XBOX, PLAYSTATION }

## Gameplay actions in display order (for the rebinding UI).
const REBINDABLE_ACTIONS: Array[StringName] = [
	&"move_forward", &"move_back", &"move_left", &"move_right",
	&"jump", &"sprint", &"interact", &"switch_character", &"companion_command",
	&"primary_action", &"secondary_action", &"special_ability", &"focus",
	&"reset_puzzle", &"world_map", &"pause",
	&"camera_up", &"camera_down", &"camera_left", &"camera_right",
]

var current_device: Device = Device.KEYBOARD
var _defaults: Dictionary = {}  # action -> Array[InputEvent]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_defaults()
	_install(_defaults)
	load_bindings()
	Input.joy_connection_changed.connect(_on_joy_connection_changed)


func _build_defaults() -> void:
	_defaults.clear()
	_def(&"move_forward", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_def(&"move_back", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_def(&"move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_def(&"move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_def(&"camera_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)])
	_def(&"camera_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)])
	_def(&"camera_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)])
	_def(&"camera_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)])
	_def(&"jump", [_key(KEY_SPACE), _joy(JOY_BUTTON_A)])
	_def(&"sprint", [_key(KEY_SHIFT), _joy(JOY_BUTTON_LEFT_STICK)])
	_def(&"interact", [_key(KEY_E), _joy(JOY_BUTTON_X)])
	_def(&"switch_character", [_key(KEY_TAB), _joy(JOY_BUTTON_Y)])
	_def(&"companion_command", [_key(KEY_Q), _joy(JOY_BUTTON_LEFT_SHOULDER)])
	_def(&"primary_action", [_mouse(MOUSE_BUTTON_LEFT), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)])
	_def(&"secondary_action", [_mouse(MOUSE_BUTTON_RIGHT), _joy(JOY_BUTTON_B)])
	_def(&"special_ability", [_key(KEY_F), _joy(JOY_BUTTON_RIGHT_SHOULDER)])
	_def(&"focus", [_key(KEY_C), _mouse(MOUSE_BUTTON_MIDDLE), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)])
	_def(&"reset_puzzle", [_key(KEY_R), _joy(JOY_BUTTON_DPAD_DOWN)])
	_def(&"world_map", [_key(KEY_M), _joy(JOY_BUTTON_BACK)])
	_def(&"pause", [_key(KEY_ESCAPE), _joy(JOY_BUTTON_START)])
	# UI navigation (not rebindable, but controller support guaranteed).
	_def(&"ui_accept", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _joy(JOY_BUTTON_A)])
	_def(&"ui_cancel", [_key(KEY_ESCAPE), _joy(JOY_BUTTON_B)])
	_def(&"ui_up", [_key(KEY_UP), _key(KEY_W), _joy(JOY_BUTTON_DPAD_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)])
	_def(&"ui_down", [_key(KEY_DOWN), _key(KEY_S), _joy(JOY_BUTTON_DPAD_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)])
	_def(&"ui_left", [_key(KEY_LEFT), _key(KEY_A), _joy(JOY_BUTTON_DPAD_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)])
	_def(&"ui_right", [_key(KEY_RIGHT), _key(KEY_D), _joy(JOY_BUTTON_DPAD_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)])
	_def(&"ui_page_left", [_key(KEY_Q), _joy(JOY_BUTTON_LEFT_SHOULDER)])
	_def(&"ui_page_right", [_key(KEY_E), _joy(JOY_BUTTON_RIGHT_SHOULDER)])
	_def(&"dialogue_advance", [_key(KEY_SPACE), _key(KEY_ENTER), _key(KEY_E), _mouse(MOUSE_BUTTON_LEFT), _joy(JOY_BUTTON_A), _joy(JOY_BUTTON_X)])
	_def(&"cinematic_skip", [_key(KEY_ESCAPE), _key(KEY_BACKSPACE), _joy(JOY_BUTTON_START), _joy(JOY_BUTTON_BACK)])


func _def(action: StringName, events: Array) -> void:
	_defaults[action] = events


func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


func _joy(button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.device = -1
	return e


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = value
	e.device = -1
	return e


func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e


func _install(map: Dictionary) -> void:
	for action: StringName in map:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, STICK_DEADZONE)
		InputMap.action_set_deadzone(action, STICK_DEADZONE)
		for ev: InputEvent in map[action]:
			InputMap.action_add_event(action, ev)


## Returns the action currently bound to an equivalent event (conflict), or &"".
func find_conflict(action: StringName, event: InputEvent) -> StringName:
	for other: StringName in REBINDABLE_ACTIONS:
		if other == action:
			continue
		for ev: InputEvent in InputMap.action_get_events(other):
			if _events_equal(ev, event):
				return other
	return &""


## Rebinds the slot of `action` that belongs to the same device class as `event`.
## If another action used that event it is swapped to the old event.
func rebind(action: StringName, event: InputEvent) -> StringName:
	var conflict: StringName = find_conflict(action, event)
	var old_event: InputEvent = _first_event_of_class(action, event)
	_replace_event(action, old_event, event)
	if conflict != &"":
		var conflict_event: InputEvent = null
		for ev: InputEvent in InputMap.action_get_events(conflict):
			if _events_equal(ev, event):
				conflict_event = ev
		if conflict_event != null:
			InputMap.action_erase_event(conflict, conflict_event)
			if old_event != null:
				InputMap.action_add_event(conflict, old_event)
	save_bindings()
	return conflict


func _replace_event(action: StringName, old_event: InputEvent, new_event: InputEvent) -> void:
	if old_event != null:
		InputMap.action_erase_event(action, old_event)
	InputMap.action_add_event(action, new_event)


func _first_event_of_class(action: StringName, like: InputEvent) -> InputEvent:
	var want_pad: bool = like is InputEventJoypadButton or like is InputEventJoypadMotion
	for ev: InputEvent in InputMap.action_get_events(action):
		var is_pad: bool = ev is InputEventJoypadButton or ev is InputEventJoypadMotion
		if is_pad == want_pad:
			return ev
	return null


func _events_equal(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return (a as InputEventKey).physical_keycode == (b as InputEventKey).physical_keycode
	if a is InputEventMouseButton and b is InputEventMouseButton:
		return (a as InputEventMouseButton).button_index == (b as InputEventMouseButton).button_index
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	if a is InputEventJoypadMotion and b is InputEventJoypadMotion:
		var ma := a as InputEventJoypadMotion
		var mb := b as InputEventJoypadMotion
		return ma.axis == mb.axis and signf(ma.axis_value) == signf(mb.axis_value)
	return false


func restore_defaults() -> void:
	_install(_defaults)
	save_bindings()


func save_bindings() -> void:
	var cfg := ConfigFile.new()
	for action: StringName in REBINDABLE_ACTIONS:
		var list: Array = []
		for ev: InputEvent in InputMap.action_get_events(action):
			list.append(serialize_event(ev))
		cfg.set_value("bindings", String(action), list)
	cfg.save(INPUT_PATH)


func load_bindings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(INPUT_PATH) != OK:
		return
	for action: StringName in REBINDABLE_ACTIONS:
		if not cfg.has_section_key("bindings", String(action)):
			continue
		var list: Variant = cfg.get_value("bindings", String(action))
		if not list is Array:
			continue
		var events: Array[InputEvent] = []
		for d: Variant in list:
			if d is Dictionary:
				var ev: InputEvent = deserialize_event(d)
				if ev != null:
					events.append(ev)
		if events.is_empty():
			continue
		InputMap.action_erase_events(action)
		for ev: InputEvent in events:
			InputMap.action_add_event(action, ev)


func serialize_event(ev: InputEvent) -> Dictionary:
	if ev is InputEventKey:
		return {"type": "key", "code": int((ev as InputEventKey).physical_keycode)}
	if ev is InputEventMouseButton:
		return {"type": "mouse", "button": int((ev as InputEventMouseButton).button_index)}
	if ev is InputEventJoypadButton:
		return {"type": "joy_button", "button": int((ev as InputEventJoypadButton).button_index)}
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		return {"type": "joy_axis", "axis": int(m.axis), "value": signf(m.axis_value)}
	return {}


func deserialize_event(d: Dictionary) -> InputEvent:
	match str(d.get("type", "")):
		"key":
			return _key(int(d.get("code", 0)) as Key)
		"mouse":
			return _mouse(int(d.get("button", 1)) as MouseButton)
		"joy_button":
			return _joy(int(d.get("button", 0)) as JoyButton)
		"joy_axis":
			return _axis(int(d.get("axis", 0)) as JoyAxis, float(d.get("value", 1.0)))
	return null


func _input(event: InputEvent) -> void:
	var dev: Device = current_device
	if event is InputEventKey or event is InputEventMouseButton:
		dev = Device.KEYBOARD
	elif event is InputEventMouseMotion:
		if (event as InputEventMouseMotion).relative.length() > 2.0:
			dev = Device.KEYBOARD
	elif event is InputEventJoypadButton:
		dev = _pad_kind(event.device)
	elif event is InputEventJoypadMotion:
		if absf((event as InputEventJoypadMotion).axis_value) > 0.5:
			dev = _pad_kind(event.device)
	if dev != current_device:
		current_device = dev
		EventBus.input_device_changed.emit(device_name())


func _pad_kind(device_id: int) -> Device:
	var n: String = Input.get_joy_name(device_id).to_lower()
	if n.contains("playstation") or n.contains("ps4") or n.contains("ps5") or n.contains("dualshock") or n.contains("dualsense") or n.contains("sony"):
		return Device.PLAYSTATION
	return Device.XBOX


func device_name() -> StringName:
	return [&"keyboard", &"xbox", &"playstation"][current_device]


func is_using_pad() -> bool:
	return current_device != Device.KEYBOARD


func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected and is_using_pad():
		current_device = Device.KEYBOARD
		EventBus.input_device_changed.emit(device_name())
		# Pause gameplay so the player does not lose control silently.
		EventBus.pause_requested.emit()


## Human readable label for the first binding of `action` for the current device.
func prompt(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	var want_pad: bool = is_using_pad()
	for ev: InputEvent in InputMap.action_get_events(action):
		var is_pad: bool = ev is InputEventJoypadButton or ev is InputEventJoypadMotion
		if is_pad == want_pad:
			return event_label(ev)
	var evs: Array[InputEvent] = InputMap.action_get_events(action)
	return event_label(evs[0]) if not evs.is_empty() else "—"


func event_label(ev: InputEvent) -> String:
	if ev is InputEventKey:
		var code: Key = (ev as InputEventKey).physical_keycode
		return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(code)) if DisplayServer.get_name() != "headless" else OS.get_keycode_string(code)
	if ev is InputEventMouseButton:
		match (ev as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: return tr("INPUT_LMB")
			MOUSE_BUTTON_RIGHT: return tr("INPUT_RMB")
			MOUSE_BUTTON_MIDDLE: return tr("INPUT_MMB")
		return "Mouse %d" % (ev as InputEventMouseButton).button_index
	var ps: bool = current_device == Device.PLAYSTATION
	if ev is InputEventJoypadButton:
		var b: JoyButton = (ev as InputEventJoypadButton).button_index
		var xbox: Dictionary = {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_START: "Menu", JOY_BUTTON_BACK: "View", JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS", JOY_BUTTON_DPAD_UP: "D-Pad ↑", JOY_BUTTON_DPAD_DOWN: "D-Pad ↓", JOY_BUTTON_DPAD_LEFT: "D-Pad ←", JOY_BUTTON_DPAD_RIGHT: "D-Pad →"}
		var psx: Dictionary = {JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1", JOY_BUTTON_START: "Options", JOY_BUTTON_BACK: "Share", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_DPAD_UP: "D-Pad ↑", JOY_BUTTON_DPAD_DOWN: "D-Pad ↓", JOY_BUTTON_DPAD_LEFT: "D-Pad ←", JOY_BUTTON_DPAD_RIGHT: "D-Pad →"}
		var table: Dictionary = psx if ps else xbox
		return str(table.get(b, "Btn %d" % b))
	if ev is InputEventJoypadMotion:
		var m := ev as InputEventJoypadMotion
		match m.axis:
			JOY_AXIS_TRIGGER_LEFT: return "L2" if ps else "LT"
			JOY_AXIS_TRIGGER_RIGHT: return "R2" if ps else "RT"
			JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y: return "L-Stick" if not ps else "L"
			JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y: return "R-Stick" if not ps else "R"
	return "?"


## Camera-look vector from the right stick (already deadzoned).
func get_look_vector() -> Vector2:
	return Input.get_vector(&"camera_left", &"camera_right", &"camera_up", &"camera_down", STICK_DEADZONE)


func get_move_vector() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back", STICK_DEADZONE)


func vibrate(weak: float, strong: float, duration: float) -> void:
	if not SettingsManager.get_bool("gameplay", "vibration"):
		return
	for d: int in Input.get_connected_joypads():
		Input.start_joy_vibration(d, weak, strong, duration)
