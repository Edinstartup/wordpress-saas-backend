class_name TestLevel
extends LevelBase
## Level shell used by gameplay tests; content comes from a layout Callable.

var layout: Callable


func build(k: LevelKit) -> void:
	if layout.is_valid():
		layout.call(k)
	else:
		k.spawn(Vector3(0, 0, 0))
		k.slab(Vector3.ZERO, Vector2(40, 40), 2.0)
