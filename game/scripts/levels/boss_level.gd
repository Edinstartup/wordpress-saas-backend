class_name BossLevel
extends LevelBase
## Base for boss arenas: intro conversation → fight (with checkpoint-safe
## retries) → outro → the dimensional core appears → collecting it restores
## the core in town and returns to the hub.

@export var boss_id: StringName = &"gardening_machine"
@export var outro_conversation: StringName = &""
@export var arena_radius: float = 14.0

var boss: Boss
var _core_spawn: Vector3 = Vector3.ZERO
var _fight_started: bool = false


## Subclasses call this from build() once the arena exists.
func place_boss(k: LevelKit, pos: Vector3, rot_y: float = 180.0) -> Boss:
	boss = Boss.new()
	boss.boss_id = boss_id
	boss.arena_radius = arena_radius
	boss.arena_center = Vector3(0, pos.y, 0)
	boss.position = pos
	boss.rotation.y = deg_to_rad(rot_y)
	k.gameplay_root.add_child(boss)
	boss.defeated.connect(_on_boss_defeated)
	_core_spawn = Vector3(0, pos.y, 0)
	return boss


## Respawning ammo (light liftables usable by both heroes).
func ammo(k: LevelKit, pos: Vector3, prop: String = "liftable_crate", color: Color = Color(0, 0, 0, 0)) -> Liftable:
	var l: Liftable = k.liftable(pos, 0, color, &"ammo", prop)
	l.explosive = true
	l.box_size = Vector3(0.7, 0.7, 0.7)
	var pad := MeshInstance3D.new()
	pad.mesh = MeshFactory.rounded_cylinder(0.8, 0.12, 0.05)
	pad.material_override = MaterialLibrary.toon(Color("ffd35c"), 0.5)
	pad.position = pos
	k.decor_root.add_child(pad)
	return l


func on_level_started() -> void:
	if ProgressionManager.is_boss_defeated(boss_id) and GameManager.test_mode == false:
		# Replay: fight again for fun, core already restored.
		pass
	await get_tree().create_timer(0.4).timeout
	if not GameManager.test_mode:
		var cine := CinematicPlayer.new()
		add_child(cine)
		var bp: Vector3 = boss.global_position
		cine.play([
			{"cut": [bp + Vector3(0, 3, 14), bp + Vector3(0, 3, 0)]},
			{"cam": [bp + Vector3(5, 4.5, 9), bp + Vector3(0, 3.5, 0)], "t": 2.0},
			{"sfx": "boss_roar"},
			{"shake": [0.6, 0.8]},
			{"say": intro_conversation},
		])
		await cine.finished
		cine.queue_free()
	start_fight()


func start_fight() -> void:
	if _fight_started:
		return
	_fight_started = true
	camera_rig.frame_target = boss
	boss.start()


func reset_encounter() -> void:
	pass


func respawn_at_checkpoint() -> void:
	super.respawn_at_checkpoint()


func _on_boss_defeated() -> void:
	ProgressionManager.mark_boss_defeated(boss_id)
	camera_rig.frame_target = null
	party.set_switch_lock(false)
	await get_tree().create_timer(1.0).timeout
	if outro_conversation != &"" and not GameManager.test_mode:
		await DialogueManager.play(outro_conversation)
	var world: StringName = LevelCatalog.info(level_id).get("world", &"")
	var c: Collectible = kit.core(_core_spawn, world)
	c.tree_exited.connect(_on_core_collected.bind(world))
	EventBus.tutorial_hint.emit(tr("UI_CORE_RESTORED"), 3.0)


func _on_core_collected(world: StringName) -> void:
	if not is_inside_tree():
		return
	ProgressionManager.restore_core(world)
	complete_level("portal_" + String(world))


func after_completion(return_spawn: String) -> void:
	ProgressionManager.set_flag(StringName("core_scene_pending_%d" % LevelCatalog.world_index(LevelCatalog.info(level_id).get("world", &""))))
	GameManager.return_to_hub(return_spawn)
