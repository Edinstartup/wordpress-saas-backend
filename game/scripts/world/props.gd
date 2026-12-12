class_name Props
extends RefCounted
## Loads and caches prop / creature models (GLB from Blender) and converts
## them to the toon material set. Missing props return a small marked proxy
## so a missing file never breaks a level.

const DIRS: Array[String] = [
	"res://assets/environments/props/",
	"res://assets/environments/enemies/",
	"res://assets/environments/bosses/",
	"res://assets/environments/npcs/",
]

static var _scenes: Dictionary = {}
static var missing: PackedStringArray = []


static func path_of(prop_name: String) -> String:
	for d: String in DIRS:
		var p: String = d + prop_name + ".glb"
		if ResourceLoader.exists(p):
			return p
	return ""


static func exists(prop_name: String) -> bool:
	return path_of(prop_name) != ""


static func instance(prop_name: String, outline: float = 0.0) -> Node3D:
	if not _scenes.has(prop_name):
		var p: String = path_of(prop_name)
		_scenes[prop_name] = load(p) as PackedScene if p != "" else null
	var packed: PackedScene = _scenes[prop_name]
	if packed == null:
		if not missing.has(prop_name):
			missing.append(prop_name)
		var mi := MeshInstance3D.new()
		mi.mesh = MeshFactory.rounded_box(Vector3(0.6, 0.6, 0.6), 0.15)
		mi.material_override = MaterialLibrary.toon(Color("ff00ff"))
		mi.position.y = 0.3
		var holder := Node3D.new()
		holder.name = "MissingProp_" + prop_name
		holder.add_child(mi)
		return holder
	var n: Node3D = packed.instantiate() as Node3D
	MaterialLibrary.toonify(n, outline)
	return n


## Finds a named part (e.g. "Head", "WheelFL") inside a model instance.
static func part(root: Node, part_name: String) -> Node3D:
	if root.name == part_name and root is Node3D:
		return root as Node3D
	var found: Array[Node] = root.find_children(part_name, "Node3D", true, false)
	if not found.is_empty():
		return found[0] as Node3D
	# glTF import may suffix names; fall back to prefix match.
	for n: Node in root.find_children("*", "Node3D", true, false):
		if String(n.name).begins_with(part_name):
			return n as Node3D
	return null
