extends Node

const MISSION_DB_PATH := "res://data/mission_database.json"
const CHARACTER_DB_PATH := "res://data/characters.json"
var mission_database: Dictionary = {}
var character_database: Dictionary = {}
var load_errors: Array[String] = []

func _ready() -> void:
	mission_database = _read_json(MISSION_DB_PATH)
	character_database = _read_json(CHARACTER_DB_PATH)

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		load_errors.append("Missing data file: %s" % path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		load_errors.append("Could not read data file: %s" % path)
		return {}
	var result = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(result) != TYPE_DICTIONARY:
		load_errors.append("Invalid JSON object: %s" % path)
		return {}
	return result

func get_mission(mission_id: String) -> Dictionary:
	for mission in mission_database.get("main_missions", []):
		if mission.get("id", "") == mission_id:
			return mission
	for mission in mission_database.get("side_missions", []):
		if mission.get("id", "") == mission_id:
			return mission
	return {}

func get_event(event_id: String) -> Dictionary:
	for event in mission_database.get("dynamic_events", []):
		if event.get("id", "") == event_id:
			return event
	return {}
