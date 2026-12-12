class_name LaunchPad
extends Node3D
## Companion-launch spot: Defko stands here and tosses Ćaki to `target`.
## Also an assist point so the companion can be sent here.

@export var target: Vector3 = Vector3(0, 6, 8)  ## relative to pad
var assist_interacts: bool = false
var _arrow: MeshInstance3D


func _ready() -> void:
	add_to_group(&"launch_pad")
	add_to_group(&"assist_point")
	var model: Node3D = Props.instance("launch_pad")
	add_child(model)
	# Dotted arc preview toward the target.
	var tp: Vector3 = target
	for i: int in range(1, 9):
		var t: float = float(i) / 9.0
		var p: Vector3 = Vector3(tp.x * t, tp.y * t + sin(t * PI) * 2.0, tp.z * t)
		var dot := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.09
		s.height = 0.18
		dot.mesh = s
		dot.material_override = MaterialLibrary.toon(Color(1.0, 0.85, 0.35, 0.8), 1.5)
		dot.position = p + Vector3.UP * 0.3
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dot)
	var marker := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.6
	tor.outer_radius = 0.8
	marker.mesh = tor
	marker.material_override = MaterialLibrary.toon(Color(1.0, 0.8, 0.3), 1.2)
	marker.position = tp + Vector3.UP * 0.1
	add_child(marker)


func target_position() -> Vector3:
	return global_transform * target


func assist_position() -> Vector3:
	return global_position


func can_assist(c: GameCharacter) -> bool:
	return c.has_ability_node(&"companion_launch")
