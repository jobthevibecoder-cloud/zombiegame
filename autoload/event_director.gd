extends Node

signal event_started(event_id: String, title: String, description: String, variations: Array, responses: Array)
signal event_resolved(message: String)

var elapsed: float = 0.0
var next_event_at: float = 72.0
var active_event_id: String = ""
var random := RandomNumberGenerator.new()

func _ready() -> void:
	random.randomize()

func set_seed(seed_value: int) -> void:
	## Deterministic seed for repeatable debug scenarios.
	random.seed = seed_value

func _process(delta: float) -> void:
	if get_tree().paused or active_event_id != "":
		return
	var game := get_tree().current_scene
	if game == null or not game.has_method("is_game_active") or not game.is_game_active():
		return
	elapsed += delta
	if elapsed >= next_event_at:
		_start_random_event()

func _start_random_event() -> void:
	var all_events: Array = GameData.mission_database.get("dynamic_events", [])
	var eligible: Array = []
	var total_weight := 0.0
	for event in all_events:
		if typeof(event) != TYPE_DICTIONARY or not _is_event_eligible(event):
			continue
		var weight := maxf(0.0, float(event.get("trigger", {}).get("base_weight", 1.0)))
		if weight <= 0.0:
			continue
		eligible.append({"event": event, "weight": weight})
		total_weight += weight
	if eligible.is_empty() or total_weight <= 0.0:
		# Recheck soon. Location, time and player choices may make an event eligible later.
		next_event_at = elapsed + 30.0
		return
	var roll := random.randf() * total_weight
	var chosen: Dictionary = eligible.back()["event"]
	for entry in eligible:
		roll -= float(entry["weight"])
		if roll <= 0.0:
			chosen = entry["event"]
			break
	active_event_id = str(chosen.get("id", ""))
	var title := str(chosen.get("title", "Unexpected encounter"))
	var signals: Array = chosen.get("player_signals", [])
	var description := "A new situation is unfolding nearby."
	if not signals.is_empty():
		description += " You notice: " + str(signals[random.randi_range(0, signals.size() - 1)]).replace("_", " ") + "."
	WorldState.event_state["last_event_unix"] = Time.get_unix_time_from_system()
	event_started.emit(active_event_id, title, description, chosen.get("variations", []), chosen.get("player_responses", []))

func _is_event_eligible(event: Dictionary) -> bool:
	var event_id := str(event.get("id", ""))
	if event_id.is_empty():
		return false
	var trigger: Dictionary = event.get("trigger", {})
	var eligibility: Dictionary = event.get("eligibility", {})
	var occurrences: Dictionary = WorldState.event_state.get("occurrences", {})
	var last_occurrences: Dictionary = WorldState.event_state.get("last_occurrence_game_minutes", {})
	var occurrence_count := int(occurrences.get(event_id, 0))
	var max_per_save := int(eligibility.get("max_per_save", 1))
	# In narrative data, zero explicitly means repeatable/unlimited.
	if max_per_save > 0 and occurrence_count >= max_per_save:
		return false
	var requires_flags: Array = eligibility.get("requires_flags", [])
	for required_flag in requires_flags:
		if not WorldState.has_flag(str(required_flag)):
			return false
	var excludes_flags: Array = eligibility.get("excludes_flags", [])
	for excluded_flag in excludes_flags:
		if WorldState.has_flag(str(excluded_flag)):
			return false
	var cooldown := float(eligibility.get("cooldown_minutes", 0.0))
	var last_time := float(last_occurrences.get(event_id, -999999.0))
	if WorldState.world_elapsed_minutes - last_time < cooldown:
		return false
	if not _time_window_matches(trigger.get("time_window", [])):
		return false
	var weather_any: Array = trigger.get("weather_any", [])
	if not weather_any.is_empty() and not weather_any.has("all") and not weather_any.has(WorldState.weather_state):
		return false
	var current_district := _current_district()
	var district_pool: Array = event.get("district_pool", [])
	if not _district_pool_matches(district_pool, current_district):
		return false
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player != null:
		var distance_limit := float(trigger.get("distance_m", 999999.0))
		if player.global_position.distance_to(_district_anchor(current_district)) > distance_limit:
			return false
	if not _specific_trigger_conditions_match(trigger, player):
		return false
	return true

func _district_pool_matches(pool: Array, current_district: String) -> bool:
	if pool.is_empty() or pool.has("all"):
		return true
	if pool.has(current_district):
		return true
	if pool.has("safehouse_districts"):
		return _safehouse_district_ids().has(current_district.to_snake_case())
	return false

func _safehouse_district_ids() -> Array[String]:
	var result: Array[String] = []
	for district_id in WorldState.district_state.keys():
		var district_data: Dictionary = WorldState.district_state[district_id]
		var explicitly_marked := bool(district_data.get("safehouse", false))
		var story_safehouse := str(district_id) == "kijani_ward" and (WorldState.has_flag("radio_station_secured") or WorldState.has_flag("safehouse_secured"))
		if explicitly_marked or story_safehouse:
			result.append(str(district_id))
	return result

func _specific_trigger_conditions_match(trigger: Dictionary, player: Node3D) -> bool:
	if (trigger.has("noise_threshold") or bool(trigger.get("player_near_window", false))) and player == null:
		return false
	if trigger.has("noise_threshold") and not _noise_trigger_matches(float(trigger.get("noise_threshold", 0.0)), player):
		return false
	if trigger.has("safehouse_power_condition") and not _safehouse_power_matches(str(trigger.get("safehouse_power_condition", ""))):
		return false
	if trigger.has("weather_transition"):
		var transition_age := WorldState.world_elapsed_minutes - WorldState.weather_transition_at_minutes
		if WorldState.last_weather_transition != str(trigger.get("weather_transition", "")) or transition_age < 0.0 or transition_age > 15.0:
			return false
	if bool(trigger.get("safehouse_capacity_available", false)) and not _safehouse_capacity_available():
		return false
	if bool(trigger.get("player_near_window", false)) and not _player_near_event_window(player):
		return false
	return true

func _noise_trigger_matches(threshold: float, player: Node3D) -> bool:
	if not has_meta("last_noise_time") or not has_meta("last_noise_position") or not has_meta("last_noise_radius"):
		return false
	var noise_age := Time.get_ticks_msec() / 1000.0 - float(get_meta("last_noise_time", -999999.0))
	if noise_age < 0.0 or noise_age > 12.0:
		return false
	var noise_radius := float(get_meta("last_noise_radius", 0.0))
	if noise_radius / 30.0 < threshold:
		return false
	var noise_position: Vector3 = get_meta("last_noise_position", Vector3.ZERO)
	return player.global_position.distance_to(noise_position) <= noise_radius + 2.0

func _safehouse_power_matches(condition: String) -> bool:
	if condition != "unstable_or_low_fuel":
		return false
	for district_id in _safehouse_district_ids():
		var district: Dictionary = WorldState.district_state.get(district_id, {})
		var power := str(district.get("power", "unknown"))
		var fuel := float(district.get("fuel_percent", 100.0))
		if power in ["unstable", "low_fuel", "unstable_low_fuel"] or fuel <= 20.0:
			return true
	return false

func _safehouse_capacity_available() -> bool:
	for district_id in _safehouse_district_ids():
		var district: Dictionary = WorldState.district_state.get(district_id, {})
		var survivors := int(district.get("survivors", 0))
		var capacity := int(district.get("safehouse_capacity", 18))
		if survivors < capacity:
			return true
	return false

func _player_near_event_window(player: Node3D) -> bool:
	for marker in get_tree().get_nodes_in_group("event_window"):
		if marker is Node3D and player.global_position.distance_to(marker.global_position) <= 18.0:
			return true
	return false

func _time_window_matches(window: Array) -> bool:
	if window.size() < 2:
		return true
	var start_minute := _parse_clock(str(window[0]))
	var end_minute := _parse_clock(str(window[1]))
	var now_minute := int(WorldState.world_minutes)
	if start_minute <= end_minute:
		return now_minute >= start_minute and now_minute <= end_minute
	# Overnight window, e.g. 18:00 to 05:00.
	return now_minute >= start_minute or now_minute <= end_minute

func _parse_clock(value: String) -> int:
	var parts := value.split(":")
	if parts.size() != 2:
		return 0
	return clampi(int(parts[0]), 0, 23) * 60 + clampi(int(parts[1]), 0, 59)

func _current_district() -> String:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		var position: Vector3 = player.global_position
		if position.z < -14.0 and position.x < -12.0:
			return "Old Port"
	return "Kijani Ward"

func _district_anchor(district: String) -> Vector3:
	match district:
		"Old Port":
			return Vector3(-25.0, 0.0, -25.0)
		"Glass Quarter":
			return Vector3(0.0, 0.0, 5.0)
		"Quarry Belt":
			return Vector3(27.0, 0.0, 19.0)
		_:
			return Vector3(0.0, 0.0, 15.0)

func _change_district_value(district_id: String, field: String, amount: int, minimum: int = 0, maximum: int = 999) -> void:
	var district: Dictionary = WorldState.district_state.get(district_id, {}).duplicate(true)
	district[field] = clampi(int(district.get(field, 0)) + amount, minimum, maximum)
	WorldState.district_state[district_id] = district

func _set_district_value(district_id: String, field: String, value: Variant) -> void:
	var district: Dictionary = WorldState.district_state.get(district_id, {}).duplicate(true)
	district[field] = value
	WorldState.district_state[district_id] = district

func _resolve_event_choice(event_id: String, choice_id: String) -> String:
	match event_id:
		"EV01_ROOFTOP_DISTRESS":
			match choice_id:
				"investigate":
					if random.randf() < 0.68:
						WorldState.set_flag("rooftop_survivor_rescued")
						_change_district_value("kijani_ward", "survivors", 1)
						WorldState.adjust_relationship("mara_dube", "trust", 5)
						return "You reach the rooftop and bring a stranded survivor back toward Kijani Ward."
					_change_district_value("kijani_ward", "threat", 1, 0, 5)
					return "The rooftop is overrun before you can reach it. You escape, but the local threat rises."
				"respond_by_radio":
					WorldState.set_flag("rooftop_radio_contact_made")
					WorldState.adjust_relationship("kito_rami", "trust", 2)
					return "You answer the signal. A survivor confirms a safe route but cannot leave yet."
				"ignore":
					WorldState.set_flag("rooftop_distress_ignored")
					return "The signal fades into the city's noise. You keep moving."
		"EV02_BROKEN_DOWN_VAN":
			match choice_id:
				"repair":
					if WorldState.consume_item("scrap", 1):
						WorldState.set_flag("roadside_van_repaired")
						WorldState.add_item("food", 1)
						return "You repair the van's loose fuel line. The driver shares a meal and a road tip."
					return "You lack the scrap needed to repair the van. The driver wishes you luck."
				"trade":
					if WorldState.consume_item("medicine", 1):
						WorldState.add_item("food", 2)
						WorldState.set_flag("roadside_trader_known")
						return "You trade medicine for food and learn where the road traders gather."
					return "The driver has nothing you can use in exchange."
				"search_and_leave":
					WorldState.add_item("scrap", 1)
					WorldState.set_flag("roadside_van_searched")
					return "You recover a useful tool from the abandoned van and leave quietly."
				"avoid":
					return "You keep your distance. The road is not safe enough to stop."
		"EV03_MARKET_ARGUMENT":
			match choice_id:
				"mediate":
					WorldState.adjust_relationship("mara_dube", "respect", 6)
					WorldState.add_item("food", 1)
					WorldState.set_flag("market_argument_mediated")
					return "You divide the supplies fairly. The group calms down and gives you one ration."
				"offer_resource":
					if WorldState.consume_item("food", 1):
						WorldState.adjust_relationship("mara_dube", "trust", 8)
						WorldState.set_flag("market_argument_supported")
						return "You contribute food to settle the argument. Mara's people will remember it."
					return "You have no food to offer. The argument continues after you leave."
				"support_one_side":
					WorldState.adjust_relationship("mara_dube", "trust", -3)
					WorldState.set_flag("market_argument_side_taken")
					return "You back one side. The dispute stops, but not everyone agrees with you."
				"leave":
					return "You leave the group to settle its own dispute."
		"EV04_NOISE_MIGRATION":
			match choice_id:
				"hide":
					WorldState.set_flag("horde_passed_unnoticed")
					return "You stay low and let the infected drift past without drawing attention."
				"divert":
					_change_district_value("old_port", "threat", -1, 0, 5)
					WorldState.set_flag("horde_diverted")
					return "You pull the horde away from the market road. The alternate street is safer for now."
				"fight":
					_change_district_value("old_port", "threat", 1, 0, 5)
					WorldState.add_item("scrap", 1)
					return "You force a path through the infected, but the noise draws more attention."
				"take_alternate_route":
					WorldState.set_flag("old_port_alternate_route_known")
					return "You avoid the horde and mark a quieter route through the back streets."
		"EV05_GENERATOR_FAILURE":
			match choice_id:
				"repair_now":
					if WorldState.consume_item("scrap", 1):
						_set_district_value("kijani_ward", "power", "stable")
						WorldState.set_flag("kijani_generator_restored")
						return "You replace the burnt connector. Power returns to the nearby shelter."
					return "The generator needs one piece of scrap before it can be repaired."
				"use_spare_part":
					if WorldState.consume_item("radio_cell", 1):
						_set_district_value("kijani_ward", "power", "unstable_backup")
						WorldState.set_flag("kijani_generator_backup")
						return "You rig a temporary backup. The shelter has power, but it will not last."
					return "You do not have a spare cell for the temporary backup."
				"temporarily_reduce_power":
					_set_district_value("kijani_ward", "power", "reduced")
					WorldState.set_flag("kijani_power_reduced")
					return "You shut down non-essential circuits and keep the shelter's critical systems alive."
				"delegate_to_NPC":
					if WorldState.has_flag("safehouse_secured"):
						WorldState.set_flag("generator_repair_delegated")
						return "Mara organizes a repair team while you continue your route."
					return "There is no organized shelter crew to delegate the repair to yet."
		"EV06_STORM_SURGE":
			match choice_id:
				"use_high_route":
					WorldState.set_flag("coastal_high_route_known")
					return "You mark the raised road. It should remain passable while the lower streets flood."
				"secure_boat":
					if WorldState.consume_item("scrap", 1):
						WorldState.set_flag("coastal_boat_prepared")
						return "You reinforce a small boat and secure it above the surge line."
					return "You need one piece of scrap to secure the boat properly."
				"help_nearby_residents":
					_change_district_value("kijani_ward", "survivors", 2)
					WorldState.adjust_relationship("mara_dube", "trust", 4)
					WorldState.set_flag("storm_residents_helped")
					return "You guide two residents to higher ground before the water rises."
				"wait_out_storm":
					WorldState.set_flag("storm_waited_out")
					return "You wait in shelter until the worst of the surge passes. Some low routes are now inaccessible."
		"EV07_ROVER_TRADE":
			match choice_id:
				"trade":
					if WorldState.consume_item("scrap", 1):
						WorldState.add_item("food", 2)
						WorldState.set_flag("rover_trader_known")
						return "You trade scrap for two sealed rations and learn the trader's route."
					return "The rover will only trade for a useful part."
				"share_information":
					WorldState.adjust_relationship("kito_rami", "trust", 3)
					WorldState.set_flag("rover_information_shared")
					return "You exchange route notes. The rover marks a quieter crossing on your map."
				"ask_for_route":
					WorldState.set_flag("coastal_route_opened")
					return "The rover shows you a coastal route that avoids the main road."
				"decline":
					return "You decline the trade and let the rover pass."
		"EV08_MISSING_CHILD_CLUE":
			match choice_id:
				"follow_clues":
					WorldState.set_flag("missing_child_clue_found")
					if random.randf() < 0.55:
						_change_district_value("kijani_ward", "survivors", 1)
						WorldState.adjust_relationship("mara_dube", "trust", 6)
						WorldState.set_flag("missing_child_rescued")
						return "The chalk marks lead you to a safe room. A child is reunited with nearby residents."
					return "The trail ends at an abandoned flat. You find a keepsake, but no sign of the child."
				"ask_neighbours":
					WorldState.set_flag("missing_child_neighbours_asked")
					return "Neighbours remember seeing someone heading toward the old clinic."
				"share_radio_alert":
					WorldState.set_flag("missing_child_radio_alert")
					return "You broadcast a description across the local radio loop."
				"decline":
					return "You decide not to follow the marks. The clue remains where you found it."
		"EV09_ABANDONED_AMBULANCE":
			match choice_id:
				"search_vehicle":
					WorldState.add_item("medicine", 1)
					WorldState.set_flag("ambulance_evidence_found")
					return "You search the ambulance and recover a sealed medical kit and an incident note."
				"tow_or_repair":
					WorldState.add_item("scrap", 2)
					WorldState.set_flag("ambulance_parts_recovered")
					return "The vehicle cannot be moved, but you salvage two useful parts."
				"leave_supplies_for_others":
					if WorldState.consume_item("food", 1):
						WorldState.adjust_relationship("mara_dube", "respect", 4)
						WorldState.set_flag("ambulance_supplies_left")
						return "You leave food with a note for other survivors to find."
					return "You have no food to leave, but mark the ambulance for other survivors."
				"leave":
					return "You leave the ambulance untouched."
		"EV10_SAFEHOUSE_VISITOR":
			match choice_id:
				"admit":
					_change_district_value("kijani_ward", "survivors", 1)
					WorldState.set_flag("safehouse_visitor_admitted")
					WorldState.adjust_relationship("mara_dube", "trust", 4)
					return "You make room for one more person. The shelter becomes more crowded, but safer together."
				"trade_then_decline":
					if WorldState.consume_item("water", 1):
						WorldState.add_item("scrap", 1)
						return "You trade a bottle of water for a spare part, then direct the visitor elsewhere."
					return "You cannot spare water for a trade. The visitor moves on."
				"refer_to_another_shelter":
					WorldState.set_flag("safehouse_visitor_referred")
					return "You share directions to another shelter with available capacity."
				"decline":
					return "You decline the request. The visitor leaves without a confrontation."
		"EV11_DARK_WINDOW":
			match choice_id:
				"observe":
					WorldState.set_flag("dark_window_observed")
					return "You watch from cover. A light moves through the upper floor, then disappears."
				"investigate":
					WorldState.set_flag("dark_window_clue_found")
					WorldState.add_item("scrap", 1)
					return "You investigate the building and find a marked maintenance access and a useful tool."
				"mark_location":
					WorldState.set_flag("dark_window_location_marked")
					return "You mark the building on your map for a later visit."
				"continue":
					return "You continue through the district. The movement behind the glass remains unexplained."
		"EV12_ROADBLOCK_ARGUMENT":
			match choice_id:
				"negotiate":
					WorldState.set_flag("roadblock_negotiated")
					WorldState.adjust_relationship("kito_rami", "respect", 3)
					return "You broker a temporary passage. The road is open while both groups keep their distance."
				"help_clear":
					WorldState.set_flag("roadblock_cleared")
					_change_district_value("old_port", "threat", -1, 0, 5)
					return "You help move the debris. The road opens and the noise draws infected away from the crossing."
				"take_alternate_route":
					WorldState.set_flag("roadblock_alternate_route_known")
					return "You find a service lane that bypasses the argument entirely."
				"force_entry":
					WorldState.set_flag("roadblock_forced")
					_change_district_value("old_port", "threat", 1, 0, 5)
					WorldState.adjust_relationship("kito_rami", "trust", -3)
					return "You force a passage through the barricade. The route opens, but the district becomes louder and more dangerous."
	return "The encounter resolves without a clear outcome."

func resolve_active(choice_id: String) -> void:
	if active_event_id == "":
		return
	var event_id := active_event_id
	var event_data := GameData.get_event(event_id)
	var message := _resolve_event_choice(event_id, choice_id)
	var eligibility: Dictionary = event_data.get("eligibility", {})
	var occurrences: Dictionary = WorldState.event_state.get("occurrences", {})
	var next_count := int(occurrences.get(event_id, 0)) + 1
	occurrences[event_id] = next_count
	WorldState.event_state["occurrences"] = occurrences
	var last_occurrences: Dictionary = WorldState.event_state.get("last_occurrence_game_minutes", {})
	last_occurrences[event_id] = WorldState.world_elapsed_minutes
	WorldState.event_state["last_occurrence_game_minutes"] = last_occurrences
	var max_per_save := int(eligibility.get("max_per_save", 1))
	if max_per_save > 0 and next_count >= max_per_save:
		WorldState.set_flag(event_id + "_completed")
	var completed: Array = WorldState.event_state.get("completed", [])
	if not completed.has(event_id):
		completed.append(event_id)
	WorldState.event_state["completed"] = completed
	active_event_id = ""
	elapsed = 0.0
	next_event_at = random.randf_range(75.0, 115.0)
	event_resolved.emit(message)
	WorldState.changed.emit()

func emit_noise(position: Vector3, radius: float, source: String = "player") -> void:
	# Infected AI and the event director read a local, short-lived stimulus.
	set_meta("last_noise_position", position)
	set_meta("last_noise_radius", radius)
	set_meta("last_noise_time", Time.get_ticks_msec() / 1000.0)
	set_meta("last_noise_source", source)
	# Loud actions accelerate the scheduler so their event window is not missed
	# by the normal ambient-event interval.
	if radius / 30.0 >= 0.75 and active_event_id.is_empty():
		next_event_at = minf(next_event_at, elapsed + 0.35)
