class_name Collectible
extends Area3D
## Imagination Sparks, Golden Tickets, Dimensional Cores and heart pickups.
## Each persistent collectible has a unique deterministic id.

@export var kind: StringName = &"spark"  # spark | ticket | core | heart
@export var collectible_id: String = ""
@export var core_world: StringName = &""

var _visual: Node3D
var _t: float = 0.0
var _base_y: float = 0.0
var _magnet_target: GameCharacter = null
var _collected: bool = false
var ghost: bool = false

static var _combo: int = 0
static var _combo_time: int = 0


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_PICKUPS
	collision_mask = GameCharacter.LAYER_CHARACTERS
	monitorable = true
	add_to_group(&"collectibles")
	add_to_group(StringName("collectible_" + String(kind)))
	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.6 if kind == &"spark" else 0.9
	shape.shape = sph
	add_child(shape)
	_build_visual()
	_base_y = position.y
	_t = randf() * TAU
	if kind != &"heart" and collectible_id != "" and ProgressionManager.is_collected(collectible_id):
		if kind == &"spark":
			queue_free()
			return
		ghost = true
		_set_ghost()
	body_entered.connect(_on_body_entered)


func _build_visual() -> void:
	var prop_name: String = {&"spark": "spark", &"ticket": "golden_ticket", &"core": "dimensional_core", &"heart": "heart_pickup"}.get(kind, "spark")
	if Props.exists(prop_name):
		_visual = Props.instance(prop_name)
	else:
		_visual = Node3D.new()
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.2
		s.height = 0.4
		mi.mesh = s
		_visual.add_child(mi)
	var mat: Material = null
	match kind:
		&"spark": mat = MaterialLibrary.collectible(Color("ffe27a"), Color("ffb020"), 1.2)
		&"ticket": mat = MaterialLibrary.collectible(Color("ffd35c"), Color("ffcf40"), 1.6)
		&"core": mat = MaterialLibrary.collectible(Color("bfa8ff"), Color("8e6cff"), 2.2)
		&"heart": mat = MaterialLibrary.collectible(Color("ff5a6e"), Color("ff2a4a"), 1.2)
	for mi: Node in _visual.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if kind == &"spark" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var sc: float = {&"spark": 1.0, &"ticket": 1.3, &"core": 1.6, &"heart": 1.3}.get(kind, 1.0)
	_visual.scale = Vector3.ONE * sc
	add_child(_visual)
	if kind in [&"ticket", &"core"]:
		var light := OmniLight3D.new()
		light.light_color = Color("ffd35c") if kind == &"ticket" else Color("a88cff")
		light.omni_range = 4.0
		light.light_energy = 1.2
		light.shadow_enabled = false
		add_child(light)


func _set_ghost() -> void:
	for mi: Node in _visual.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.7, 0.8, 1.0, 0.3)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		(mi as MeshInstance3D).material_override = m


func _process(delta: float) -> void:
	if _collected:
		return
	_t += delta
	var spin: float = 2.0 if kind == &"spark" else 1.2
	_visual.rotation.y += spin * delta
	if _magnet_target == null:
		_visual.position.y = sin(_t * 2.5) * 0.12
	else:
		var to: Vector3 = _magnet_target.center() - global_position
		global_position += to.normalized() * minf(to.length(), (12.0 + 1.0 / maxf(to.length(), 0.1)) * delta)
		if to.length() < 0.35:
			_collect(_magnet_target)


func _physics_process(_delta: float) -> void:
	if kind != &"spark" or _collected or _magnet_target != null:
		return
	# Magnet: sparks drift to a nearby character.
	for c: Node in get_tree().get_nodes_in_group(&"characters"):
		var gc := c as GameCharacter
		if gc.center().distance_to(global_position) < 2.2:
			_magnet_target = gc
			break


func _on_body_entered(body: Node) -> void:
	if body is GameCharacter:
		_collect(body as GameCharacter)


func _collect(by: GameCharacter) -> void:
	if _collected:
		return
	_collected = true
	set_deferred("monitoring", false)
	var pos: Vector3 = global_position
	match kind:
		&"heart":
			if GameManager.health >= GameManager.max_health:
				_collected = false
				set_deferred("monitoring", true)
				return
			GameManager.heal(1)
			AudioManager.play_sfx_3d("heart_collect", pos)
			Effects.sparkle(pos, Color("ff5a6e"), 14)
		&"spark":
			var now: int = Time.get_ticks_msec()
			_combo = _combo + 1 if now - _combo_time < 600 else 0
			_combo_time = now
			if not ghost:
				ProgressionManager.collect(kind, collectible_id)
			AudioManager.play_sfx("spark_collect", -6.0, 0.0, 1.0 + minf(_combo, 12) * 0.06)
			Effects.sparkle(pos, Color("ffe27a"), 8)
		&"ticket":
			if not ghost:
				ProgressionManager.collect(kind, collectible_id)
				GameManager.autosave()
			AudioManager.play_sfx("ticket_collect")
			Effects.confetti(pos, 30)
			by.anim_event.emit(&"celebrate")
			DialogueManager.bark(by.character_id, "BARK_TICKET_FOUND_%s" % String(by.character_id).to_upper(), 2.0)
		&"core":
			if not ghost:
				ProgressionManager.collect(kind, collectible_id)
			AudioManager.play_sfx("core_collect")
			Effects.confetti(pos, 60)
			Effects.shockwave(pos, 5.0, Color(0.7, 0.6, 1.0, 0.8))
	EventBus.collectible_collected.emit(kind, collectible_id, pos)
	var t: Tween = create_tween()
	t.tween_property(_visual, "scale", _visual.scale * 1.6, 0.08)
	t.tween_property(_visual, "scale", Vector3.ZERO, 0.12)
	t.tween_callback(queue_free)
