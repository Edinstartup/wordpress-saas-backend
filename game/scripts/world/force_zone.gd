class_name ForceZone
extends Area3D
## Wind currents, updrafts and gravity anomalies. Applies a velocity push
## and/or a gravity scale to heroes and loose objects inside.

@export var size: Vector3 = Vector3(3, 6, 3)
@export var push: Vector3 = Vector3(0, 9, 0)  ## world-space velocity added each tick
@export var gravity_scale: float = 1.0
@export var powered: bool = true
@export var color: Color = Color(0.85, 0.95, 1.0, 0.5)

var _inside: Array[Node3D] = []
var _particles: CPUParticles3D


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = GameCharacter.LAYER_CHARACTERS | GameCharacter.LAYER_MOVABLES
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position.y = size.y * 0.5
	add_child(shape)
	body_entered.connect(func(b: Node3D) -> void: _inside.append(b))
	body_exited.connect(func(b: Node3D) -> void:
		_inside.erase(b)
		if b is GameCharacter:
			(b as GameCharacter).gravity_scale = 1.0)
	if DisplayServer.get_name() != "headless":
		_particles = CPUParticles3D.new()
		_particles.amount = int(30 * SettingsManager.particle_scale())
		_particles.lifetime = 1.4
		_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_particles.emission_box_extents = size * Vector3(0.5, 0.05, 0.5)
		var dir: Vector3 = push.normalized() if push.length() > 0.1 else Vector3.UP
		_particles.direction = dir
		_particles.spread = 6.0
		_particles.gravity = Vector3.ZERO
		_particles.initial_velocity_min = clampf(push.length(), 2.0, 12.0) * 0.6
		_particles.initial_velocity_max = clampf(push.length(), 2.0, 12.0)
		var q := QuadMesh.new()
		q.size = Vector2(0.06, 0.6)
		_particles.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = color
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		_particles.material_override = m
		add_child(_particles)
		_particles.emitting = powered


func set_powered(on: bool) -> void:
	powered = on
	if _particles != null:
		_particles.emitting = on
	if not on:
		for b: Node3D in _inside:
			if b is GameCharacter:
				(b as GameCharacter).gravity_scale = 1.0


func _physics_process(delta: float) -> void:
	if not powered:
		return
	for b: Node3D in _inside:
		if not is_instance_valid(b):
			continue
		if b is GameCharacter:
			var c := b as GameCharacter
			c.gravity_scale = gravity_scale
			if push.y > 0.0:
				# Updraft: accelerate upward toward a cap instead of stacking.
				c.velocity.y = move_toward(c.velocity.y, push.y, (push.y * 3.0 + c.config.gravity) * delta)
				c.floor_snap_length = 0.0
				c.external_velocity += Vector3(push.x, 0, push.z)
			else:
				c.external_velocity += push
		elif b is RigidBody3D and not (b as RigidBody3D).freeze:
			(b as RigidBody3D).apply_central_force(push * (b as RigidBody3D).mass * 2.0)
