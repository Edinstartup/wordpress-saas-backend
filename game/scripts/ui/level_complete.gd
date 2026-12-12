extends CanvasLayer
## Level completion screen with animated statistics.

var level_id: StringName = &""


func _ready() -> void:
	layer = 65
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var root := MenuUtil.full_rect(self)
	MenuUtil.backdrop(root, Color(0.1, 0.06, 0.2, 0.55))
	var v := MenuUtil.center_panel(root, Vector2(820, 620), tr("UI_LEVEL_COMPLETE"))
	MenuUtil.label(v, tr(str(LevelCatalog.info(level_id).get("name", ""))), 34, Color("5a3a9a"), HORIZONTAL_ALIGNMENT_CENTER)
	var st: Dictionary = ProgressionManager.level_stats(level_id)
	var lvl: Node = get_parent()
	var total_sparks: int = int(lvl.get_meta(&"spark_count", 0)) if lvl != null else 0
	var total_tickets: int = int(lvl.get_meta(&"ticket_count", 0)) if lvl != null else 0
	if total_sparks > 0:
		var sl := MenuUtil.label(v, "", 40, UITheme.C_INK, HORIZONTAL_ALIGNMENT_CENTER)
		var target: int = int(st["sparks"])
		var tw: Tween = create_tween()
		tw.tween_method(func(x: float) -> void:
			sl.text = "✦ %d / %d" % [int(x), total_sparks], 0.0, float(target), 1.0)
	if total_tickets > 0:
		MenuUtil.label(v, "🎫 %d / %d" % [int(st["tickets"]), total_tickets], 40, UITheme.C_INK, HORIZONTAL_ALIGNMENT_CENTER)
	MenuUtil.label(v, tr("UI_TIME") % MenuUtil.format_time(GameManager.level_time), 30, UITheme.C_INK, HORIZONTAL_ALIGNMENT_CENTER)
	MenuUtil.label(v, tr("UI_COMPLETION") % ProgressionManager.completion_percent(), 30, Color("2fa4a9"), HORIZONTAL_ALIGNMENT_CENTER)
	var b := MenuUtil.button(v, tr("UI_CONTINUE"), _done, 420)
	b.grab_focus.call_deferred()


func _done() -> void:
	queue_free()
