extends Node
## Owns the persistent campaign state for the active save slot: collectibles,
## completed levels, cores, abilities, story/dialogue flags, hub stage and
## statistics. Exposes queries used by UI, levels and validation.

signal state_loaded()

var slot: int = -1
var state: Dictionary = {}
var _session_start_msec: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	state = new_state()


func new_state() -> Dictionary:
	var abilities: Array = []
	for a: StringName in LevelCatalog.STARTING_ABILITIES:
		abilities.append(String(a))
	return {
		"version": SaveManager.SAVE_VERSION,
		"playtime": 0.0,
		"current_world": "",
		"current_level": "hub",
		"current_checkpoint": "",
		"active_character": "caki",
		"health": 5,
		"collected": {},
		"solved_puzzles": {},
		"completed_levels": {},
		"defeated_bosses": {},
		"unlocked_abilities": abilities,
		"cores": {},
		"hub_stage": 0,
		"story_flags": {},
		"dialogue_flags": {},
		"game_completed": false,
		"completion": 0.0,
		"stats": {"deaths": 0, "switches": 0, "jumps": 0},
	}


func has_game() -> bool:
	return slot >= 0


func start_new_game(new_slot: int) -> void:
	slot = new_slot
	state = new_state()
	_session_start_msec = Time.get_ticks_msec()
	save_game()
	state_loaded.emit()


func load_game(from_slot: int) -> bool:
	var d: Dictionary = SaveManager.load_slot(from_slot)
	if d.is_empty():
		return false
	slot = from_slot
	var fresh: Dictionary = new_state()
	# Merge with defaults so missing keys never crash older saves.
	for k: String in fresh:
		if not d.has(k):
			d[k] = fresh[k]
	state = d
	_session_start_msec = Time.get_ticks_msec()
	state_loaded.emit()
	return true


func save_game() -> bool:
	if slot < 0:
		return false
	_accumulate_playtime()
	state["completion"] = completion_percent()
	return SaveManager.save_slot(slot, state)


func _accumulate_playtime() -> void:
	var now: int = Time.get_ticks_msec()
	if _session_start_msec > 0:
		state["playtime"] = float(state.get("playtime", 0.0)) + float(now - _session_start_msec) / 1000.0
	_session_start_msec = now


func playtime() -> float:
	return float(state.get("playtime", 0.0)) + float(Time.get_ticks_msec() - _session_start_msec) / 1000.0


# --- Collectibles ---------------------------------------------------------

func is_collected(id: String) -> bool:
	return (state["collected"] as Dictionary).has(id)


## Returns false if it was already collected (duplicate prevention).
func collect(kind: StringName, id: String) -> bool:
	if is_collected(id):
		return false
	state["collected"][id] = String(kind)
	return true


func count_collected(kind: StringName, level_id: StringName = &"") -> int:
	var n: int = 0
	var prefix: String = String(level_id) + ":"
	for id: String in state["collected"]:
		if state["collected"][id] == String(kind) and (level_id == &"" or id.begins_with(prefix)):
			n += 1
	return n


func count_in_world(kind: StringName, world: StringName) -> int:
	var n: int = 0
	for lvl: StringName in LevelCatalog.levels_in_world(world):
		n += count_collected(kind, lvl)
	return n


func total_tickets() -> int:
	return count_collected(&"ticket")


# --- Levels / cores / bosses ---------------------------------------------

func mark_level_complete(level_id: StringName, time_s: float) -> void:
	var cl: Dictionary = state["completed_levels"]
	var prev: Dictionary = cl.get(String(level_id), {})
	var best: float = float(prev.get("best_time", 1e9))
	cl[String(level_id)] = {"best_time": minf(best, time_s), "times": int(prev.get("times", 0)) + 1}
	EventBus.level_completed.emit(level_id)


func is_level_complete(level_id: StringName) -> bool:
	return (state["completed_levels"] as Dictionary).has(String(level_id))


func restore_core(world: StringName) -> void:
	if (state["cores"] as Dictionary).has(String(world)):
		return
	state["cores"][String(world)] = true
	state["hub_stage"] = (state["cores"] as Dictionary).size()
	EventBus.core_restored.emit(world)
	EventBus.hub_state_changed.emit()


func has_core(world: StringName) -> bool:
	return (state["cores"] as Dictionary).has(String(world))


func core_count() -> int:
	return (state["cores"] as Dictionary).size()


func mark_boss_defeated(boss: StringName) -> void:
	state["defeated_bosses"][String(boss)] = true


func is_boss_defeated(boss: StringName) -> bool:
	return (state["defeated_bosses"] as Dictionary).has(String(boss))


func hub_stage() -> int:
	return int(state.get("hub_stage", 0))


# --- Unlock rules ---------------------------------------------------------

func is_world_unlocked(world: StringName) -> bool:
	var idx: int = LevelCatalog.world_index(world)
	if idx <= 1:
		return has_flag(&"intro_done")
	return has_core(LevelCatalog.WORLDS[idx - 2])


func is_level_unlocked(level_id: StringName) -> bool:
	var info: Dictionary = LevelCatalog.info(level_id)
	if info.is_empty():
		return false
	match str(info["kind"]):
		"hub":
			return true
		"finale":
			return core_count() >= LevelCatalog.WORLDS.size()
		"challenge":
			return is_world_unlocked(info["world"]) and total_tickets() >= int(info.get("tickets_needed", 0))
		"boss":
			var w: StringName = info["world"]
			for id: StringName in LevelCatalog.levels_in_world(w):
				if LevelCatalog.info(id)["kind"] == "main" and not is_level_complete(id):
					return false
			return is_world_unlocked(w)
		_:
			var order: int = int(info.get("order", 1))
			if not is_world_unlocked(info["world"]):
				return false
			if order <= 1:
				return true
			for id: StringName in LevelCatalog.levels_in_world(info["world"]):
				var o: Dictionary = LevelCatalog.info(id)
				if o["kind"] == "main" and int(o["order"]) == order - 1:
					return is_level_complete(id)
			return false


# --- Abilities ------------------------------------------------------------

func has_ability(ability: StringName) -> bool:
	return (state["unlocked_abilities"] as Array).has(String(ability))


func unlock_ability(ability: StringName) -> bool:
	if has_ability(ability):
		return false
	(state["unlocked_abilities"] as Array).append(String(ability))
	return true


## Abilities guaranteed available when entering a level (its own teachings
## plus everything taught by levels that must be completed before it).
static func abilities_available_at(level_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	out.append_array(LevelCatalog.STARTING_ABILITIES)
	var target: Dictionary = LevelCatalog.info(level_id)
	var target_w: int = LevelCatalog.world_index(target.get("world", &""))
	if str(target.get("kind", "")) == "finale":
		target_w = 99
	for id: StringName in LevelCatalog.LEVELS:
		var o: Dictionary = LevelCatalog.LEVELS[id]
		if o["kind"] != "main":
			continue
		var w: int = LevelCatalog.world_index(o["world"])
		var before: bool = w < target_w or (w == target_w and (int(o["order"]) <= int(target.get("order", 99)) or str(target.get("kind", "")) != "main"))
		if before:
			for a: StringName in o["teaches"]:
				if not out.has(a):
					out.append(a)
	return out


# --- Flags / puzzles ------------------------------------------------------

func set_flag(flag: StringName, value: bool = true) -> void:
	if value:
		state["story_flags"][String(flag)] = true
	else:
		(state["story_flags"] as Dictionary).erase(String(flag))


func has_flag(flag: StringName) -> bool:
	return (state["story_flags"] as Dictionary).has(String(flag))


func set_dialogue_seen(id: StringName) -> void:
	state["dialogue_flags"][String(id)] = true


func dialogue_seen(id: StringName) -> bool:
	return (state["dialogue_flags"] as Dictionary).has(String(id))


func mark_puzzle_solved(puzzle_id: String) -> void:
	state["solved_puzzles"][puzzle_id] = true


func is_puzzle_solved(puzzle_id: String) -> bool:
	return (state["solved_puzzles"] as Dictionary).has(puzzle_id)


func add_stat(key: String, amount: int = 1) -> void:
	var s: Dictionary = state["stats"]
	s[key] = int(s.get(key, 0)) + amount


# --- Completion -----------------------------------------------------------

func completion_percent() -> float:
	var total: float = 0.0
	var got: float = 0.0
	# Weighted: sparks 40%, tickets 25%, levels 20%, cores+bosses 15%.
	total += 40.0
	got += 40.0 * float(count_collected(&"spark")) / float(LevelCatalog.total_sparks())
	total += 25.0
	got += 25.0 * float(count_collected(&"ticket")) / float(LevelCatalog.total_tickets())
	var lvl_total: int = 0
	var lvl_done: int = 0
	for id: StringName in LevelCatalog.LEVELS:
		var k: String = LevelCatalog.LEVELS[id]["kind"]
		if k in ["main", "challenge"]:
			lvl_total += 1
			if is_level_complete(id):
				lvl_done += 1
	total += 20.0
	got += 20.0 * float(lvl_done) / float(maxi(lvl_total, 1))
	total += 15.0
	var bosses: int = (state["defeated_bosses"] as Dictionary).size()
	got += 15.0 * float(core_count() + bosses) / 11.0
	return clampf(got / total * 100.0, 0.0, 100.0)


func level_stats(level_id: StringName) -> Dictionary:
	return {
		"sparks": count_collected(&"spark", level_id),
		"tickets": count_collected(&"ticket", level_id),
		"complete": is_level_complete(level_id),
		"best_time": float((state["completed_levels"] as Dictionary).get(String(level_id), {}).get("best_time", 0.0)),
	}
