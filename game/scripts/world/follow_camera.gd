extends Node3D
## Keeps ambient particle volumes centred on the active camera.

func _process(_delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		global_position = cam.global_position
