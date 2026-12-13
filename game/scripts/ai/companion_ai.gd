class_name CompanionAI
extends Node
## Drives the non-active hero. Follows the player via direct steering,
## NavigationAgent3D paths or the player's breadcrumb trail (which encodes
## jumps), holds assigned puzzle positions, assists on command, reacts to
## events and recovers from navigation failure without ever leaving an
## active puzzle assignment.

enum S { IDLE, FOLLOW, CATCH_UP, WAIT, HOLD_POSITION, NAVIGATE, JUMP_TRAVERSAL, CLIMB_TRAVERSAL, ASSIST, INTERACT, REACT, RECOVER, CINEMATIC }

const STATE_NAMES: Array[StringName] = [&"idle", &"follow", &"catch_up", &"wait", &"hold", &"navigate", &"jump", &"climb", &"assist", &"interact", &"react", &"recover", &"cinematic"]
const FOLLOW_DIST: float = 2.8
const CATCHUP_DIST: float = 8.0
const RECOVER_DIST: float = 26.0
const WAIT_RECOVER_DIST: float = 30.0

var c: GameCharacter
var party: Party
var enabled: bool = false
var state: S = S.FOLLOW
var hold_point: Vector3 = Vector3.ZERO
var assist_node: Node3D = null
var nav: NavigationAgent3D
var recover_count: int = 0

var _crumb_idx: int = 0
var _stuck_t: float = 0.0
var _progress_ref: Vector3 = Vector3.ZERO
var _progress_t: float = 0.0
var _repath_t: float = 0.0
var _nav_ok: bool = false
var _jump_hold_t: float = 0.0
var _air_jump_pending: bool = false
var _air_dir: Vector3 = Vector3.ZERO
var _react_t: float = 0.0
var _react_return: S = S.FOLLOW
var _fall_t: float = 0.0
var _interact_done: bool = false
var _side: float = 1.0
var _idle_bark_t: float = 0.0


func setup(character: GameCharacter, p: Party) -> void:
	c = character
	party = p
	nav = NavigationAgent3D.new()
	nav.path_desired_distance = 0.6
	nav.target_desired_distance = 1.2
	nav.agent_height_offset = 0.0
	nav.radius = c.config.radius
	nav.height = c.config.height
	nav.avoidance_enabled = false
	nav.path_max_distance = 3.0
	c.add_child(nav)
	_side = 1.0 if c.character_id == &"defko" else -1.0
	EventBus.puzzle_solved.connect(func(_id: String) -> void: react(&"celebrate", 1.3))
	EventBus.collectible_collected.connect(_on_collect)
	EventBus.boss_defeated.connect(func(_id: StringName) -> void: react(&"victory", 2.0))
	process_physics_priority = -15


func set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		c.intent.clear()


func state_name() -> StringName:
	return STATE_NAMES[state]


func _go_state(s: S) -> void:
	if s == state:
		return
	state = s
	if enabled:
		EventBus.companion_state_changed.emit(STATE_NAMES[s])


## When the player switches away from this character, decide whether to stay
## (on a puzzle element / after a Stay order) or to follow.
func on_released_by_player() -> void:
	var point: Node3D = _assist_point_under_me()
	if point != null:
		assist_node = point
		hold_point = c.global_position
		_go_state(S.HOLD_POSITION)
	else:
		assist_node = null
		_go_state(S.FOLLOW)
	_crumb_idx = party.crumbs.size()


func command_follow() -> void:
	assist_node = null
	_crumb_idx = _closest_crumb_index()
	_go_state(S.FOLLOW)


func command_stay(at: Vector3) -> void:
	hold_point = at
	assist_node = _assist_point_under_me()
	_go_state(S.HOLD_POSITION)


func command_assist(point: Node3D) -> void:
	assist_node = point
	hold_point = point.call("assist_position") as Vector3
	_interact_done = false
	_go_state(S.INTERACT if bool(point.get("assist_interacts")) else S.ASSIST)


func is_assisting(point: Node3D) -> bool:
	return assist_node == point and state in [S.ASSIST, S.INTERACT, S.HOLD_POSITION]


func is_holding() -> bool:
	return state in [S.HOLD_POSITION, S.ASSIST, S.INTERACT]


func find_assist_point(near: Vector3) -> Node3D:
	var best: Node3D = null
	var best_d: float = 9.0
	for n: Node in c.get_tree().get_nodes_in_group(&"assist_point"):
		var p := n as Node3D
		if p == null or not bool(p.call("can_assist", c)):
			continue
		var d: float = p.global_position.distance_to(near)
		# Skip the element the player stands on.
		if party.active.global_position.distance_to(p.call("assist_position") as Vector3) < 1.0:
			continue
		if d < best_d:
			best_d = d
			best = p
	return best


func _assist_point_under_me() -> Node3D:
	for n: Node in c.get_tree().get_nodes_in_group(&"assist_point"):
		var p := n as Node3D
		if p != null and (p.call("assist_position") as Vector3).distance_to(c.global_position) < 1.2:
			return p
	return null


func react(anim: StringName, duration: float) -> void:
	if not enabled or state in [S.HOLD_POSITION, S.ASSIST, S.INTERACT, S.CINEMATIC, S.RECOVER]:
		return
	if c.state != GameCharacter.State.NORMAL or not c.is_on_floor():
		return
	_react_return = state
	_react_t = duration
	_go_state(S.REACT)
	c.anim_event.emit(anim)


func _on_collect(kind: StringName, _id: String, _pos: Vector3) -> void:
	if kind == &"ticket" and enabled:
		react(&"surprise", 0.9)
		DialogueManager.bark(c.character_id, "BARK_TICKET_%s" % String(c.character_id).to_upper(), 1.8)


# --- Main loop ------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not enabled or c == null or party == null or party.active == null:
		return
	var it: CharacterIntent = c.intent
	it.clear()
	var leader: GameCharacter = party.active
	it.look_target = leader.center() + Vector3.UP * 0.4
	if c.state == GameCharacter.State.CINEMATIC or GameManager.in_cinematic:
		if state != S.CINEMATIC:
			_react_return = state
		_go_state(S.CINEMATIC)
		return
	if state == S.CINEMATIC:
		_go_state(_react_return if _react_return != S.CINEMATIC else S.FOLLOW)
	if c.state in [GameCharacter.State.STUN, GameCharacter.State.KNOCKOUT, GameCharacter.State.ABILITY, GameCharacter.State.LEDGE_CLIMB]:
		return
	if c.state == GameCharacter.State.LEDGE_HANG:
		it.jump_pressed = true
		return
	match state:
		S.REACT:
			_react_t -= delta
			if _react_t <= 0.0:
				_go_state(_react_return)
		S.HOLD_POSITION, S.ASSIST:
			_go_to(hold_point, 0.3, delta, false)
		S.INTERACT:
			if _go_to(hold_point, 0.6, delta, false) and not _interact_done:
				_interact_done = true
				if assist_node != null and assist_node.has_method("interact") and bool(assist_node.call("can_interact", c)):
					assist_node.call("interact", c)
				_go_state(S.HOLD_POSITION)
		S.WAIT:
			var d: float = leader.global_position.distance_to(c.global_position)
			if d < 7.0 or _direct_route_ok(leader.global_position):
				_go_state(S.FOLLOW)
				_crumb_idx = _closest_crumb_index()
			elif d > WAIT_RECOVER_DIST:
				_recover()
		_:
			_follow(delta, leader)
	_idle_fidget(delta, leader)


func _follow(delta: float, leader: GameCharacter) -> void:
	var it: CharacterIntent = c.intent
	var to: Vector3 = leader.global_position - c.global_position
	var dist: float = to.length()
	# Falling forever / too far → recover near the player.
	if not c.is_on_floor() and c.state == GameCharacter.State.NORMAL:
		_fall_t += delta
	else:
		_fall_t = 0.0
	if dist > RECOVER_DIST or _fall_t > 2.2:
		_recover()
		return
	var flat_dist: float = Vector2(to.x, to.z).length()
	if flat_dist < FOLLOW_DIST and absf(to.y) < 1.6 and _jump_hold_t <= 0.0 and c.is_on_floor():
		_go_state(S.IDLE)
		_crumb_idx = party.crumbs.size()
		_stuck_t = 0.0
		_progress_t = 0.0
		return
	# Continue a jump in progress.
	if _jump_hold_t > 0.0 or not c.is_on_floor():
		_jump_hold_t -= delta
		it.jump_held = _jump_hold_t > 0.0
		if _air_dir.length() > 0.1:
			it.move = _air_dir
		if _air_jump_pending and c.velocity.y < 1.5 and not c.is_on_floor():
			_air_jump_pending = false
			it.jump_pressed = true
			it.jump_held = true
			_jump_hold_t = 0.3
		if not c.is_on_floor():
			return
	_air_dir = Vector3.ZERO
	var sprint: bool = dist > CATCHUP_DIST
	_go_state(S.CATCH_UP if sprint else S.FOLLOW)
	# 1) Direct route along continuous safe ground.
	if absf(to.y) < 1.2 and _direct_route_ok(leader.global_position):
		var target: Vector3 = _follow_offset_target(leader)
		_steer(target, sprint)
		_crumb_idx = party.crumbs.size()
		_check_stuck(delta)
		return
	# 2) Navigation mesh path.
	_repath_t -= delta
	if _repath_t <= 0.0:
		_repath_t = 0.35
		nav.target_position = leader.global_position
		_nav_ok = NavigationServer3D.map_get_iteration_id(nav.get_navigation_map()) > 0 and nav.is_target_reachable()
	if _nav_ok and not nav.is_navigation_finished():
		var next: Vector3 = nav.get_next_path_position()
		if Vector2(next.x - c.global_position.x, next.z - c.global_position.z).length() > 0.05:
			_go_state(S.NAVIGATE)
			_steer(next, sprint)
			_crumb_idx = party.crumbs.size()
			_check_stuck(delta)
			return
	# 3) Breadcrumb trail (handles jumps and moving platforms).
	_follow_crumbs(delta, sprint)


func _follow_crumbs(delta: float, sprint: bool) -> void:
	var crumbs: Array[Dictionary] = party.crumbs
	if crumbs.is_empty():
		_steer(party.active.global_position, sprint)
		_check_stuck(delta)
		return
	if _crumb_idx >= crumbs.size() or _crumb_idx < 0:
		_crumb_idx = _closest_crumb_index()
	var crumb: Dictionary = crumbs[_crumb_idx]
	var p: Vector3 = Party.crumb_position(crumb)
	var flat: float = Vector2(p.x - c.global_position.x, p.z - c.global_position.z).length()
	if flat < 0.55 and absf(p.y - c.global_position.y) < 1.4:
		if bool(crumb["jump"]):
			# Check whether the leader needed an air jump right after.
			var needs_air: bool = false
			for i: int in range(_crumb_idx + 1, mini(_crumb_idx + 4, crumbs.size())):
				if bool(crumbs[i]["air"]):
					needs_air = true
			var can_air: bool = c.has_ability_node(&"double_jump")
			if needs_air and not can_air:
				_go_state(S.WAIT)
				DialogueManager.bark(c.character_id, "BARK_WAIT_%s" % String(c.character_id).to_upper(), 2.0)
				return
			var v: Vector3 = crumb["vel"]
			_air_dir = v.normalized() if v.length() > 0.5 else (Party.crumb_position(crumbs[mini(_crumb_idx + 1, crumbs.size() - 1)]) - c.global_position).normalized() * Vector3(1, 0, 1)
			_air_jump_pending = needs_air
			_jump_hold_t = 0.45
			c.intent.jump_pressed = true
			c.intent.jump_held = true
			c.intent.move = _air_dir
			_go_state(S.JUMP_TRAVERSAL)
		_crumb_idx += 1
		return
	_steer(p, sprint)
	_check_stuck(delta)


func _closest_crumb_index() -> int:
	var best: int = party.crumbs.size()
	var best_d: float = INF
	for i: int in party.crumbs.size():
		var d: float = Party.crumb_position(party.crumbs[i]).distance_to(c.global_position)
		if d < best_d:
			best_d = d
			best = i
	return best


func _follow_offset_target(leader: GameCharacter) -> Vector3:
	# Stand behind-beside the leader relative to the camera so the companion
	# never blocks the player's view.
	var yaw: float = float(party.camera_rig.get("yaw")) if party.camera_rig != null else 0.0
	var back: Vector3 = Vector3(sin(yaw), 0, cos(yaw))
	var right: Vector3 = Vector3(cos(yaw), 0, -sin(yaw))
	var t: Vector3 = leader.global_position + back * 1.6 + right * 1.5 * _side
	if not _ground_at(t):
		t = leader.global_position + back * 1.2
	return t


func _steer(target: Vector3, sprint: bool) -> void:
	var d: Vector3 = target - c.global_position
	d.y = 0.0
	var len: float = d.length()
	if len < 0.15:
		return
	var strength: float = clampf(len / 1.5, 0.35, 1.0)
	c.intent.move = d / len * strength
	c.intent.sprint = sprint
	# Swimming: dive or rise toward the target height.
	if c.state == GameCharacter.State.SWIM:
		var dy: float = target.y - c.global_position.y
		c.intent.secondary_held = dy < -0.8
		c.intent.jump_held = dy > 0.5
		if dy > 0.3 and c.water_surface() - c.global_position.y < c.config.height:
			c.intent.jump_pressed = true
	# Hop small obstacles / steps the controller can't climb.
	if c.is_on_floor() and c.is_on_wall() and _stuck_t > 0.35:
		c.intent.jump_pressed = true
		c.intent.jump_held = true
		_jump_hold_t = 0.3
		_air_dir = c.intent.move


## Returns true when arrived.
func _go_to(target: Vector3, tolerance: float, delta: float, sprint: bool) -> bool:
	var d: Vector3 = target - c.global_position
	if Vector2(d.x, d.z).length() < tolerance and absf(d.y) < 1.5:
		return true
	_steer(target, sprint or d.length() > 6.0)
	_check_stuck(delta, false)
	return false


func _check_stuck(delta: float, allow_recover: bool = true) -> void:
	if c.intent.move.length() < 0.1:
		_progress_t = 0.0
		return
	_progress_t += delta
	if _progress_t > 1.2:
		var moved: float = c.global_position.distance_to(_progress_ref)
		_progress_ref = c.global_position
		_progress_t = 0.0
		if moved < 0.5:
			_stuck_t += 1.2
		else:
			_stuck_t = 0.0
	if _stuck_t > 0.0 and c.is_on_floor():
		_stuck_t += delta * 0.25
	if _stuck_t > 3.6 and allow_recover:
		_stuck_t = 0.0
		_recover()


func _ground_at(p: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = c.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p + Vector3.DOWN * 1.6, GameCharacter.LAYER_WORLD)
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return false
	var pq := PhysicsPointQueryParameters3D.new()
	pq.position = (hit["position"] as Vector3) + Vector3.UP * 0.3
	pq.collision_mask = GameCharacter.LAYER_HAZARDS
	pq.collide_with_areas = true
	pq.collide_with_bodies = false
	return space.intersect_point(pq, 1).is_empty()


## Continuous safe ground and no wall between companion and target.
func _direct_route_ok(target: Vector3) -> bool:
	var from: Vector3 = c.global_position
	var to: Vector3 = target - from
	var flat: float = Vector2(to.x, to.z).length()
	if flat > 18.0:
		return false
	var steps: int = maxi(1, int(flat / 0.9))
	for i: int in range(1, steps + 1):
		var p: Vector3 = from + to * (float(i) / float(steps))
		if not _ground_at(p):
			return false
	var space: PhysicsDirectSpaceState3D = c.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.6, target + Vector3.UP * 0.6, GameCharacter.LAYER_WORLD | GameCharacter.LAYER_MOVABLES)
	q.exclude = [c.get_rid(), party.active.get_rid()]
	return space.intersect_ray(q).is_empty()


## Bond-warp to a safe spot near the player, out of camera view if possible.
func _recover() -> void:
	if state in [S.HOLD_POSITION, S.ASSIST, S.INTERACT]:
		return
	var leader: GameCharacter = party.active
	var cam: Camera3D = c.get_viewport().get_camera_3d()
	var candidates: Array[Vector3] = []
	for i: int in range(party.crumbs.size() - 1, -1, -1):
		var cr: Dictionary = party.crumbs[i]
		if bool(cr["jump"]) or cr["platform"] != null:
			continue
		var p: Vector3 = Party.crumb_position(cr)
		var d: float = p.distance_to(leader.global_position)
		if d >= 2.5 and d <= 9.0:
			candidates.append(p)
	candidates.append(leader.last_safe_position)
	var chosen: Vector3 = candidates[candidates.size() - 1]
	for p: Vector3 in candidates:
		if cam != null and not cam.is_position_in_frustum(p + Vector3.UP * 0.6):
			chosen = p
			break
	if candidates.size() > 1 and chosen == leader.last_safe_position:
		chosen = candidates[0]
	_go_state(S.RECOVER)
	recover_count += 1
	Effects.sparkle(c.center(), Color(0.7, 0.9, 1.0), 10)
	c.teleport_to(chosen + Vector3.UP * 0.1, leader.global_position - chosen)
	Effects.sparkle(c.center(), Color(0.7, 0.9, 1.0), 14)
	_crumb_idx = party.crumbs.size()
	_fall_t = 0.0
	_stuck_t = 0.0
	_go_state(S.FOLLOW)


func _idle_fidget(delta: float, leader: GameCharacter) -> void:
	if state != S.IDLE:
		_idle_bark_t = 0.0
		return
	_idle_bark_t += delta
	if leader.idle_time() > 14.0 and _idle_bark_t > 16.0:
		_idle_bark_t = 0.0
		c.anim_event.emit([&"idle_a", &"idle_b", &"idle_c", &"look_around"].pick_random())
		DialogueManager.bark(c.character_id, "BARK_IDLE_%s_%d" % [String(c.character_id).to_upper(), randi() % 3 + 1], 2.5)
