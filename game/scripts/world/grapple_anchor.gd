class_name GrappleAnchor
extends Node3D
## Designated grapple point for Ćaki. Highlights when targetable.

var _model: Node3D
var _ring: MeshInstance3D
var _hl: bool = false


func _ready() -> void:
	add_to_group(&"grapple_anchor")
	_model = Props.instance("grapple_anchor")
	_model.position.y = -0.4
	add_child(_model)
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.55
	t.outer_radius = 0.68
	_ring.mesh = t
	_ring.material_override = MaterialLibrary.toon(Color(1.0, 0.85, 0.3), 2.0)
	_ring.visible = false
	add_child(_ring)


func set_highlight(on: bool) -> void:
	_hl = on
	_ring.visible = on


func on_grappled(_c: Node) -> void:
	Effects.sparkle(global_position, Color(1, 0.8, 0.4), 10)


func _process(delta: float) -> void:
	if _hl:
		_ring.rotation.y += delta * 3.0
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			_ring.look_at(cam.global_position, Vector3.UP)
			_ring.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		var s: float = 1.0 + sin(Time.get_ticks_msec() / 120.0) * 0.1
		_ring.scale = Vector3(s, s, s)
