extends Node
## Persistent save slots with atomic replacement, a rolling backup, checksum
## based corruption detection, safe fallback and version migration.
## Only serialization lives here; the game state is owned by ProgressionManager.

const SAVE_DIR: String = "user://saves/"
const SLOT_COUNT: int = 3
const SAVE_VERSION: int = 2

enum LoadStatus { OK, EMPTY, RECOVERED_FROM_BACKUP, CORRUPT }

var last_load_status: LoadStatus = LoadStatus.EMPTY


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)


func slot_path(slot: int) -> String:
	return SAVE_DIR + "slot_%d.save" % slot


func backup_path(slot: int) -> String:
	return SAVE_DIR + "slot_%d.bak" % slot


func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot)) or FileAccess.file_exists(backup_path(slot))


## Writes the slot atomically: data -> tmp file -> verify -> previous file becomes backup -> rename.
func save_slot(slot: int, data: Dictionary) -> bool:
	if slot < 0 or slot >= SLOT_COUNT:
		return false
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var payload: Dictionary = data.duplicate(true)
	payload["version"] = SAVE_VERSION
	payload["saved_at"] = Time.get_datetime_string_from_system(false, true)
	var body: String = JSON.stringify(payload)
	var wrapper: Dictionary = {"checksum": body.sha256_text(), "body": body}
	var text: String = JSON.stringify(wrapper)
	var tmp: String = slot_path(slot) + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("Save: cannot open %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(text)
	f.close()
	# Verify what landed on disk before replacing anything.
	if _read_file(tmp).is_empty():
		push_error("Save: verification failed for slot %d" % slot)
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(slot_path(slot)):
		if FileAccess.file_exists(backup_path(slot)):
			DirAccess.remove_absolute(backup_path(slot))
		DirAccess.rename_absolute(slot_path(slot), backup_path(slot))
	var err: Error = DirAccess.rename_absolute(tmp, slot_path(slot))
	return err == OK


## Loads a slot. Falls back to the backup if the main file is corrupt.
func load_slot(slot: int) -> Dictionary:
	var data: Dictionary = _read_file(slot_path(slot))
	if not data.is_empty():
		last_load_status = LoadStatus.OK
		return migrate(data)
	var main_exists: bool = FileAccess.file_exists(slot_path(slot))
	var backup: Dictionary = _read_file(backup_path(slot))
	if not backup.is_empty():
		last_load_status = LoadStatus.RECOVERED_FROM_BACKUP if main_exists else LoadStatus.OK
		if main_exists:
			push_warning("Save slot %d corrupt; recovered from backup." % slot)
		return migrate(backup)
	last_load_status = LoadStatus.CORRUPT if main_exists else LoadStatus.EMPTY
	return {}


func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var text: String = f.get_as_text()
	f.close()
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return {}
	var wrapper: Dictionary = json.data
	if not wrapper.has("body") or not wrapper.has("checksum"):
		return {}
	var body: String = str(wrapper["body"])
	if body.sha256_text() != str(wrapper["checksum"]):
		return {}
	var inner := JSON.new()
	if inner.parse(body) != OK or not inner.data is Dictionary:
		return {}
	return inner.data


## Upgrades older save formats in place.
func migrate(data: Dictionary) -> Dictionary:
	var v: int = int(data.get("version", 1))
	if v < 2:
		# v1 had no dialogue flags and stored hub progress as "hub_restored" bool list.
		if not data.has("dialogue_flags"):
			data["dialogue_flags"] = {}
		if data.has("hub_restored") and data["hub_restored"] is Array:
			data["hub_stage"] = (data["hub_restored"] as Array).count(true)
			data.erase("hub_restored")
		v = 2
	data["version"] = v
	return data


func delete_slot(slot: int) -> void:
	for p: String in [slot_path(slot), backup_path(slot), slot_path(slot) + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


## Lightweight info for the slot selection screen.
func slot_summary(slot: int) -> Dictionary:
	var d: Dictionary = load_slot(slot)
	if d.is_empty():
		return {"exists": false, "corrupt": last_load_status == LoadStatus.CORRUPT}
	return {
		"exists": true,
		"corrupt": false,
		"recovered": last_load_status == LoadStatus.RECOVERED_FROM_BACKUP,
		"playtime": float(d.get("playtime", 0.0)),
		"completion": float(d.get("completion", 0.0)),
		"cores": (d.get("cores", {}) as Dictionary).size(),
		"current_level": str(d.get("current_level", "hub")),
		"saved_at": str(d.get("saved_at", "")),
		"game_completed": bool(d.get("game_completed", false)),
	}
