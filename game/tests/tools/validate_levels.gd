extends Node
## CAMPAIGN VALIDATOR (automated — not a human playthrough).
## For every level in LevelCatalog: instantiates the scene, lets it build,
## then checks: scene loads, spawn on valid ground, checkpoints, exits,
## collectible counts (100 sparks / 3 tickets per main level), duplicate
## collectible ids across the campaign, mandatory route reachability against
## real movement capabilities, required abilities vs. progression, puzzle
## wiring (inputs/outputs), boss presence, missing props/sounds.
## Usage: godot --headless --path . res://tests/tools/validate_levels.tscn [-- level_id ...]

const REPORT_JSON: String = "res://documentation/validation_report.json"

# Capabilities derived from MovementConfig (jump height = v^2 / 2g).
var caps: Dictionary = {}
var results: Array = []
var all_ids: Dictionary = {}
var errors: int = 0
var warnings: int = 0


func _ready() -> void:
	await get_tree().process_frame
	GameManager.test_mode = true
	var caki_cfg: MovementConfig = load("res://resources/characters/caki_movement.tres")
	var defko_cfg: MovementConfig = load("res://resources/characters/defko_movement.tres")
	caps = {
		&"caki": {"rise": _rise(caki_cfg.jump_velocity, caki_cfg.gravity) + _rise(caki_cfg.air_jump_velocity, caki_cfg.gravity) - 0.3, "gap": 7.0},
		&"defko": {"rise": _rise(defko_cfg.jump_velocity, defko_cfg.gravity) - 0.05, "gap": 4.2},
	}
	print("CAPS ", caps)
	var only: PackedStringArray = OS.get_cmdline_user_args()
	var ids: Array[StringName] = LevelCatalog.all_level_ids()
	for id: StringName in ids:
		if not only.is_empty() and not only.has(String(id)):
			continue
		await _validate(id)
	_finish()


func _rise(v: float, g: float) -> float:
	return v * v / (2.0 * g)


func _err(r: Dictionary, msg: String) -> void:
	(r["errors"] as Array).append(msg)
	errors += 1


func _warn(r: Dictionary, msg: String) -> void:
	(r["warnings"] as Array).append(msg)
	warnings += 1


func _validate(id: StringName) -> void:
	var info: Dictionary = LevelCatalog.info(id)
	var r: Dictionary = {"level": String(id), "kind": info["kind"], "errors": [], "warnings": [], "stats": {}}
	results.append(r)
	ProgressionManager.state = ProgressionManager.new_state()
	ProgressionManager.set_flag(&"intro_done")
	var path: String = info["scene"]
	if not ResourceLoader.exists(path):
		_err(r, "scene missing: " + path)
		return
	var t0: int = Time.get_ticks_msec()
	var packed: PackedScene = load(path)
	var lvl: Node = packed.instantiate()
	get_tree().root.add_child(lvl)
	for i: int in 8:
		await get_tree().physics_frame
	r["stats"]["load_ms"] = Time.get_ticks_msec() - t0
	r["stats"]["build_ms"] = lvl.get("build_ms")
	var sparks: int = int(lvl.get_meta(&"spark_count", 0))
	var tickets: int = int(lvl.get_meta(&"ticket_count", 0))
	r["stats"]["sparks"] = sparks
	r["stats"]["tickets"] = tickets
	r["stats"]["checkpoints"] = int(lvl.get_meta(&"checkpoint_count", 0))
	r["stats"]["nodes"] = _count_nodes(lvl)
	match str(info["kind"]):
		"main":
			if sparks != LevelCatalog.SPARKS_PER_LEVEL:
				_err(r, "spark count %d != %d" % [sparks, LevelCatalog.SPARKS_PER_LEVEL])
			if tickets != LevelCatalog.TICKETS_PER_LEVEL:
				_err(r, "ticket count %d != %d" % [tickets, LevelCatalog.TICKETS_PER_LEVEL])
			if int(lvl.get_meta(&"checkpoint_count", 0)) < 1:
				_err(r, "no checkpoint")
			if int(lvl.get_meta(&"exit_count", 0)) < 1:
				_err(r, "no exit portal")
		"challenge":
			if int(lvl.get_meta(&"exit_count", 0)) < 1:
				_err(r, "no exit portal")
		"boss":
			if get_tree().get_nodes_in_group(&"bosses").is_empty():
				_err(r, "no boss")
		"finale":
			if get_tree().get_nodes_in_group(&"bosses").is_empty():
				_err(r, "no Director Zero")
	# Duplicate collectible ids across the campaign.
	for c: Node in get_tree().get_nodes_in_group(&"collectibles"):
		var cid: String = str(c.get("collectible_id"))
		if cid == "":
			continue
		if all_ids.has(cid):
			_err(r, "duplicate collectible id " + cid)
		all_ids[cid] = true
	# Spawn validity.
	var spawn: Vector3 = lvl.get("spawn_point")
	if not _ground_below(lvl, spawn, 1.0):
		_err(r, "spawn not on ground: %s" % spawn)
	var party: Party = lvl.get("party") as Party
	if party != null:
		for ch: GameCharacter in party.characters:
			if _inside_geometry(lvl, ch):
				_err(r, "%s spawned inside geometry" % ch.character_id)
	# Checkpoints on ground.
	for cp: Node in get_tree().get_nodes_in_group(&"checkpoints"):
		if not _ground_below(lvl, (cp as Node3D).global_position, 0.8):
			_err(r, "checkpoint %s not on ground" % cp.get("checkpoint_id"))
	# Exits on ground.
	for e: Node in get_tree().get_nodes_in_group(&"exits"):
		if not _ground_below(lvl, (e as Node3D).global_position, 0.8):
			_warn(r, "exit not on ground at %s" % (e as Node3D).global_position)
	# Collectibles reachable heuristically: must have ground within 14 m below.
	var floating: int = 0
	var examples: Array[String] = []
	for c: Node in get_tree().get_nodes_in_group(&"collectibles"):
		if not _ground_below(lvl, (c as Node3D).global_position, 14.0):
			floating += 1
			if examples.size() < 3:
				examples.append(str((c as Node3D).global_position.snapped(Vector3.ONE * 0.1)))
	if floating > 0:
		_warn(r, "%d collectibles have no ground within 14 m below (e.g. %s)" % [floating, ", ".join(examples)])
	# Solve every puzzle output (simulate player success) before route checks.
	for m: Node in get_tree().get_nodes_in_group(&"powered_movers"):
		m.call("set_powered", true)
	for w: Node in get_tree().get_nodes_in_group(&"water"):
		w.call("set_powered", true)
	for i: int in 200:
		await get_tree().physics_frame
	# Mandatory route reachability.
	var route: Array = lvl.get_meta(&"route", [])
	r["stats"]["route_points"] = route.size()
	for i: int in route.size():
		var p: Dictionary = route[i]
		if p["who"] in [&"any", &"both"] and not _ground_below(lvl, p["pos"], 0.9):
			_err(r, "route point %d not on ground %s" % [i, p["pos"]])
		if i == 0:
			continue
		var prev: Dictionary = route[i - 1]
		var who: StringName = p["who"]
		if who != &"any" and who != &"both":
			continue  # special traversal (lever lift, launch, grapple) validated by its mechanism
		if prev["who"] in [&"any", &"both"]:
			var gap: float = _longest_gap(lvl, prev["pos"], p["pos"])
			if gap > caps[&"defko"]["gap"]:
				_err(r, "route segment %d->%d (%s -> %s) has an unsupported gap of %.1f m (> %.1f m jumpable by both)" % [i - 1, i, prev["pos"], p["pos"], gap, caps[&"defko"]["gap"]])
		var rise: float = (p["pos"] as Vector3).y - (prev["pos"] as Vector3).y
		var limit: float = minf(caps[&"caki"]["rise"], caps[&"defko"]["rise"]) if who == &"both" or who == &"any" else caps[who]["rise"]
		if rise > limit:
			_err(r, "route step %d->%d rises %.2f m > %.2f m reachable by both heroes" % [i - 1, i, rise, limit])
	# Required abilities available.
	var avail: Array[StringName] = ProgressionManager.abilities_available_at(id)
	for a: StringName in info.get("requires", []):
		if not avail.has(a):
			_err(r, "requires ability '%s' not yet available" % a)
	# Puzzles wired.
	for pz: Node in get_tree().get_nodes_in_group(&"puzzles"):
		var pc := pz as PuzzleController
		if pc.inputs.is_empty() or (pc.outputs.is_empty() and not pc.signal_only):
			_err(r, "puzzle %s has no inputs or outputs" % pc.puzzle_id)
	# Missing props.
	if not Props.missing.is_empty():
		_warn(r, "missing props: " + ", ".join(Props.missing))
		Props.missing.clear()
	lvl.queue_free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var status: String = "OK" if (r["errors"] as Array).is_empty() else "FAIL"
	print("[%s] %s sparks=%d tickets=%d errors=%d warnings=%d %s" % [status, id, sparks, tickets, (r["errors"] as Array).size(), (r["warnings"] as Array).size(), str(r["errors"]) + " " + str(r["warnings"])])


## Longest horizontal stretch along a->b with no floor within 3 m below the line.
func _longest_gap(lvl: Node, a: Vector3, b: Vector3) -> float:
	var flat: float = Vector2(b.x - a.x, b.z - a.z).length()
	var steps: int = maxi(2, int(flat / 0.5))
	var longest: float = 0.0
	var run: float = 0.0
	for k: int in steps + 1:
		var t: float = float(k) / float(steps)
		var p: Vector3 = a.lerp(b, t) + Vector3.UP * 0.3
		if _ground_below(lvl, p, 3.5):
			run = 0.0
		else:
			run += flat / float(steps)
			longest = maxf(longest, run)
	return longest


func _count_nodes(n: Node) -> int:
	var c: int = 1
	for ch: Node in n.get_children():
		c += _count_nodes(ch)
	return c


func _ground_below(lvl: Node, p: Vector3, max_drop: float) -> bool:
	var space: PhysicsDirectSpaceState3D = (lvl as Node3D).get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.6, p + Vector3.DOWN * max_drop, GameCharacter.LAYER_WORLD)
	return not space.intersect_ray(q).is_empty()


func _inside_geometry(lvl: Node, ch: GameCharacter) -> bool:
	var params := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = ch.config.radius * 0.8
	cap.height = ch.config.height * 0.8
	params.shape = cap
	params.transform = Transform3D(Basis(), ch.global_position + Vector3.UP * (ch.config.height * 0.5 + 0.05))
	params.collision_mask = GameCharacter.LAYER_WORLD
	params.exclude = [ch.get_rid()]
	return not (lvl as Node3D).get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()


func _finish() -> void:
	var missing_audio: PackedStringArray = AudioManager.missing_requests
	var report: Dictionary = {"generated": Time.get_datetime_string_from_system(), "engine": Engine.get_version_info()["string"], "errors": errors, "warnings": warnings, "capabilities": caps, "levels": results, "missing_audio": missing_audio}
	var f := FileAccess.open(REPORT_JSON, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "  "))
	print("VALIDATION DONE errors=%d warnings=%d levels=%d" % [errors, warnings, results.size()])
	get_tree().quit(1 if errors > 0 else 0)
