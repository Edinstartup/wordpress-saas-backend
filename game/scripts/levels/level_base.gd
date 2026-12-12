class_name LevelBase
extends Node3D
## Root of every playable space. Builds environment + content (through a
## LevelKit in the overridable build()), spawns the party, camera and HUD,
## bakes navigation, handles hazards, checkpoints, knockouts and completion.

@export var level_id: StringName = &"w1_l1"
@export var theme_id: StringName = &"workshop"
@export var kill_y: float = -25.0
@export var intro_conversation: StringName = &""

var kit: LevelKit
var party: Party
var camera_rig: CameraRig
var hud: Node = null
var caki: GameCharacter
var defko: GameCharacter
var spawn_point: Vector3 = Vector3.ZERO
var spawn_facing: Vector3 = Vector3.FORWARD
var checkpoints: Dictionary = {}  # id -> Node3D
var nav_region: NavigationRegion3D
var environment: WorldEnvironment
var sun: DirectionalLight3D
var completed: bool = false
var build_ms: float = 0.0
var _completing: bool = false

const CAKI_SCENE: String = "res://scenes/characters/caki.tscn"
const DEFKO_SCENE: String = "res://scenes/characters/defko.tscn"
const HUD_SCENE: String = "res://scenes/ui/hud.tscn"


func _ready() -> void:
	var t0: int = Time.get_ticks_msec()
	add_to_group(&"level")
	var theme: Dictionary = WorldThemes.get_theme(theme_id)
	_build_environment(theme)
	kit = LevelKit.new(self, theme, level_id)
	nav_region = NavigationRegion3D.new()
	nav_region.name = "Navigation"
	add_child(nav_region)
	kit.geometry_root = nav_region
	build(kit)
	kit.finish()
	build_ms = float(Time.get_ticks_msec() - t0)
	_spawn_party()
	_bake_navigation()
	GameManager.register_level(self, level_id)
	if ResourceLoader.exists(HUD_SCENE):
		hud = (load(HUD_SCENE) as PackedScene).instantiate()
		add_child(hud)
	AudioManager.play_music(level_music(theme))
	AudioManager.play_ambience(str(theme.get("ambience", "")))
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	EventBus.checkpoint_activated.connect(_on_checkpoint)
	call_deferred("_start")


func _exit_tree() -> void:
	GameManager.unregister_level(self)


func level_music(theme: Dictionary) -> String:
	var kind: String = str(LevelCatalog.info(level_id).get("kind", "main"))
	if kind == "boss":
		return "boss_theme"
	return str(theme.get("music", "hub_festival"))


## Override in level scripts to construct geometry and gameplay content.
func build(_k: LevelKit) -> void:
	pass


## Override for level-specific start logic (cinematics, tutorials).
func on_level_started() -> void:
	pass


func _start() -> void:
	if not GameManager.test_mode and intro_conversation != &"" and not ProgressionManager.dialogue_seen(intro_conversation):
		await get_tree().create_timer(0.6).timeout
		await DialogueManager.play(intro_conversation, true)
	on_level_started()


# --- Environment -------------------------------------------------------------

func _build_environment(theme: Dictionary) -> void:
	environment = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky.sky_material = MaterialLibrary.sky_material(theme["sky_top"], theme["sky_horizon"], theme["sky_bottom"], float(theme.get("clouds", 0.4)), float(theme.get("stars", 0.0)))
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = theme["ambient"]
	env.ambient_light_energy = float(theme["ambient_energy"])
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_light_color = theme["fog_color"]
	env.fog_density = float(theme["fog_density"])
	env.fog_sky_affect = 0.25
	env.fog_aerial_perspective = 0.4
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.ssao_enabled = SettingsManager.get_bool("graphics", "ssao")
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	environment.environment = env
	add_child(environment)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = theme["sun_color"]
	sun.light_energy = float(theme["sun_energy"])
	sun.rotation_degrees = theme["sun_angle"]
	sun.shadow_enabled = SettingsManager.shadows_enabled()
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = 0.04
	add_child(sun)
	EventBus.settings_applied.connect(func() -> void:
		sun.shadow_enabled = SettingsManager.shadows_enabled()
		env.ssao_enabled = SettingsManager.get_bool("graphics", "ssao"))


# --- Party -------------------------------------------------------------------

func set_spawn(pos: Vector3, facing: Vector3 = Vector3.FORWARD) -> void:
	spawn_point = pos
	spawn_facing = facing.normalized()


func register_checkpoint(id: String, node: Node3D) -> void:
	checkpoints[id] = node


func _spawn_party() -> void:
	caki = (load(CAKI_SCENE) as PackedScene).instantiate() as GameCharacter
	defko = (load(DEFKO_SCENE) as PackedScene).instantiate() as GameCharacter
	add_child(caki)
	add_child(defko)
	var pos: Vector3 = spawn_point
	var face: Vector3 = spawn_facing
	var cp: String = GameManager.pending_checkpoint
	if cp != "" and checkpoints.has(cp):
		var node: Node3D = checkpoints[cp]
		pos = node.global_position + node.global_basis.z * 1.2
		face = node.global_basis.z
	pos = _safe_ground(pos)
	var side: Vector3 = face.cross(Vector3.UP).normalized()
	caki.teleport_to(pos + side * 0.8, face)
	defko.teleport_to(_safe_ground(pos - side * 0.9), face)
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.snap_behind(face)
	party = Party.new()
	party.name = "Party"
	add_child(party)
	var start_id: StringName = StringName(str(ProgressionManager.state.get("active_character", "caki")))
	party.setup([caki, defko] as Array[GameCharacter], camera_rig, start_id)


## Raycasts down to find valid floor so spawns never start inside geometry.
func _safe_ground(p: Vector3) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * 20.0, GameCharacter.LAYER_WORLD)
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return p
	return (hit["position"] as Vector3) + Vector3.UP * 0.05


func active_character() -> GameCharacter:
	return party.active if party != null else null


# --- Navigation ----------------------------------------------------------------

func _bake_navigation() -> void:
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.5
	nm.agent_height = 1.6
	nm.agent_max_climb = 0.4
	nm.agent_max_slope = 46.0
	nm.cell_size = 0.25
	nm.cell_height = 0.2
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = GameCharacter.LAYER_WORLD
	nm.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_region.navigation_mesh = nm
	# Map cell size must match the mesh.
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, 0.25)
	NavigationServer3D.map_set_cell_height(get_world_3d().navigation_map, 0.2)
	nav_region.bake_navigation_mesh(true)


# --- Physics checks ----------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if party == null:
		return
	for c: GameCharacter in party.characters:
		if c.global_position.y < kill_y and c.state != GameCharacter.State.KNOCKOUT:
			hazard_respawn(c, true)


## Short cartoon reaction then return to the latest safe position.
func hazard_respawn(c: GameCharacter, fell: bool) -> void:
	if c.state == GameCharacter.State.CINEMATIC:
		return
	EventBus.character_fell.emit(c)
	if c.is_player_controlled:
		GameManager.fall_penalty(c)
		DialogueManager.bark(c.character_id, "BARK_FALL_%s" % String(c.character_id).to_upper(), 1.8)
	AudioManager.play_sfx("respawn", -4.0)
	var target: Vector3 = c.last_safe_position
	if c.held_object != null:
		c.drop_held(false)
	c.teleport_to(target + Vector3.UP * 0.1, c.last_safe_facing)
	c.anim_event.emit(&"respawn")
	Effects.sparkle(c.center(), Color(1, 1, 1), 16)
	if not fell:
		c.stun(0.3)


func respawn_at_checkpoint() -> void:
	var pos: Vector3 = spawn_point
	var face: Vector3 = spawn_facing
	var cp: String = str(ProgressionManager.state.get("current_checkpoint", ""))
	if cp != "" and checkpoints.has(cp):
		var node: Node3D = checkpoints[cp]
		pos = node.global_position + node.global_basis.z * 1.2
		face = node.global_basis.z
	pos = _safe_ground(pos)
	var side: Vector3 = face.cross(Vector3.UP).normalized()
	for c: GameCharacter in party.characters:
		c.revive()
		var off: Vector3 = side * (0.8 if c == caki else -0.9)
		c.teleport_to(_safe_ground(pos + off), face)
		c.last_safe_position = c.global_position
		var ai: CompanionAI = party.ai_of(c)
		if ai != null:
			ai.command_follow()
	camera_rig.snap_behind(face)
	get_tree().call_group(&"resettable", "reset_encounter")
	EventBus.respawned.emit(true)


func _on_checkpoint(id: String) -> void:
	ProgressionManager.state["current_checkpoint"] = id
	GameManager.pending_checkpoint = id
	GameManager.autosave()


# --- Completion --------------------------------------------------------------------

func complete_level(return_spawn: String = "") -> void:
	if _completing:
		return
	_completing = true
	completed = true
	GameManager.complete_level()
	party.set_switch_lock(true, &"cinematic")
	for c: GameCharacter in party.characters:
		c.set_cinematic(true)
		c.anim_event.emit(&"victory" if c == party.active else &"celebrate")
	AudioManager.stop_music(0.3)
	AudioManager.play_sfx("level_complete_sting")
	AudioManager.play_music("victory_jingle", 0.2, false)
	Effects.confetti(party.active.center() + Vector3.UP, 60)
	var panel_path: String = "res://scenes/ui/level_complete.tscn"
	if ResourceLoader.exists(panel_path) and not GameManager.test_mode:
		var panel: Node = (load(panel_path) as PackedScene).instantiate()
		panel.set("level_id", level_id)
		add_child(panel)
		await panel.tree_exited
	else:
		await get_tree().create_timer(0.5).timeout
	after_completion(return_spawn)


## Override for post-level story beats (bosses restore cores, etc.).
func after_completion(return_spawn: String) -> void:
	var info: Dictionary = LevelCatalog.info(level_id)
	var tag: String = return_spawn if return_spawn != "" else "portal_" + str(info.get("world", ""))
	GameManager.return_to_hub(tag)
