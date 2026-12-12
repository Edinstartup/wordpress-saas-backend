class_name WorldPortal
extends Area3D
## Hub portal into a world. Interacting opens the world map focused on this
## world, where the player picks a level (level selection) and travels.

@export var world: StringName = &"workshop"
var _label: Label3D
var _swirl: MeshInstance3D


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	add_to_group(&"interactable")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 3.5, 3.5)
	shape.shape = box
	shape.position.y = 1.7
	add_child(shape)
	var ring: Node3D = Props.instance("portal_ring")
	ring.scale = Vector3(1.3, 1.3, 1.3)
	add_child(ring)
	_swirl = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.6
	disc.bottom_radius = 1.6
	disc.height = 0.05
	disc.radial_segments = 32
	_swirl.mesh = disc
	_swirl.rotation_degrees.x = 90
	_swirl.position.y = 2.0
	var wc: Color = LevelCatalog.WORLD_INFO[world]["color"]
	_swirl.material_override = MaterialLibrary.energy(wc, Color.WHITE, 0.6, 0.85)
	add_child(_swirl)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 2, 1)
	light.light_color = wc
	light.light_energy = 1.5
	light.omni_range = 6.0
	add_child(light)
	_label = Label3D.new()
	_label.position.y = 4.6
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font = UITheme.display_font(800)
	_label.font_size = 72
	_label.outline_size = 16
	_label.pixel_size = 0.006
	add_child(_label)
	var unlocked: bool = ProgressionManager.is_world_unlocked(world)
	var done: int = 0
	for id: StringName in LevelCatalog.levels_in_world(world):
		if ProgressionManager.is_level_complete(id):
			done += 1
	_label.text = ("" if unlocked else "🔒 ") + tr(LevelCatalog.WORLD_INFO[world]["name"]) + ("  ◆" if ProgressionManager.has_core(world) else "") + "\n%d/5" % done
	_label.modulate = Color.WHITE if unlocked else Color(0.6, 0.6, 0.65)
	_swirl.visible = unlocked


func _process(delta: float) -> void:
	_swirl.rotate_object_local(Vector3.UP, delta)


func can_interact(_c: GameCharacter) -> bool:
	return true


func get_prompt(_c: GameCharacter) -> String:
	return tr("PROMPT_ENTER") if ProgressionManager.is_world_unlocked(world) else tr("PROMPT_LOCKED")


func interact(c: GameCharacter) -> void:
	if not ProgressionManager.is_world_unlocked(world):
		AudioManager.play_ui("ui_error")
		DialogueManager.bark(c.character_id, "BARK_LOCKED_%s" % String(c.character_id).to_upper(), 2.0)
		return
	AudioManager.play_sfx("portal_enter")
	# Fast path: go straight into the first incomplete unlocked level.
	var target: StringName = &""
	for id: StringName in LevelCatalog.levels_in_world(world):
		if ProgressionManager.is_level_unlocked(id) and not ProgressionManager.is_level_complete(id) and LevelCatalog.info(id)["kind"] != "challenge":
			target = id
			break
	var m: Node = (load("res://scenes/ui/world_map.tscn") as PackedScene).instantiate()
	m.set("preselect", target if target != &"" else LevelCatalog.levels_in_world(world)[0])
	get_tree().root.add_child(m)
	get_tree().paused = true
	m.tree_exited.connect(func() -> void:
		if is_inside_tree():
			get_tree().paused = false)
