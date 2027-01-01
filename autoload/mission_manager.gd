extends Node

signal objective_changed(title: String, description: String)
signal mission_completed(title: String)
signal player_choice_requested(title: String, body: String, choices: Array)
signal mission_message(message: String)

var _flows: Dictionary = {
	"INTRO_JOB": [
		{"title": "Find Your Family", "description": "Look for your household at home. The supermarket may have food and water."},
		{"title": "Find Your Family", "description": "Follow the note to the Roofline Radio shelter."}
	],
	"MS01_THE_SIREN": [
		{"title": "The Siren", "description": "Reach the municipal relay terminal and inspect the damaged control panel."},
		{"title": "The Siren", "description": "Find 1 radio cell and 2 pieces of scrap to prepare a safe bypass."},
		{"title": "The Siren", "description": "Return to the relay terminal and restore a temporary local signal."},
		{"title": "The Siren", "description": "Reach Roofline Radio and find a place to regroup."}
	],
	"MS02_ROOFLINE_RADIO": [
		{"title": "Roofline Radio", "description": "Speak with Mara Dube and learn what the shelter needs."},
		{"title": "Roofline Radio", "description": "Bring the shelter 2 food and 1 medicine."},
		{"title": "Roofline Radio", "description": "Secure the safehouse at the shelter control panel."},
		{"title": "Roofline Radio", "description": "Find Kito and hear what he knows about the city routes."}
	],
	"MS03_MARKET_WITHOUT_DOORS": [
		{"title": "Market Without Doors", "description": "Investigate the supply cache in the Old Port market."},
		{"title": "Market Without Doors", "description": "Your decision has been recorded. Explore the district or continue toward the next lead."}
	]
}

func _ready() -> void:
	call_deferred("refresh_objective")

func current_id() -> String:
	return str(WorldState.mission_state.get("current_id", "MS01_THE_SIREN"))

func current_stage() -> int:
	return int(WorldState.mission_state.get("stage", 0))

func current_objective() -> Dictionary:
	var id := current_id()
	var flow: Array = _flows.get(id, [])
	if flow.is_empty():
		var fallback := GameData.get_mission(id)
		return {"title": fallback.get("title", "Explore"), "description": "Explore Mawimbi and respond to the situation around you."}
	return flow[clampi(current_stage(), 0, flow.size() - 1)]

func refresh_objective() -> void:
	var objective := current_objective()
	objective_changed.emit(str(objective.get("title", "Mawimbi")), str(objective.get("description", "Explore the district.")))

func _set_stage(value: int) -> void:
	WorldState.mission_state["stage"] = value
	refresh_objective()
	WorldState.changed.emit()

func _complete_current(next_id: String = "") -> void:
	var old_id := current_id()
	var completed: Array = WorldState.mission_state.get("completed", [])
	if not completed.has(old_id):
		completed.append(old_id)
	WorldState.mission_state["completed"] = completed
	var old_mission := GameData.get_mission(old_id)
	if next_id != "":
		WorldState.mission_state["current_id"] = next_id
		WorldState.mission_state["stage"] = 0
	else:
		WorldState.mission_state["current_id"] = "EPILOGUE_FREE_ROAM"
		WorldState.mission_state["stage"] = 0
	WorldState.changed.emit()
	mission_completed.emit("Find Your Family" if old_id == "INTRO_JOB" else str(old_mission.get("title", old_id)))
	refresh_objective()

func handle_interaction(target_id: String) -> void:
	var id := current_id()
	var stage := current_stage()
	match id:
		"INTRO_JOB":
			if stage == 0 and target_id == "job_home_note":
				WorldState.set_flag("job_home_note_read")
				_set_stage(1)
				mission_message.emit("The note names Roofline Radio. Your family left for the shelter.")
			elif stage == 1 and target_id == "job_shelter_clue":
				WorldState.set_flag("job_family_trail")
				_complete_current("MS01_THE_SIREN")
				mission_message.emit("Your family moved on during the evacuation. Ask about their route to Old Port.")
		"MS01_THE_SIREN":
			if stage == 0 and target_id == "relay_terminal":
				WorldState.set_flag("relay_site_inspected")
				_set_stage(1)
				mission_message.emit("The panel is damaged. A radio cell and scrap can keep the signal alive.")
			elif stage == 2 and target_id == "relay_terminal":
				if WorldState.item_count("radio_cell") >= 1 and WorldState.item_count("scrap") >= 2:
					WorldState.consume_item("radio_cell", 1)
					WorldState.consume_item("scrap", 2)
					WorldState.set_flag("relay_site_inspected", true)
					WorldState.set_flag("relay_repaired", true)
					_set_stage(3)
					mission_message.emit("A local signal is back. Something answered from Roofline Radio.")
				else:
					mission_message.emit("The bypass still needs 1 radio cell and 2 scrap.")
			elif stage == 3 and target_id == "radio_station":
				WorldState.set_flag("radio_station_secured")
				_complete_current("MS02_ROOFLINE_RADIO")
				mission_message.emit("Roofline Radio is now your first safe contact.")
			elif target_id == "relay_terminal":
				mission_message.emit("The relay is waiting for the next step. Check your objective.")
		"MS02_ROOFLINE_RADIO":
			if stage == 0 and target_id == "mara_npc":
				WorldState.adjust_relationship("mara_dube", "trust", 5)
				if WorldState.item_count("food") >= 2 and WorldState.item_count("medicine") >= 1:
					_set_stage(2)
					mission_message.emit("You already have the supplies. Secure the safehouse panel.")
				else:
					_set_stage(1)
					mission_message.emit("Mara needs food and medicine before she can secure the shelter.")
			elif stage == 2 and target_id == "safehouse_panel":
				if WorldState.item_count("food") < 2 or WorldState.item_count("medicine") < 1:
					_set_stage(1)
					mission_message.emit("The shelter still needs 2 food and 1 medicine.")
				else:
					WorldState.consume_item("food", 2)
					WorldState.consume_item("medicine", 1)
					WorldState.set_flag("safehouse_secured")
					_set_stage(3)
					mission_message.emit("The shelter is secured. Find Kito near the north street.")
			elif stage == 3 and target_id == "kito_npc":
				WorldState.adjust_relationship("kito_rami", "trust", 5)
				_complete_current("MS03_MARKET_WITHOUT_DOORS")
				mission_message.emit("Kito marked a route to the Old Port market on your map.")
			elif target_id == "mara_npc" or target_id == "kito_npc":
				mission_message.emit("They have nothing new to add until the shelter's needs are met.")
		"MS03_MARKET_WITHOUT_DOORS":
			if stage == 0 and target_id == "market_cache":
				player_choice_requested.emit(
					"The Price of a Tin",
					"A small group is arguing over the last sealed supplies. Mara's people could use them, but you may need them on the road.",
					[
						{"id": "share", "label": "Share the supplies with the shelter"},
						{"id": "keep", "label": "Keep the supplies for the journey"},
						{"id": "mediate", "label": "Try to divide them fairly"}
					]
				)
			elif target_id == "market_cache":
				mission_message.emit("The market dispute has already been resolved.")
		_:
			if target_id == "radio_station":
				mission_message.emit("The shelter is a safe place to rest. The city still needs you.")

func choose_market(choice_id: String) -> void:
	if current_id() != "MS03_MARKET_WITHOUT_DOORS" or current_stage() != 0:
		return
	match choice_id:
		"share":
			WorldState.adjust_relationship("mara_dube", "trust", 12)
			WorldState.district_state["kijani_ward"]["food"] = int(WorldState.district_state["kijani_ward"].get("food", 0)) + 2
			mission_message.emit("The shelter will remember that you shared what you found.")
		"keep":
			WorldState.add_item("food", 2)
			WorldState.adjust_relationship("mara_dube", "trust", -4)
			mission_message.emit("You kept the supplies. The road ahead will be easier, but trust is harder to earn.")
		"mediate":
			WorldState.adjust_relationship("mara_dube", "respect", 8)
			WorldState.add_item("food", 1)
			mission_message.emit("You split the supplies and avoided a fight.")
	WorldState.set_flag("market_crisis_resolved")
	_set_stage(1)
	_complete_current()

func on_item_collected(_item_id: String) -> void:
	if current_id() == "MS01_THE_SIREN" and current_stage() == 1:
		if WorldState.item_count("radio_cell") >= 1 and WorldState.item_count("scrap") >= 2:
			_set_stage(2)
			mission_message.emit("You have the parts. Return to the municipal relay terminal.")
	elif current_id() == "MS02_ROOFLINE_RADIO" and current_stage() == 1:
		if WorldState.item_count("food") >= 2 and WorldState.item_count("medicine") >= 1:
			_set_stage(2)
			mission_message.emit("The supplies are ready. Secure the safehouse panel.")
