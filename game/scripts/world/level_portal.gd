class_name LevelPortal
extends Area3D
## Hub portal / door to a level. Interact to enter; shows lock state.

@export var target_level: StringName = &"w1_l1"
@export var spawn_tag: String = ""

var _label: Label3D
var _swirl: MeshInstance3D
var _model: Node3D


func _ready() -> void:
	collision_layer = GameCharacter.LAYER_TRIGGERS
	collision_mask = 0
	add_to_group(&"interactable")
	add_to_group(&"level_portals")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.0, 3.0, 2.5)
	shape.shape = box
	shape.position.y = 1.5
	add_child(shape)
	_model = Props.instance("portal_ring")
	add_child(_model)
	_swirl = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.25
	disc.bottom_radius = 1.25
	disc.height = 0.05
	_swirl.mesh = disc
	_swirl.rotation_degrees.x = 90
	_swirl.position.y = 1.55
	var wc: Color = LevelCatalog.WORLD_INFO.get(LevelCatalog.info(target_level).get("world", &""), {}).get("color", Color("8e6cff"))
	_swirl.material_override = MaterialLibrary.energy(wc, Color.WHITE, 0.5, 0.8)
	add_child(_swirl)
	_label = Label3D.new()
	_label.position.y = 3.6
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font = UITheme.display_font(800)
	_label.font_size = 64
	_label.outline_size = 14
	_label.pixel_size = 0.006
	_label.no_depth_test = false
	add_child(_label)
	refresh()
	EventBus.settings_applied.connect(refresh)


func refresh() -> void:
	var unlocked: bool = ProgressionManager.is_level_unlocked(target_level)
	var info: Dictionary = LevelCatalog.info(target_level)
	var txt: String = tr(str(info.get("name", "")))
	if ProgressionManager.is_level_complete(target_level):
		txt += "  ✔"
	if not unlocked:
		txt = "🔒 " + txt
		if str(info.get("kind", "")) == "challenge":
			txt += "\n" + tr("UI_TICKETS_NEEDED") % int(info.get("tickets_needed", 0))
	_label.text = txt
	_label.modulate = Color.WHITE if unlocked else Color(0.7, 0.7, 0.75)
	_swirl.visible = unlocked


func _process(delta: float) -> void:
	_swirl.rotate_object_local(Vector3.UP, delta)


func can_interact(_c: GameCharacter) -> bool:
	return true


func get_prompt(_c: GameCharacter) -> String:
	return tr("PROMPT_ENTER") if ProgressionManager.is_level_unlocked(target_level) else tr("PROMPT_LOCKED")


func interact(c: GameCharacter) -> void:
	if not ProgressionManager.is_level_unlocked(target_level):
		AudioManager.play_ui("ui_error")
		DialogueManager.bark(c.character_id, "BARK_LOCKED_%s" % String(c.character_id).to_upper(), 2.0)
		return
	AudioManager.play_sfx("portal_enter")
	GameManager.autosave()
	GameManager.enter_level(target_level)
