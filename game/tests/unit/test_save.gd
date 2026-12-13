extends TestCase
## Save system: round trip, atomic backup, corruption detection & recovery,
## migration, deletion, slot summaries.

const SLOT: int = 2


func test_roundtrip() -> void:
	SaveManager.delete_slot(SLOT)
	var d: Dictionary = ProgressionManager.new_state()
	d["collected"] = {"w1_l1:spark_001": "spark"}
	d["playtime"] = 123.0
	check(SaveManager.save_slot(SLOT, d), "save succeeds")
	var back: Dictionary = SaveManager.load_slot(SLOT)
	check(back.get("collected", {}).has("w1_l1:spark_001"), "collected survives")
	near(float(back.get("playtime", 0)), 123.0, 0.01, "playtime survives")
	check(int(back.get("version", 0)) == SaveManager.SAVE_VERSION, "version stamped")


func test_backup_and_corruption_recovery() -> void:
	SaveManager.delete_slot(SLOT)
	var d: Dictionary = ProgressionManager.new_state()
	d["playtime"] = 10.0
	SaveManager.save_slot(SLOT, d)
	d["playtime"] = 20.0
	SaveManager.save_slot(SLOT, d)  # previous becomes backup
	check(FileAccess.file_exists(SaveManager.backup_path(SLOT)), "backup written")
	var f := FileAccess.open(SaveManager.slot_path(SLOT), FileAccess.WRITE)
	f.store_string("{garbage")
	f.close()
	var rec: Dictionary = SaveManager.load_slot(SLOT)
	check(SaveManager.last_load_status == SaveManager.LoadStatus.RECOVERED_FROM_BACKUP, "recovered from backup")
	near(float(rec.get("playtime", 0)), 10.0, 0.01, "backup data used")


func test_checksum_tamper_detected() -> void:
	SaveManager.delete_slot(SLOT)
	SaveManager.save_slot(SLOT, ProgressionManager.new_state())
	var txt: String = FileAccess.get_file_as_string(SaveManager.slot_path(SLOT))
	txt = txt.replace("playtime", "playtimX")
	var f := FileAccess.open(SaveManager.slot_path(SLOT), FileAccess.WRITE)
	f.store_string(txt)
	f.close()
	var d: Dictionary = SaveManager.load_slot(SLOT)
	check(d.is_empty() and SaveManager.last_load_status == SaveManager.LoadStatus.CORRUPT, "tampered save rejected (no backup)")


func test_migration_v1() -> void:
	var v1: Dictionary = {"version": 1, "hub_restored": [true, true, false], "playtime": 5.0}
	var m: Dictionary = SaveManager.migrate(v1)
	check(int(m["version"]) == 2, "upgraded to v2")
	check(int(m.get("hub_stage", -1)) == 2, "hub stage migrated")
	check(m.has("dialogue_flags"), "dialogue flags added")


func test_delete_and_summary() -> void:
	SaveManager.save_slot(SLOT, ProgressionManager.new_state())
	check(bool(SaveManager.slot_summary(SLOT)["exists"]), "summary shows save")
	SaveManager.delete_slot(SLOT)
	check(not SaveManager.has_slot(SLOT), "slot deleted")
	check(not bool(SaveManager.slot_summary(SLOT)["exists"]), "summary empty after delete")


func test_progression_save_load() -> void:
	ProgressionManager.start_new_game(SLOT)
	ProgressionManager.collect(&"ticket", "w2_l1:ticket_1")
	ProgressionManager.restore_core(&"workshop")
	check(ProgressionManager.save_game(), "progression saves")
	ProgressionManager.state = ProgressionManager.new_state()
	check(ProgressionManager.load_game(SLOT), "progression loads")
	check(ProgressionManager.is_collected("w2_l1:ticket_1"), "ticket persisted")
	check(ProgressionManager.has_core(&"workshop"), "core persisted")
	check(ProgressionManager.hub_stage() == 1, "hub stage persisted")
	SaveManager.delete_slot(SLOT)
