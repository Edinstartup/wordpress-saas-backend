class_name CrawlAbility
extends Ability
## Ćaki: automatically crawls into low tunnels (narrow passages).

var _check_timer: float = 0.0


func tick(delta: float) -> void:
	super.tick(delta)
	if not is_unlocked() or character.state != GameCharacter.State.NORMAL:
		return
	_check_timer -= delta
	if _check_timer > 0.0:
		return
	_check_timer = 0.06
	if not character.crawling:
		if character.is_on_floor() and character.intent.move.length() > 0.2 and _low_ceiling_ahead():
			character.set_crawling(true)
			character.anim_event.emit(&"crawl")
	else:
		if not _ceiling_above():
			character.set_crawling(false)


func _ray(from: Vector3, to: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to, GameCharacter.LAYER_WORLD)
	q.exclude = [character.get_rid()]
	return not physics_space().intersect_ray(q).is_empty()


func _low_ceiling_ahead() -> bool:
	var p: Vector3 = character.global_position
	var f: Vector3 = character.intent.move.normalized()
	var reach: float = character.config.radius + 0.35
	var high: bool = _ray(p + Vector3.UP * (character.config.height * 0.85), p + Vector3.UP * (character.config.height * 0.85) + f * reach)
	var low: bool = _ray(p + Vector3.UP * 0.3, p + Vector3.UP * 0.3 + f * reach)
	return high and not low


func _ceiling_above() -> bool:
	var p: Vector3 = character.global_position + Vector3.UP * 0.2
	return _ray(p, p + Vector3.UP * (character.config.height + 0.05))


func hud_hint() -> String:
	return tr("HINT_CRAWL_HUD") if character.crawling else ""
