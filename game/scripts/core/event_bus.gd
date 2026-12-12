extends Node
## Global signal hub. Systems communicate through these signals instead of
## holding direct references to each other. Contains no mutable state.

# Characters / party
signal active_character_changed(character: Node)
signal switch_denied(reason: StringName)
signal companion_state_changed(state_name: StringName)
signal character_damaged(character: Node, amount: int)
signal character_fell(character: Node)
signal character_landed_hard(character: Node)
signal ability_used(character_id: StringName, ability_id: StringName)

# Health / life
signal health_changed(current: int, maximum: int)
signal team_knocked_out()
signal respawned(at_checkpoint: bool)

# Collectibles / progression
signal collectible_collected(kind: StringName, collectible_id: String, position: Vector3)
signal checkpoint_activated(checkpoint_id: String)
signal level_completed(level_id: StringName)
signal core_restored(world_id: StringName)
signal hub_state_changed()

# Puzzles / world
signal puzzle_solved(puzzle_id: String)
signal puzzle_reset(puzzle_id: String)
signal interaction_prompt(text: String, visible: bool)
signal tutorial_hint(text: String, duration: float)
signal camera_shake(strength: float, duration: float)
signal camera_zone_entered(zone: Node)
signal camera_zone_exited(zone: Node)

# Bosses
signal boss_started(boss_name_key: String, max_health: int)
signal boss_health_changed(current: int, maximum: int)
signal boss_phase_changed(phase: int)
signal boss_defeated(boss_id: StringName)

# Dialogue / cinematics
signal dialogue_started()
signal dialogue_finished()
signal cinematic_started()
signal cinematic_finished()

# Misc
signal settings_applied()
signal input_device_changed(device: StringName)
signal pause_requested()
