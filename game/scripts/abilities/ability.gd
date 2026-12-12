class_name Ability
extends Node
## Base class for character abilities. An ability can trigger from the
## character's intent, take over movement while active (State.ABILITY),
## react to landings and provide an air-jump. Unlocks come from progression.

@export var ability_id: StringName = &""
## Progression unlock key; empty = always available.
@export var unlock_id: StringName = &""
@export var cooldown: float = 0.0

var character: GameCharacter
var cooldown_left: float = 0.0
var active: bool = false


func setup(c: GameCharacter) -> void:
	character = c


func is_unlocked() -> bool:
	return unlock_id == &"" or ProgressionManager.has_ability(unlock_id) or GameManager.test_mode


func tick(delta: float) -> void:
	cooldown_left = maxf(cooldown_left - delta, 0.0)


func ready_to_use() -> bool:
	return cooldown_left <= 0.0 and is_unlocked()


## Called in NORMAL state each tick. Return true when the ability consumed the input.
func try_trigger(_intent: CharacterIntent) -> bool:
	return false


## Called when jump is pressed in the air without coyote time.
func try_air_jump() -> bool:
	return false


## Called every tick while this ability is the active one. Return false to end it.
func physics_active(_delta: float) -> bool:
	return false


func on_landed(_impact: float) -> void:
	pass


func on_end() -> void:
	active = false


func cancel() -> void:
	active = false


func start() -> void:
	active = true
	cooldown_left = cooldown
	character.begin_ability(self)
	EventBus.ability_used.emit(character.character_id, ability_id)


## Short HUD text describing what the ability does right now (bottom-right panel).
func hud_hint() -> String:
	return ""


func physics_space() -> PhysicsDirectSpaceState3D:
	return character.get_world_3d().direct_space_state
