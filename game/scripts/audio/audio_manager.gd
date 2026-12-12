extends Node
## Audio buses, music crossfading, ambience, pooled 2D/3D sound effects with
## pitch variation. Missing files are tolerated (logged once) so audio never
## blocks gameplay.

const MUSIC_DIR: String = "res://assets/audio/music/"
const SFX_DIR: String = "res://assets/audio/sfx/"
const AMB_DIR: String = "res://assets/audio/ambience/"
const VOICE_DIR: String = "res://assets/audio/voice/"
const BUSES: Array[String] = ["Music", "SFX", "Dialogue", "Ambience", "UI"]
const POOL_2D: int = 12
const POOL_3D: int = 24

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_active: AudioStreamPlayer
var _current_music: String = ""
var _ambience: AudioStreamPlayer
var _current_ambience: String = ""
var _pool_2d: Array[AudioStreamPlayer] = []
var _pool_ui: Array[AudioStreamPlayer] = []
var _pool_3d: Array[AudioStreamPlayer3D] = []
var _next_2d: int = 0
var _next_ui: int = 0
var _next_3d: int = 0
var _cache: Dictionary = {}  # path -> AudioStream or null
var _variants: Dictionary = {}  # name -> Array[String] paths
var _warned: Dictionary = {}
var _music_tween: Tween
var _pause_filter: AudioEffectLowPassFilter
var missing_requests: PackedStringArray = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_music_a = _make_player("Music", true)
	_music_b = _make_player("Music", true)
	_music_active = _music_a
	_ambience = _make_player("Ambience", false)
	for i: int in POOL_2D:
		_pool_2d.append(_make_player("SFX", false))
	for i: int in 6:
		_pool_ui.append(_make_player("UI", true))
	for i: int in POOL_3D:
		var p := AudioStreamPlayer3D.new()
		p.bus = &"SFX"
		p.unit_size = 6.0
		p.max_distance = 45.0
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		p.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(p)
		_pool_3d.append(p)


func _setup_buses() -> void:
	for bus_name: String in BUSES:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, &"Master")
	var music_idx: int = AudioServer.get_bus_index("Music")
	_pause_filter = AudioEffectLowPassFilter.new()
	_pause_filter.cutoff_hz = 900.0
	AudioServer.add_bus_effect(music_idx, _pause_filter)
	AudioServer.set_bus_effect_enabled(music_idx, 0, false)
	# Gentle limiter on master to avoid clipping when many sounds overlap.
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, limiter)
	# Light reverb send for SFX gives space to the world.
	var sfx_idx: int = AudioServer.get_bus_index("SFX")
	var rev := AudioEffectReverb.new()
	rev.wet = 0.08
	rev.room_size = 0.5
	AudioServer.add_bus_effect(sfx_idx, rev)


func _make_player(bus: String, always: bool) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = StringName(bus)
	p.process_mode = Node.PROCESS_MODE_ALWAYS if always else Node.PROCESS_MODE_PAUSABLE
	add_child(p)
	return p


func set_paused_audio(paused: bool) -> void:
	var idx: int = AudioServer.get_bus_index("Music")
	AudioServer.set_bus_effect_enabled(idx, 0, paused)


func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	_cache[path] = stream
	return stream


func _resolve_sfx(sfx_name: String) -> AudioStream:
	if not _variants.has(sfx_name):
		var list: Array[String] = []
		for dir: String in [SFX_DIR, VOICE_DIR]:
			var base: String = dir + sfx_name + ".wav"
			if ResourceLoader.exists(base):
				list.append(base)
			for i: int in range(1, 6):
				var v: String = dir + "%s_%d.wav" % [sfx_name, i]
				if ResourceLoader.exists(v):
					list.append(v)
		_variants[sfx_name] = list
		if list.is_empty() and not _warned.has(sfx_name):
			_warned[sfx_name] = true
			missing_requests.append(sfx_name)
	var paths: Array = _variants[sfx_name]
	if paths.is_empty():
		return null
	return _load(paths[randi() % paths.size()])


## Plays a non-positional sound effect.
func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch_var: float = 0.06, pitch: float = 1.0) -> void:
	var s: AudioStream = _resolve_sfx(sfx_name)
	if s == null:
		return
	var p: AudioStreamPlayer = _pool_2d[_next_2d]
	_next_2d = (_next_2d + 1) % _pool_2d.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


## Plays a positional sound effect at a world position.
func play_sfx_3d(sfx_name: String, pos: Vector3, volume_db: float = 0.0, pitch_var: float = 0.08, pitch: float = 1.0) -> void:
	var s: AudioStream = _resolve_sfx(sfx_name)
	if s == null:
		return
	var p: AudioStreamPlayer3D = _pool_3d[_next_3d]
	_next_3d = (_next_3d + 1) % _pool_3d.size()
	p.stream = s
	p.global_position = pos
	p.volume_db = volume_db
	p.pitch_scale = pitch * randf_range(1.0 - pitch_var, 1.0 + pitch_var)
	p.play()


func play_ui(sfx_name: String, volume_db: float = 0.0) -> void:
	var s: AudioStream = _resolve_sfx(sfx_name)
	if s == null:
		return
	var p: AudioStreamPlayer = _pool_ui[_next_ui]
	_next_ui = (_next_ui + 1) % _pool_ui.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.97, 1.03)
	p.play()


func play_voice(voice_name: String, volume_db: float = 0.0) -> void:
	var s: AudioStream = _resolve_sfx(voice_name)
	if s == null:
		return
	var p: AudioStreamPlayer = _pool_ui[_next_ui]
	_next_ui = (_next_ui + 1) % _pool_ui.size()
	p.bus = &"Dialogue"
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()
	p.finished.connect(func() -> void: p.bus = &"UI", CONNECT_ONE_SHOT)


## Crossfades to a music track by name (file stem in assets/audio/music).
func play_music(track: String, fade: float = 1.2, loop: bool = true) -> void:
	if track == _current_music and _music_active.playing:
		return
	_current_music = track
	var stream: AudioStream = _load(MUSIC_DIR + track + ".ogg")
	if stream == null:
		if not _warned.has(track):
			_warned[track] = true
			missing_requests.append(track)
		stop_music(fade)
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop
	var old: AudioStreamPlayer = _music_active
	var new_p: AudioStreamPlayer = _music_b if _music_active == _music_a else _music_a
	_music_active = new_p
	new_p.stream = stream
	new_p.volume_db = -40.0
	new_p.play()
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(new_p, "volume_db", 0.0, fade)
	if old.playing:
		_music_tween.tween_property(old, "volume_db", -40.0, fade)
		_music_tween.chain().tween_callback(old.stop)


func stop_music(fade: float = 1.0) -> void:
	_current_music = ""
	if _music_tween:
		_music_tween.kill()
	_music_tween = create_tween().set_parallel(true)
	for p: AudioStreamPlayer in [_music_a, _music_b]:
		if p.playing:
			_music_tween.tween_property(p, "volume_db", -40.0, fade)
	_music_tween.chain().tween_callback(func() -> void:
		_music_a.stop()
		_music_b.stop())


func current_music() -> String:
	return _current_music


func play_ambience(amb_name: String) -> void:
	if amb_name == _current_ambience:
		return
	_current_ambience = amb_name
	var stream: AudioStream = _load(AMB_DIR + amb_name + ".ogg")
	if stream == null:
		_ambience.stop()
		return
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_ambience.stream = stream
	_ambience.volume_db = -6.0
	_ambience.play()


func stop_ambience() -> void:
	_current_ambience = ""
	_ambience.stop()
