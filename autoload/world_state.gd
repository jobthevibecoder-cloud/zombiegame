extends Node

signal changed
signal notification(message: String)

const SAVE_PATH := "user://siren_zero_save.json"
const BACKUP_PATH := "user://siren_zero_save.bak"
const TEMP_PATH := "user://siren_zero_save.tmp"
const SAVE_VERSION := 3

var _save_path: String = SAVE_PATH
var _backup_path: String = BACKUP_PATH
var _temp_path: String = TEMP_PATH

var flags: Dictionary = {}
var inventory: Dictionary = {"scrap": 0, "radio_cell": 0, "food": 0, "medicine": 0, "water": 0}
var relationships: Dictionary = {}
var district_state: Dictionary = {
	"kijani_ward": {"threat": 1, "food": 3, "power": "unstable", "water": "available", "survivors": 12},
	"old_port": {"threat": 2, "food": 2, "power": "offline", "water": "available", "survivors": 7}
}
var mission_state: Dictionary = {"current_id": "MS01_THE_SIREN", "stage": 0, "completed": []}
var event_state: Dictionary = {"completed": [], "last_event_unix": 0, "occurrences": {}, "last_occurrence_game_minutes": {}}
var player_state: Dictionary = {"position": [0.0, 0.0, 23.0], "health": 100.0, "stamina": 100.0, "hunger": 100.0, "thirst": 100.0}
var world_minutes: float = 8.0 * 60.0
var world_elapsed_minutes: float = 0.0
var weather_state: String = "clear"
var last_weather_transition: String = ""
var weather_transition_at_minutes: float = -999999.0

func _ready() -> void:
	_configure_qa_save_paths()
	load_game()

func _absolute_save_path(path: String) -> String:
	return path if path.is_absolute_path() else ProjectSettings.globalize_path(path)

func _configure_qa_save_paths() -> void:
	# Autopilot runs get an isolated save folder so reset/new-game scenarios
	# can never touch the player's normal user:// save.
	for argument in OS.get_cmdline_user_args():
		if str(argument).begins_with("--qa-dir="):
			var qa_directory := str(argument).trim_prefix("--qa-dir=")
			if qa_directory.is_empty():
				continue
			var absolute_qa_directory := qa_directory if qa_directory.is_absolute_path() else ProjectSettings.globalize_path(qa_directory)
			var make_directory_error := DirAccess.make_dir_recursive_absolute(absolute_qa_directory)
			if make_directory_error != OK and make_directory_error != ERR_ALREADY_EXISTS:
				push_error("Could not create QA save directory: " + absolute_qa_directory)
				return
			_save_path = absolute_qa_directory.path_join("siren_zero_save.json")
			_backup_path = absolute_qa_directory.path_join("siren_zero_save.bak")
			_temp_path = absolute_qa_directory.path_join("siren_zero_save.tmp")
			return

func set_flag(key: String, value: Variant = true) -> void:
	flags[key] = value
	changed.emit()

func has_flag(key: String) -> bool:
	return bool(flags.get(key, false))

func add_item(item_id: String, amount: int = 1) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + amount
	changed.emit()
	notification.emit("+%d %s" % [amount, item_id.replace("_", " ").capitalize()])

func consume_item(item_id: String, amount: int = 1) -> bool:
	var current := int(inventory.get(item_id, 0))
	if current < amount:
		return false
	inventory[item_id] = current - amount
	changed.emit()
	return true

func item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))

func adjust_relationship(character_id: String, axis: String, amount: int) -> void:
	if not relationships.has(character_id):
		relationships[character_id] = {"trust": 0, "respect": 0, "fear": 0, "obligation": 0}
	var relation: Dictionary = relationships[character_id]
	relation[axis] = clampi(int(relation.get(axis, 0)) + amount, -100, 100)
	relationships[character_id] = relation
	changed.emit()

func advance_time(minutes: float) -> void:
	world_elapsed_minutes += maxf(0.0, minutes)
	world_minutes = fmod(world_minutes + maxf(0.0, minutes), 24.0 * 60.0)
	changed.emit()

func set_weather_state(next_state: String, transition_id: String = "") -> void:
	if next_state == weather_state and transition_id.is_empty():
		return
	weather_state = next_state
	if not transition_id.is_empty():
		last_weather_transition = transition_id
		weather_transition_at_minutes = world_elapsed_minutes
	changed.emit()

func get_clock_text() -> String:
	var hours := int(world_minutes / 60.0)
	var minutes := int(world_minutes) % 60
	return "%02d:%02d" % [hours, minutes]

func save_game(position: Vector3, player_values: Dictionary = {}) -> void:
	player_state["position"] = [position.x, position.y, position.z]
	for key in player_values:
		player_state[key] = player_values[key]
	var data := {
		"version": SAVE_VERSION,
		"flags": flags,
		"inventory": inventory,
		"relationships": relationships,
		"district_state": district_state,
		"mission_state": mission_state,
		"event_state": event_state,
		"player_state": player_state,
		"world_minutes": world_minutes,
		"world_elapsed_minutes": world_elapsed_minutes,
		"weather_state": weather_state,
		"last_weather_transition": last_weather_transition,
		"weather_transition_at_minutes": weather_transition_at_minutes
	}
	var file := FileAccess.open(_temp_path, FileAccess.WRITE)
	if file == null:
		notification.emit("Save failed: could not create temporary save file.")
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	file.close()
	var absolute_save := _absolute_save_path(_save_path)
	var absolute_backup := _absolute_save_path(_backup_path)
	var absolute_temp := _absolute_save_path(_temp_path)
	if FileAccess.file_exists(_backup_path):
		var remove_backup_error := DirAccess.remove_absolute(absolute_backup)
		if remove_backup_error != OK:
			DirAccess.remove_absolute(absolute_temp)
			notification.emit("Save failed: could not rotate the previous backup.")
			return
	if FileAccess.file_exists(_save_path):
		var backup_error := DirAccess.rename_absolute(absolute_save, absolute_backup)
		if backup_error != OK:
			DirAccess.remove_absolute(absolute_temp)
			notification.emit("Save failed: could not preserve the previous save.")
			return
	var commit_error := DirAccess.rename_absolute(absolute_temp, absolute_save)
	if commit_error != OK:
		if FileAccess.file_exists(_backup_path) and not FileAccess.file_exists(_save_path):
			DirAccess.rename_absolute(absolute_backup, absolute_save)
		notification.emit("Save failed: could not finalize the new save.")
		return
	# Renaming the temporary file happens after FileAccess closes.
	# Request a Web filesystem sync after the final name is in place.
	_web_save_storage("write", JSON.stringify(data))
	_sync_web_filesystem()
	notification.emit("Game saved.")

func _web_save_storage(operation: String, payload: String = "") -> Variant:
	if not OS.has_feature("web") or not Engine.has_singleton("JavaScriptBridge"):
		return null
	# Keep a small synchronous copy because Web filesystem persistence can finish
	# after the browser has already started navigating away.
	var action := "return localStorage.getItem(key)"
	if operation == "write":
		action = "localStorage.setItem(key, " + JSON.stringify(payload) + "); return true"
	elif operation == "clear":
		action = "localStorage.removeItem(key); return true"
	var script := "(() => { try { const key = 'siren-zero-save:' + location.pathname; " + action + "; } catch (e) { return null; } })()"
	return Engine.get_singleton("JavaScriptBridge").call("eval", script, true)

func _sync_web_filesystem() -> void:
	if OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		Engine.get_singleton("JavaScriptBridge").call("force_fs_sync")

func _read_save_data(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed

func _migrate_save_data(data: Dictionary, from_version: int) -> Dictionary:
	var migrated := data.duplicate(true)
	if from_version <= 1:
		var old_event_state: Variant = migrated.get("event_state", {})
		if typeof(old_event_state) != TYPE_DICTIONARY:
			old_event_state = {}
		old_event_state["completed"] = old_event_state.get("completed", [])
		old_event_state["last_event_unix"] = old_event_state.get("last_event_unix", 0)
		old_event_state["occurrences"] = old_event_state.get("occurrences", {})
		old_event_state["last_occurrence_game_minutes"] = old_event_state.get("last_occurrence_game_minutes", {})
		migrated["event_state"] = old_event_state
		migrated["world_elapsed_minutes"] = float(migrated.get("world_elapsed_minutes", 0.0))
		migrated["weather_state"] = str(migrated.get("weather_state", "clear"))
	if from_version <= 2:
		migrated["last_weather_transition"] = str(migrated.get("last_weather_transition", ""))
		migrated["weather_transition_at_minutes"] = float(migrated.get("weather_transition_at_minutes", -999999.0))
	migrated["version"] = SAVE_VERSION
	return migrated

func load_game() -> bool:
	var parsed: Dictionary = {}
	var web_data: Variant = _web_save_storage("read")
	if web_data is String and not web_data.is_empty():
		var decoded: Variant = JSON.parse_string(web_data)
		if decoded is Dictionary:
			parsed = decoded
	if parsed.is_empty():
		parsed = _read_save_data(_save_path)
	if parsed.is_empty():
		parsed = _read_save_data(_backup_path)
	if parsed.is_empty():
		return false
	var version := int(parsed.get("version", 1))
	if version < 1 or version > SAVE_VERSION:
		notification.emit("Save failed: this save version is not supported.")
		return false
	parsed = _migrate_save_data(parsed, version)
	flags = parsed.get("flags", {}) if typeof(parsed.get("flags", {})) == TYPE_DICTIONARY else {}
	inventory = parsed.get("inventory", inventory) if typeof(parsed.get("inventory", inventory)) == TYPE_DICTIONARY else inventory
	relationships = parsed.get("relationships", {}) if typeof(parsed.get("relationships", {})) == TYPE_DICTIONARY else {}
	district_state = parsed.get("district_state", district_state) if typeof(parsed.get("district_state", district_state)) == TYPE_DICTIONARY else district_state
	mission_state = parsed.get("mission_state", mission_state) if typeof(parsed.get("mission_state", mission_state)) == TYPE_DICTIONARY else mission_state
	event_state = parsed.get("event_state", event_state) if typeof(parsed.get("event_state", event_state)) == TYPE_DICTIONARY else event_state
	event_state["occurrences"] = event_state.get("occurrences", {})
	event_state["last_occurrence_game_minutes"] = event_state.get("last_occurrence_game_minutes", {})
	player_state = parsed.get("player_state", player_state) if typeof(parsed.get("player_state", player_state)) == TYPE_DICTIONARY else player_state
	world_minutes = float(parsed.get("world_minutes", world_minutes))
	world_elapsed_minutes = float(parsed.get("world_elapsed_minutes", world_elapsed_minutes))
	weather_state = str(parsed.get("weather_state", weather_state))
	last_weather_transition = str(parsed.get("last_weather_transition", last_weather_transition))
	weather_transition_at_minutes = float(parsed.get("weather_transition_at_minutes", weather_transition_at_minutes))
	changed.emit()
	return true

func has_save() -> bool:
	var web_data: Variant = _web_save_storage("read")
	return (web_data is String and not web_data.is_empty()) or FileAccess.file_exists(_save_path) or FileAccess.file_exists(_backup_path)

func reset_new_game() -> void:
	flags.clear()
	inventory = {"scrap": 0, "radio_cell": 0, "food": 0, "medicine": 0, "water": 0}
	relationships.clear()
	mission_state = {"current_id": "MS01_THE_SIREN", "stage": 0, "completed": []}
	event_state = {"completed": [], "last_event_unix": 0, "occurrences": {}, "last_occurrence_game_minutes": {}}
	player_state = {"position": [0.0, 0.0, 23.0], "health": 100.0, "stamina": 100.0, "hunger": 100.0, "thirst": 100.0}
	world_minutes = 8.0 * 60.0
	world_elapsed_minutes = 0.0
	weather_state = "clear"
	last_weather_transition = ""
	weather_transition_at_minutes = -999999.0
	district_state = {
		"kijani_ward": {"threat": 1, "food": 3, "power": "unstable", "water": "available", "survivors": 12},
		"old_port": {"threat": 2, "food": 2, "power": "offline", "water": "available", "survivors": 7}
	}
	for path in [_save_path, _backup_path, _temp_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(_absolute_save_path(path))
	_web_save_storage("clear")
	_sync_web_filesystem()
	changed.emit()
