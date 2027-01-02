extends Node3D

const PLAYER_SCENE := preload("res://scenes/player.tscn")
const WORLD_SCRIPT := preload("res://scripts/world_generator.gd")
const INFECTED_SCRIPT := preload("res://scripts/infected.gd")
const HUD_SCRIPT := preload("res://scripts/hud.gd")
const QA_BRIDGE_SCRIPT := preload("res://qa/autopilot_bridge.gd")

var _restarting := false
var menu_camera: Camera3D
var world: Node3D
var player: CharacterBody3D
var hud: CanvasLayer
var game_active: bool = false
var paused: bool = false
var _clock_timer: float = 0.0
var _current_event: String = ""
var pending_market_choice: bool = false
var quality_level: String = "balanced"

func _ready() -> void:
	add_to_group("game_root")
	if OS.has_feature("web"):
		quality_level = "low"
	_build_world()
	_build_player()
	_build_hud()
	_connect_systems()
	_spawn_infected()
	apply_quality(quality_level)
	MissionManager.refresh_objective()
	show_menu()
	if OS.is_debug_build() and (OS.get_cmdline_user_args().has("--qa") or OS.has_feature("qa")):
		var qa_bridge := Node.new()
		qa_bridge.name = "AutopilotBridge"
		qa_bridge.set_script(QA_BRIDGE_SCRIPT)
		add_child(qa_bridge)

func _build_world() -> void:
	if world and is_instance_valid(world):
		world.queue_free()
	world = Node3D.new()
	world.name = "KijaniWard"
	world.set_script(WORLD_SCRIPT)
	add_child(world)
	world.build()
	world.set_quality(quality_level)

func _build_player() -> void:
	if player and is_instance_valid(player):
		player.remove_from_group("player")
		player.queue_free()
	player = PLAYER_SCENE.instantiate()
	player.name = "Job"
	add_child(player)
	player.global_position = Vector3(0, 0.12, 23)
	player.died.connect(_on_player_died)
	player.damage_taken.connect(_on_player_damage_taken)
	player.stats_changed.connect(_on_player_stats_changed)
	player.interaction_focus_changed.connect(_on_interaction_focus_changed)
	var saved_values: Dictionary = WorldState.player_state
	player.apply_save_values(saved_values)
	if world and world.has_method("set_quality"):
		world.set_quality(quality_level)

func _build_hud() -> void:
	hud = HUD_SCRIPT.new()
	add_child(hud)
	hud.menu_start.connect(start_new_game)
	hud.restart_requested.connect(_restart_from_game_over, CONNECT_DEFERRED)
	hud.menu_continue.connect(continue_game)
	hud.menu_quit.connect(get_tree().quit)
	hud.pause_resume.connect(resume_game)
	hud.save_requested.connect(save_game)
	hud.choice_made.connect(_on_choice_made)
	hud.quality_selected.connect(apply_quality)
	hud.supply_requested.connect(_on_supply_requested)
	hud.touch_move_changed.connect(_on_touch_move_changed)
	hud.touch_look_changed.connect(_on_touch_look_changed)
	hud.touch_attack_requested.connect(_on_touch_attack_requested)
	hud.touch_interact_requested.connect(_on_touch_interact_requested)
	hud.touch_sprint_changed.connect(_on_touch_sprint_changed)
	hud.touch_jump_requested.connect(_on_touch_jump_requested)
	hud.touch_pause_requested.connect(toggle_pause)
	hud.touch_journal_requested.connect(_show_journal)
	hud.touch_supply_requested.connect(_on_supply_requested)

func _connect_systems() -> void:
	MissionManager.objective_changed.connect(_on_objective_changed)
	MissionManager.mission_completed.connect(_on_mission_completed)
	MissionManager.mission_message.connect(show_notification)
	MissionManager.player_choice_requested.connect(_on_player_choice_requested)
	WorldState.notification.connect(show_notification)
	WorldState.changed.connect(_refresh_inventory_display)
	EventDirector.event_started.connect(_on_event_started)
	EventDirector.event_resolved.connect(show_notification)

func _spawn_infected() -> void:
	for old_infected in get_tree().get_nodes_in_group("infected"):
		if is_instance_valid(old_infected):
			old_infected.queue_free()
	var positions := [
		Vector3(-23, 0.12, -7),
		Vector3(22, 0.12, -9),
		Vector3(-8, 0.12, 38),
		Vector3(35, 0.12, 36),
		Vector3(-31, 0.12, 14)
	]
	for index in range(positions.size()):
		var infected := CharacterBody3D.new()
		infected.name = "Recalled_%02d" % index
		infected.set_script(INFECTED_SCRIPT)
		infected.set("visual_variant", index % 4)
		infected.position = positions[index]
		add_child(infected)

func show_menu() -> void:
	if not menu_camera:
		menu_camera = Camera3D.new()
		menu_camera.name = "MenuCamera"
		add_child(menu_camera)
		menu_camera.position = Vector3(2.4, 2.7, 34.0)
		menu_camera.look_at(Vector3(-1.5, 2.1, -18.0))
		menu_camera.fov = 68.0
	menu_camera.make_current()
	game_active = false
	paused = false
	get_tree().paused = false
	if player:
		player.deactivate()
	if hud:
		hud.show_menu(WorldState.has_save())

func start_new_game() -> void:
	WorldState.reset_new_game()
	EventDirector.elapsed = 0.0
	EventDirector.active_event_id = ""
	EventDirector.next_event_at = 72.0
	_build_world()
	_build_player()
	_spawn_infected()
	MissionManager.refresh_objective()
	game_active = true
	paused = false
	get_tree().paused = false
	hud.close_settings()
	hud.show_game()
	player.activate([0.0, 0.12, 23.0])
	_on_player_stats_changed(player.health, player.stamina, player.hunger, player.thirst)
	show_notification("LAST BROADCAST  /  Emergency operation in the district. Signal lost.")

func continue_game() -> void:
	if not WorldState.load_game():
		start_new_game()
		return
	# Older versions could save the player at zero health on death.
	if float(WorldState.player_state.get("health", 100.0)) <= 0.0:
		WorldState.player_state["health"] = 100.0
		WorldState.player_state["position"] = [0.0, 0.12, 23.0]
	game_active = true
	paused = false
	get_tree().paused = false
	if player:
		player.apply_save_values(WorldState.player_state)
		player.activate(WorldState.player_state.get("position", [0.0, 0.12, 23.0]))
	hud.close_settings()
	hud.show_game()
	MissionManager.refresh_objective()
	_on_player_stats_changed(player.health, player.stamina, player.hunger, player.thirst)
	show_notification("Welcome back to Mawimbi.")

func is_game_active() -> bool:
	return game_active and not paused

func _process(delta: float) -> void:
	if not game_active or paused:
		return
	_clock_timer += delta
	if _clock_timer >= 0.35:
		_clock_timer = 0.0
		hud.update_clock(WorldState.get_clock_text(), _get_location_name())
		_refresh_inventory_display()

func _get_location_name() -> String:
	var position := player.global_position
	if position.z < -14.0 and position.x < -12.0:
		return "OLD PORT MARKET"
	if position.z < -18.0 and absf(position.x) < 13.0:
		return "ROOFLINE RADIO"
	if position.x > 17.0 and position.z > 8.0:
		return "PUMP STATION"
	return "KIJANI WARD"

func _on_objective_changed(title: String, description: String) -> void:
	if hud:
		hud.update_objective(title, description)

func _on_mission_completed(title: String) -> void:
	show_notification("MISSION COMPLETE  /  " + title)
	save_game()

func _on_player_choice_requested(title: String, body: String, choices: Array) -> void:
	pending_market_choice = true
	hud.show_dialogue(title, body, choices)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_event_started(event_id: String, title: String, description: String, variations: Array, responses: Array) -> void:
	_current_event = event_id
	var variation_text := ""
	if not variations.is_empty():
		variation_text = " Possible situation: " + str(variations[EventDirector.random.randi_range(0, variations.size() - 1)]).replace("_", " ") + "."
	hud.show_event(title, description + variation_text, responses)
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _on_choice_made(choice_id: String) -> void:
	get_tree().paused = false
	paused = false
	if EventDirector.active_event_id != "":
		EventDirector.resolve_active(choice_id)
		_current_event = ""
		_set_game_pointer_mode()
		return
	if pending_market_choice:
		pending_market_choice = false
		MissionManager.choose_market(choice_id)
		_set_game_pointer_mode()
		return
	match choice_id:
		"save_and_menu":
			save_game()
			show_menu()
		"cancel":
			resume_game()
		_:
			_set_game_pointer_mode()

func _set_game_pointer_mode() -> void:
	var touch_device := DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if touch_device else Input.MOUSE_MODE_CAPTURED

func handle_interaction(target_id: String) -> void:
	if not game_active or paused:
		return
	if target_id == "home_photo":
		hud.show_dialogue("FAMILY PHOTOGRAPH", "A photograph of the household sits beside the radio. Someone packed in a hurry.", [{"id": "continue", "label": "Continue"}])
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if target_id in ["job_supermarket", "market_water_shelf", "market_back_stock"]:
		_search_market_shelf(target_id)
		return
	if target_id == "job_home_note" or target_id == "job_shelter_clue":
		var relevant := (target_id == "job_home_note" and MissionManager.current_id() == "INTRO_JOB" and MissionManager.current_stage() == 0) or (target_id == "job_shelter_clue" and MissionManager.current_id() == "INTRO_JOB" and MissionManager.current_stage() == 1)
		if relevant:
			MissionManager.handle_interaction(target_id)
			var note := "We went to Roofline Radio shelter. Follow us there. Stay safe, Job." if target_id == "job_home_note" else "Your family left with an evacuation group. Someone here heard they headed toward Old Port."
			hud.show_dialogue("HANDWRITTEN NOTE" if target_id == "job_home_note" else "SHELTER RECORD", note, [{"id": "continue", "label": "Continue"}])
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			show_notification("There is nothing new to read here.")
		return
	if target_id == "pump_panel":
		if not WorldState.has_flag("pump_station_restored"):
			WorldState.set_flag("pump_station_restored")
			WorldState.district_state["kijani_ward"]["water"] = "stable"
			WorldState.add_item("water", 1)
			show_notification("You opened the manual valve and filled one bottle.")
		else:
			show_notification("The pump is running, but the intake is low.")
		return
	if target_id == "radio_station":
		if WorldState.has_flag("radio_station_secured"):
			show_notification("Safehouse secured. Press 1 for food, 2 for water, 3 for medicine.")
		else:
			show_notification("The shelter is exposed. Speak with Mara and secure it.")
	MissionManager.handle_interaction(target_id)
	if target_id == "mara_npc":
		hud.show_dialogue("MARA DUBE", "People are holding on, but the shelter is short on supplies. Bring food and medicine before the next crowd arrives.", [{"id":"continue","label":"I'll find what you need."}])
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif target_id == "kito_npc":
		hud.show_dialogue("KITO RAMI", "The Old Port route is open if you keep off the main road. I heard someone calling from the market after dark.", [{"id":"continue","label":"I'll keep my eyes open."}])
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif target_id == "relay_terminal":
		show_notification("Relay terminal inspected. Follow the objective and gather its components.")
	elif target_id == "market_cache":
		show_notification("The market group needs a decision.")

func _on_supply_requested(item_id: String) -> void:
	if player and player.use_supply(item_id):
		show_notification("Used %s." % item_id.replace("_", " "))
	else:
		show_notification("You don't have that supply.")

func _unhandled_input(event: InputEvent) -> void:
	if not game_active or paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB:
			_show_journal()
		elif event.keycode == KEY_1:
			_on_supply_requested("food")
		elif event.keycode == KEY_2:
			_on_supply_requested("water")
		elif event.keycode == KEY_3:
			_on_supply_requested("medicine")

func _show_journal() -> void:
	var objective := MissionManager.current_objective()
	var completed: Array = WorldState.mission_state.get("completed", [])
	var completed_text := "None yet"
	if not completed.is_empty():
		completed_text = ", ".join(completed)
	var body := "CURRENT OBJECTIVE\n%s\n\nCOMPLETED\n%s\n\nSTORY FLAGS\n%s\n\nTAB to close with Continue." % [objective.get("description", "Explore."), completed_text, _list_flags()]
	hud.show_dialogue("FIELD JOURNAL", body, [{"id":"continue","label":"CLOSE JOURNAL"}])
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _list_flags() -> String:
	var visible_flags: Array[String] = []
	for key in WorldState.flags.keys():
		if bool(WorldState.flags[key]):
			visible_flags.append(str(key).replace("_", " "))
	if visible_flags.is_empty():
		return "No major choices recorded."
	return ", ".join(visible_flags)

func toggle_pause() -> void:
	if not game_active:
		return
	paused = not paused
	get_tree().paused = paused
	if paused:
		hud.show_pause()
	else:
		hud.hide_pause()

func resume_game() -> void:
	paused = false
	get_tree().paused = false
	hud.hide_pause()

func save_game() -> void:
	if player:
		WorldState.save_game(player.global_position, player.get_save_values())
	else:
		WorldState.save_game(Vector3(0, 0.12, 23))

func apply_quality(level: String) -> void:
	quality_level = level
	Engine.max_fps = 30 if level == "low" else (45 if level == "balanced" else 60)
	# Keep the HUD at native resolution while reducing Web 3D fill cost.
	var low_scale := 0.60 if OS.has_feature("web") else 0.72
	var render_scale := low_scale if level == "low" else (0.86 if level == "balanced" else 1.0)
	get_viewport().scaling_3d_scale = render_scale
	if world and world.has_method("set_quality"):
		world.set_quality(level)
	hud.close_settings()
	show_notification("Graphics profile set to %s." % level.capitalize())

func show_notification(message: String) -> void:
	if hud:
		hud.show_notification(message)

func _refresh_inventory_display() -> void:
	if hud and player:
		hud.update_status(player.health, player.stamina, player.hunger, player.thirst, WorldState.inventory)

func _on_touch_move_changed(direction: Vector2) -> void:
	if player and is_instance_valid(player):
		player.set_touch_move(direction)

func _on_touch_look_changed(relative: Vector2) -> void:
	if player and is_instance_valid(player):
		player.apply_touch_look(relative)

func _on_touch_attack_requested() -> void:
	if player and is_instance_valid(player):
		player.perform_attack()

func _on_touch_interact_requested() -> void:
	if player and is_instance_valid(player):
		player.perform_interaction()

func _on_touch_sprint_changed(active: bool) -> void:
	if player and is_instance_valid(player):
		player.set_touch_sprint(active)

func _on_player_damage_taken(amount: float, health_remaining: float) -> void:
	if hud and hud.has_method("show_damage_feedback"):
		hud.show_damage_feedback(amount, health_remaining)

func _on_player_stats_changed(health: float, stamina: float, hunger: float, thirst: float) -> void:
	if hud:
		hud.update_status(health, stamina, hunger, thirst, WorldState.inventory)

func _on_player_died() -> void:
	if not game_active:
		return
	game_active = false
	get_tree().paused = false
	if player:
		player.deactivate()
	if hud and hud.has_method("show_game_over"):
		hud.show_game_over()

func _restart_from_game_over() -> void:
	if _restarting or game_active:
		return
	_restarting = true
	# Release the old scene before constructing another district.
	if is_instance_valid(player):
		player.deactivate()
		player.remove_from_group("player")
		player.queue_free()
	if is_instance_valid(world):
		world.queue_free()
	for infected in get_tree().get_nodes_in_group("infected"):
		infected.queue_free()
	player = null
	world = null
	await get_tree().process_frame
	if WorldState.has_save() and WorldState.load_game():
		_build_world()
		_build_player()
		_spawn_infected()
		continue_game()
	else:
		start_new_game()
	_restarting = false

func _on_interaction_focus_changed(label: String) -> void:
	if hud and game_active:
		hud.set_prompt(label)

func _search_market_shelf(target_id: String) -> void:
	var shelves := {
		"job_supermarket": {"flag": "market_food_searched", "legacy": "job_market_supplies", "items": {"food": 2}, "message": "Found two food portions."},
		"market_water_shelf": {"flag": "market_water_searched", "legacy": "job_market_supplies", "items": {"water": 2}, "message": "Found two bottles of water."},
		"market_back_stock": {"flag": "market_stock_searched", "legacy": "", "items": {"medicine": 1}, "message": "Found one medical supply."}
	}
	var shelf: Dictionary = shelves[target_id]
	if WorldState.has_flag(shelf.flag) or (not str(shelf.legacy).is_empty() and WorldState.has_flag(shelf.legacy)):
		show_notification("This shelf has already been searched.")
		return
	WorldState.set_flag(shelf.flag)
	for item_id in shelf.items:
		var amount: int = shelf.items[item_id]
		WorldState.add_item(item_id, amount)
		for index in range(amount):
			MissionManager.on_item_collected(item_id)
	show_notification(shelf.message)

func _on_touch_jump_requested() -> void:
	if player and is_instance_valid(player):
		player.request_jump()
