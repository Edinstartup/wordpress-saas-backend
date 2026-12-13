extends TestCase
## Collectibles, unlock rules, abilities availability and completion.


func before() -> void:
	ProgressionManager.state = ProgressionManager.new_state()


func test_catalog_totals() -> void:
	check(LevelCatalog.main_levels().size() == 15, "15 main levels")
	check(LevelCatalog.total_sparks() == 1500, "1500 sparks")
	check(LevelCatalog.total_tickets() == 45, "45 tickets")
	var bosses: int = 0
	var challenges: int = 0
	for id: StringName in LevelCatalog.LEVELS:
		var k: String = LevelCatalog.LEVELS[id]["kind"]
		bosses += 1 if k == "boss" else 0
		challenges += 1 if k == "challenge" else 0
	check(bosses == 5 and challenges == 5, "5 bosses and 5 challenges")


func test_duplicate_prevention() -> void:
	before()
	check(ProgressionManager.collect(&"spark", "w1_l1:spark_001"), "first collect")
	check(not ProgressionManager.collect(&"spark", "w1_l1:spark_001"), "duplicate rejected")
	check(ProgressionManager.count_collected(&"spark", &"w1_l1") == 1, "counted once")


func test_unlock_chain() -> void:
	before()
	check(not ProgressionManager.is_world_unlocked(&"workshop"), "world 1 locked before intro")
	ProgressionManager.set_flag(&"intro_done")
	check(ProgressionManager.is_level_unlocked(&"w1_l1"), "w1_l1 open")
	check(not ProgressionManager.is_level_unlocked(&"w1_l2"), "w1_l2 locked")
	ProgressionManager.mark_level_complete(&"w1_l1", 10.0)
	check(ProgressionManager.is_level_unlocked(&"w1_l2"), "w1_l2 unlocked")
	check(not ProgressionManager.is_level_unlocked(&"w1_boss"), "boss locked until all main levels")
	ProgressionManager.mark_level_complete(&"w1_l2", 10.0)
	ProgressionManager.mark_level_complete(&"w1_l3", 10.0)
	check(ProgressionManager.is_level_unlocked(&"w1_boss"), "boss unlocked")
	check(not ProgressionManager.is_world_unlocked(&"candy"), "world 2 locked")
	ProgressionManager.restore_core(&"workshop")
	check(ProgressionManager.is_world_unlocked(&"candy"), "world 2 unlocked by core")
	check(not ProgressionManager.is_level_unlocked(&"w1_challenge"), "challenge needs tickets")
	for i: int in 3:
		ProgressionManager.collect(&"ticket", "w1_l1:ticket_%d" % (i + 1))
	check(ProgressionManager.is_level_unlocked(&"w1_challenge"), "challenge unlocked with 3 tickets")
	check(not ProgressionManager.is_level_unlocked(&"finale"), "finale locked")


func test_abilities_order() -> void:
	# Every level's required abilities are taught at or before that level.
	for id: StringName in LevelCatalog.LEVELS:
		var avail: Array[StringName] = ProgressionManager.abilities_available_at(id)
		for a: StringName in LevelCatalog.info(id).get("requires", []):
			check(avail.has(a), "%s requires %s which is available" % [id, a])


func test_completion_bounds() -> void:
	before()
	near(ProgressionManager.completion_percent(), 0.0, 0.01, "0% at start")
	for id: StringName in LevelCatalog.main_levels():
		for i: int in 100:
			ProgressionManager.collect(&"spark", "%s:spark_%03d" % [id, i + 1])
		for i: int in 3:
			ProgressionManager.collect(&"ticket", "%s:ticket_%d" % [id, i + 1])
	for id: StringName in LevelCatalog.LEVELS:
		ProgressionManager.mark_level_complete(id, 1.0)
	for w: StringName in LevelCatalog.WORLDS:
		ProgressionManager.restore_core(w)
	for b: StringName in [&"gardening_machine", &"chef_bonbon", &"gravity_inspector", &"captain_carousel", &"factory_supervisor", &"director_zero"]:
		ProgressionManager.mark_boss_defeated(b)
	near(ProgressionManager.completion_percent(), 100.0, 0.01, "100% when everything is done")
