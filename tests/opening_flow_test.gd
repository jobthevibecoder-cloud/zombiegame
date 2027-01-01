extends Node

var failures: Array[String] = []


func _ready() -> void:
	WorldState.reset_new_game()
	_expect(MissionManager.current_id() == "INTRO_JOB", "new game starts with Job")
	_expect(MissionManager.current_stage() == 0, "opening starts at home search")
	MissionManager.handle_interaction("job_shelter_clue")
	_expect(MissionManager.current_stage() == 0, "shelter cannot skip the home clue")
	MissionManager.handle_interaction("job_home_note")
	_expect(MissionManager.current_stage() == 1, "home note leads to shelter")
	_expect(WorldState.has_flag("job_home_note_read"), "home clue is recorded")
	MissionManager.handle_interaction("job_shelter_clue")
	_expect(MissionManager.current_id() == "MS01_THE_SIREN", "existing missions remain reachable")
	_expect(WorldState.has_flag("job_family_trail"), "family trail is recorded")
	if failures.is_empty():
		print("[PASS] Job opening progression")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)


func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
