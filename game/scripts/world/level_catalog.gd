class_name LevelCatalog
extends RefCounted
## Static description of every playable space: worlds, levels, unlock rules,
## expected collectible counts and the abilities each level teaches/requires.

const SPARKS_PER_LEVEL: int = 100
const TICKETS_PER_LEVEL: int = 3

const WORLDS: Array[StringName] = [&"workshop", &"candy", &"gravity", &"carnival", &"factory"]

const WORLD_INFO: Dictionary = {
	&"workshop": {"name": "WORLD_WORKSHOP", "index": 1, "music": "world1_workshop", "ambience": "amb_workshop", "color": Color("5dbb4c")},
	&"candy": {"name": "WORLD_CANDY", "index": 2, "music": "world2_candy", "ambience": "amb_candy", "color": Color("ffb3c8")},
	&"gravity": {"name": "WORLD_GRAVITY", "index": 3, "music": "world3_gravity", "ambience": "amb_city", "color": Color("ff4fd8")},
	&"carnival": {"name": "WORLD_CARNIVAL", "index": 4, "music": "world4_carnival", "ambience": "amb_underwater", "color": Color("2ec4b6")},
	&"factory": {"name": "WORLD_FACTORY", "index": 5, "music": "world5_factory", "ambience": "amb_factory", "color": Color("ff8c1a")},
}

## kind: hub | main | boss | challenge | finale
## teaches: abilities unlocked when the level is entered (tutorial introduction inside).
## requires: abilities needed on the mandatory route.
const LEVELS: Dictionary = {
	&"hub": {"kind": "hub", "world": &"", "name": "LVL_HUB", "scene": "res://scenes/worlds/hub/hub.tscn", "teaches": [], "requires": []},
	&"w1_l1": {"kind": "main", "world": &"workshop", "order": 1, "name": "LVL_W1_L1", "scene": "res://scenes/worlds/workshop/w1_l1.tscn", "teaches": [&"double_jump", &"lift", &"throw", &"push", &"weight"], "requires": [&"double_jump", &"lift", &"throw"]},
	&"w1_l2": {"kind": "main", "world": &"workshop", "order": 2, "name": "LVL_W1_L2", "scene": "res://scenes/worlds/workshop/w1_l2.tscn", "teaches": [&"ground_slam", &"companion_hold"], "requires": [&"ground_slam", &"push", &"companion_hold"]},
	&"w1_l3": {"kind": "main", "world": &"workshop", "order": 3, "name": "LVL_W1_L3", "scene": "res://scenes/worlds/workshop/w1_l3.tscn", "teaches": [&"grapple", &"wall_jump", &"crawl"], "requires": [&"grapple", &"wall_jump", &"crawl"]},
	&"w1_boss": {"kind": "boss", "world": &"workshop", "order": 4, "name": "LVL_W1_BOSS", "scene": "res://scenes/worlds/workshop/w1_boss.tscn", "teaches": [], "requires": [&"ground_slam", &"throw"]},
	&"w1_challenge": {"kind": "challenge", "world": &"workshop", "order": 5, "name": "LVL_W1_CH", "scene": "res://scenes/worlds/workshop/w1_challenge.tscn", "teaches": [], "requires": [&"double_jump", &"wall_jump"], "tickets_needed": 3},
	&"w2_l1": {"kind": "main", "world": &"candy", "order": 1, "name": "LVL_W2_L1", "scene": "res://scenes/worlds/candy/w2_l1.tscn", "teaches": [&"charge"], "requires": [&"charge"]},
	&"w2_l2": {"kind": "main", "world": &"candy", "order": 2, "name": "LVL_W2_L2", "scene": "res://scenes/worlds/candy/w2_l2.tscn", "teaches": [&"companion_launch"], "requires": [&"companion_launch", &"throw"]},
	&"w2_l3": {"kind": "main", "world": &"candy", "order": 3, "name": "LVL_W2_L3", "scene": "res://scenes/worlds/candy/w2_l3.tscn", "teaches": [&"air_dash"], "requires": [&"air_dash", &"grapple"]},
	&"w2_boss": {"kind": "boss", "world": &"candy", "order": 4, "name": "LVL_W2_BOSS", "scene": "res://scenes/worlds/candy/w2_boss.tscn", "teaches": [], "requires": [&"throw", &"charge"]},
	&"w2_challenge": {"kind": "challenge", "world": &"candy", "order": 5, "name": "LVL_W2_CH", "scene": "res://scenes/worlds/candy/w2_challenge.tscn", "teaches": [], "requires": [&"air_dash"], "tickets_needed": 6},
	&"w3_l1": {"kind": "main", "world": &"gravity", "order": 1, "name": "LVL_W3_L1", "scene": "res://scenes/worlds/gravity/w3_l1.tscn", "teaches": [], "requires": []},
	&"w3_l2": {"kind": "main", "world": &"gravity", "order": 2, "name": "LVL_W3_L2", "scene": "res://scenes/worlds/gravity/w3_l2.tscn", "teaches": [], "requires": [&"companion_hold"]},
	&"w3_l3": {"kind": "main", "world": &"gravity", "order": 3, "name": "LVL_W3_L3", "scene": "res://scenes/worlds/gravity/w3_l3.tscn", "teaches": [], "requires": [&"grapple", &"ground_slam"]},
	&"w3_boss": {"kind": "boss", "world": &"gravity", "order": 4, "name": "LVL_W3_BOSS", "scene": "res://scenes/worlds/gravity/w3_boss.tscn", "teaches": [], "requires": [&"ground_slam"]},
	&"w3_challenge": {"kind": "challenge", "world": &"gravity", "order": 5, "name": "LVL_W3_CH", "scene": "res://scenes/worlds/gravity/w3_challenge.tscn", "teaches": [], "requires": [&"double_jump"], "tickets_needed": 9},
	&"w4_l1": {"kind": "main", "world": &"carnival", "order": 1, "name": "LVL_W4_L1", "scene": "res://scenes/worlds/carnival/w4_l1.tscn", "teaches": [&"swim"], "requires": [&"swim"]},
	&"w4_l2": {"kind": "main", "world": &"carnival", "order": 2, "name": "LVL_W4_L2", "scene": "res://scenes/worlds/carnival/w4_l2.tscn", "teaches": [], "requires": [&"weight", &"companion_hold"]},
	&"w4_l3": {"kind": "main", "world": &"carnival", "order": 3, "name": "LVL_W4_L3", "scene": "res://scenes/worlds/carnival/w4_l3.tscn", "teaches": [], "requires": [&"swim", &"crawl"]},
	&"w4_boss": {"kind": "boss", "world": &"carnival", "order": 4, "name": "LVL_W4_BOSS", "scene": "res://scenes/worlds/carnival/w4_boss.tscn", "teaches": [], "requires": [&"throw"]},
	&"w4_challenge": {"kind": "challenge", "world": &"carnival", "order": 5, "name": "LVL_W4_CH", "scene": "res://scenes/worlds/carnival/w4_challenge.tscn", "teaches": [], "requires": [&"swim"], "tickets_needed": 12},
	&"w5_l1": {"kind": "main", "world": &"factory", "order": 1, "name": "LVL_W5_L1", "scene": "res://scenes/worlds/factory/w5_l1.tscn", "teaches": [], "requires": [&"double_jump"]},
	&"w5_l2": {"kind": "main", "world": &"factory", "order": 2, "name": "LVL_W5_L2", "scene": "res://scenes/worlds/factory/w5_l2.tscn", "teaches": [], "requires": [&"companion_hold"]},
	&"w5_l3": {"kind": "main", "world": &"factory", "order": 3, "name": "LVL_W5_L3", "scene": "res://scenes/worlds/factory/w5_l3.tscn", "teaches": [], "requires": [&"grapple", &"charge", &"companion_launch"]},
	&"w5_boss": {"kind": "boss", "world": &"factory", "order": 4, "name": "LVL_W5_BOSS", "scene": "res://scenes/worlds/factory/w5_boss.tscn", "teaches": [], "requires": [&"ground_slam", &"throw"]},
	&"w5_challenge": {"kind": "challenge", "world": &"factory", "order": 5, "name": "LVL_W5_CH", "scene": "res://scenes/worlds/factory/w5_challenge.tscn", "teaches": [], "requires": [&"air_dash", &"wall_jump"], "tickets_needed": 15},
	&"finale": {"kind": "finale", "world": &"", "name": "LVL_FINALE", "scene": "res://scenes/worlds/finale/finale.tscn", "teaches": [], "requires": [&"grapple", &"ground_slam", &"companion_launch"]},
}

## Abilities available from the very beginning.
const STARTING_ABILITIES: Array[StringName] = [&"double_jump", &"lift", &"throw", &"push", &"weight", &"swim", &"companion_hold"]


static func info(level_id: StringName) -> Dictionary:
	return LEVELS.get(level_id, {})


static func levels_in_world(world: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in LEVELS:
		if LEVELS[id]["world"] == world:
			out.append(id)
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return int(LEVELS[a].get("order", 0)) < int(LEVELS[b].get("order", 0)))
	return out


static func main_levels() -> Array[StringName]:
	var out: Array[StringName] = []
	for w: StringName in WORLDS:
		for id: StringName in levels_in_world(w):
			if LEVELS[id]["kind"] == "main":
				out.append(id)
	return out


static func all_level_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in LEVELS:
		out.append(id)
	return out


static func world_index(world: StringName) -> int:
	return int(WORLD_INFO.get(world, {}).get("index", 0))


static func total_sparks() -> int:
	return main_levels().size() * SPARKS_PER_LEVEL


static func total_tickets() -> int:
	return main_levels().size() * TICKETS_PER_LEVEL
