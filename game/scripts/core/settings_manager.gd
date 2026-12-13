extends Node
## Persistent player settings (graphics, audio, gameplay, accessibility).
## Stored in user://settings.cfg and applied on startup.

const SETTINGS_PATH: String = "user://settings.cfg"

const DEFAULTS: Dictionary = {
	"graphics": {
		"preset": "high",
		"window_mode": "fullscreen",  # fullscreen | borderless | windowed
		"resolution": Vector2i(1920, 1080),
		"vsync": true,
		"fps_limit": 0,
		"shadow_quality": 2,  # 0 off, 1 low, 2 medium, 3 high
		"msaa": 1,  # 0 off, 1 2x, 2 4x
		"fxaa": true,
		"render_scale": 1.0,
		"ssao": true,
		"particle_quality": 2,  # 0 low, 1 medium, 2 high
		"retro_style": true,  # PS1-style low-poly faceted models + cartoon ink outlines
	},
	"audio": {
		"master": 0.9,
		"music": 0.7,
		"sfx": 0.85,
		"dialogue": 0.9,
		"ambience": 0.6,
		"ui": 0.8,
	},
	"gameplay": {
		"language": "bs",
		"difficulty": 1,  # 0 relaxed, 1 normal, 2 hard
		"camera_sensitivity": 1.0,
		"invert_y": false,
		"invert_x": false,
		"auto_recenter": true,
		"vibration": true,
		"tutorial_hints": true,
		"golden_outfit": false,
		"text_speed": 1.0,
	},
	"accessibility": {
		"subtitle_size": 1,  # 0 small, 1 medium, 2 large
		"high_contrast_prompts": false,
		"camera_shake": 1.0,  # 0..1 multiplier
		"reduced_flashing": false,
		"sprint_toggle": false,
		"extended_timers": false,
		"jump_assist": false,
		"navigation_hints": false,
	},
}

const PRESETS: Dictionary = {
	"low": {"shadow_quality": 1, "msaa": 0, "fxaa": true, "render_scale": 0.75, "ssao": false, "particle_quality": 0},
	"medium": {"shadow_quality": 2, "msaa": 0, "fxaa": true, "render_scale": 1.0, "ssao": false, "particle_quality": 1},
	"high": {"shadow_quality": 2, "msaa": 1, "fxaa": true, "render_scale": 1.0, "ssao": true, "particle_quality": 2},
	"ultra": {"shadow_quality": 3, "msaa": 2, "fxaa": true, "render_scale": 1.0, "ssao": true, "particle_quality": 2},
}

var _values: Dictionary = {}


func _ready() -> void:
	_values = DEFAULTS.duplicate(true)
	load_settings()
	# Apply after the tree is ready so the root window exists.
	call_deferred("apply_all")


func get_value(section: String, key: String) -> Variant:
	if _values.has(section) and (_values[section] as Dictionary).has(key):
		return _values[section][key]
	return DEFAULTS.get(section, {}).get(key)


func set_value(section: String, key: String, value: Variant, apply_now: bool = true) -> void:
	if not _values.has(section):
		_values[section] = {}
	_values[section][key] = value
	if apply_now:
		apply_all()


func get_float(section: String, key: String) -> float:
	return float(get_value(section, key))


func get_bool(section: String, key: String) -> bool:
	return bool(get_value(section, key))


func get_int(section: String, key: String) -> int:
	return int(get_value(section, key))


func apply_preset(preset: String) -> void:
	if not PRESETS.has(preset):
		return
	var p: Dictionary = PRESETS[preset]
	for key: String in p:
		_values["graphics"][key] = p[key]
	_values["graphics"]["preset"] = preset
	apply_all()


func reset_section(section: String) -> void:
	_values[section] = (DEFAULTS[section] as Dictionary).duplicate(true)
	apply_all()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	for section: String in DEFAULTS:
		for key: String in DEFAULTS[section]:
			if cfg.has_section_key(section, key):
				var v: Variant = cfg.get_value(section, key)
				# Type guard: ignore values of the wrong type (corrupt/old file).
				if typeof(v) == typeof(DEFAULTS[section][key]) or (typeof(v) in [TYPE_INT, TYPE_FLOAT] and typeof(DEFAULTS[section][key]) in [TYPE_INT, TYPE_FLOAT]):
					_values[section][key] = v


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for section: String in _values:
		for key: String in _values[section]:
			cfg.set_value(section, key, _values[section][key])
	var tmp: String = SETTINGS_PATH + ".tmp"
	if cfg.save(tmp) == OK:
		DirAccess.rename_absolute(tmp, SETTINGS_PATH)


func apply_all() -> void:
	_apply_graphics()
	_apply_audio()
	_apply_language()
	save_settings()
	if is_instance_valid(EventBus):
		EventBus.settings_applied.emit()


func _apply_language() -> void:
	TranslationServer.set_locale(str(get_value("gameplay", "language")))


func _apply_audio() -> void:
	var map: Dictionary = {"Master": "master", "Music": "music", "SFX": "sfx", "Dialogue": "dialogue", "Ambience": "ambience", "UI": "ui"}
	for bus_name: String in map:
		var idx: int = AudioServer.get_bus_index(bus_name)
		if idx >= 0:
			var lin: float = clampf(get_float("audio", map[bus_name]), 0.0, 1.0)
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(lin, 0.0001)))
			AudioServer.set_bus_mute(idx, lin <= 0.001)


func _apply_graphics() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var root: Window = get_tree().root
	var mode: String = str(get_value("graphics", "window_mode"))
	match mode:
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
			var screen_size: Vector2i = DisplayServer.screen_get_size()
			DisplayServer.window_set_size(screen_size)
			DisplayServer.window_set_position(DisplayServer.screen_get_position())
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			var res: Variant = get_value("graphics", "resolution")
			if res is Vector2i:
				DisplayServer.window_set_size(res)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_bool("graphics", "vsync") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = get_int("graphics", "fps_limit")
	var vp: Viewport = root
	var msaa_map: Array[Viewport.MSAA] = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X]
	vp.msaa_3d = msaa_map[clampi(get_int("graphics", "msaa"), 0, 2)]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if get_bool("graphics", "fxaa") else Viewport.SCREEN_SPACE_AA_DISABLED
	_apply_render_scale()
	if not vp.size_changed.is_connected(_apply_render_scale):
		vp.size_changed.connect(_apply_render_scale)
	var sq: int = get_int("graphics", "shadow_quality")
	var shadow_sizes: Array[int] = [512, 2048, 4096, 8192]
	RenderingServer.directional_shadow_atlas_set_size(shadow_sizes[clampi(sq, 0, 3)], true)
	vp.positional_shadow_atlas_size = shadow_sizes[clampi(sq, 0, 3)]


## Full-resolution rendering; retro style only adds outlines and low-poly models.
func _apply_render_scale() -> void:
	var vp: Viewport = get_tree().root
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = clampf(get_float("graphics", "render_scale"), 0.5, 1.0)


func retro_enabled() -> bool:
	return get_bool("graphics", "retro_style")


## Particle amount multiplier used by effect spawners.
func particle_scale() -> float:
	return [0.35, 0.65, 1.0][clampi(get_int("graphics", "particle_quality"), 0, 2)]


func shadows_enabled() -> bool:
	return get_int("graphics", "shadow_quality") > 0


func timer_multiplier() -> float:
	return 1.5 if get_bool("accessibility", "extended_timers") else 1.0
