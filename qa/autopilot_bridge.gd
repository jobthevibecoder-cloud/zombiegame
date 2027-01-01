extends Node
## Debug-only QA bridge. Instantiated by main.gd only when a debug build is launched with `-- --qa`.
## It injects normal InputEvents and observes state; it never mutates mission progression directly.

const DEFAULT_QA_DIRECTORY := "user://siren_zero_qa"
var _qa_directory: String = DEFAULT_QA_DIRECTORY
var _command_path: String = "user://siren_zero_qa/command.json"
var _telemetry_path: String = "user://siren_zero_qa/telemetry.json"
var _log_path: String = "user://siren_zero_qa/autopilot.jsonl"
var _screenshot_path: String = "user://siren_zero_qa/latest.png"
const POLL_INTERVAL := 0.20
const TELEMETRY_INTERVAL := 0.50

const KEY_CODES := {
	"W": KEY_W,
	"A": KEY_A,
	"S": KEY_S,
	"D": KEY_D,
	"E": KEY_E,
	"ESC": KEY_ESCAPE,
	"SHIFT": KEY_SHIFT,
	"CTRL": KEY_CTRL,
	"TAB": KEY_TAB,
	"1": KEY_1,
	"2": KEY_2,
	"3": KEY_3,
	"SPACE": KEY_SPACE
}

var _poll_elapsed := 0.0
var _telemetry_elapsed := 0.0
var _started_at_msec := 0
var _enabled := false
var _web_window: Variant
var _web_command_callback: Variant
var _web_snapshot_callback: Variant

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_enabled = OS.is_debug_build() and (OS.get_cmdline_user_args().has("--qa") or OS.has_feature("qa"))
	if not _enabled:
		queue_free()
		return
	_configure_qa_directory()
	_started_at_msec = Time.get_ticks_msec()
	_append_log({"type": "bridge_started", "engine": Engine.get_version_info(), "unix_time": Time.get_unix_time_from_system()})
	_setup_web_bridge()
	_write_telemetry()

func _configure_qa_directory() -> void:
	for argument in OS.get_cmdline_user_args():
		if str(argument).begins_with("--qa-dir="):
			var requested_directory := str(argument).trim_prefix("--qa-dir=")
			if not requested_directory.is_empty():
				_qa_directory = requested_directory
				break
	var absolute_qa_directory := _qa_directory if _qa_directory.is_absolute_path() else ProjectSettings.globalize_path(_qa_directory)
	var make_directory_error := DirAccess.make_dir_recursive_absolute(absolute_qa_directory)
	if make_directory_error != OK and make_directory_error != ERR_ALREADY_EXISTS:
		push_error("Could not create Autopilot QA directory: " + absolute_qa_directory)
	_command_path = _qa_directory.path_join("command.json")
	_telemetry_path = _qa_directory.path_join("telemetry.json")
	_log_path = _qa_directory.path_join("autopilot.jsonl")
	_screenshot_path = _qa_directory.path_join("latest.png")

func _setup_web_bridge() -> void:
	if not OS.has_feature("web"):
		return
	if not Engine.has_singleton("JavaScriptBridge"):
		return
	var js_bridge: Variant = Engine.get_singleton("JavaScriptBridge")
	_web_window = js_bridge.get_interface("window")
	_web_command_callback = js_bridge.create_callback(_on_web_command)
	_web_snapshot_callback = js_bridge.create_callback(_on_web_snapshot_request)
	_web_window.sirenZeroQACommand = _web_command_callback
	_web_window.sirenZeroQASnapshotRequest = _web_snapshot_callback
	_web_window.sirenZeroQABridgeReady = true

func _on_web_command(args: Array) -> void:
	if args.is_empty():
		return
	var parsed = JSON.parse_string(str(args[0]))
	if typeof(parsed) != TYPE_DICTIONARY:
		_append_log({"type": "browser_command_error", "error": "Expected a JSON object string."})
		return
	_execute_command(parsed)

func _on_web_snapshot_request(_args: Array) -> void:
	_publish_web_snapshot()

func _publish_web_snapshot() -> void:
	if _web_window == null:
		return
	_web_window.sirenZeroQASnapshot = JSON.stringify(get_snapshot())

func _process(delta: float) -> void:
	if not _enabled:
		return
	_poll_elapsed += delta
	_telemetry_elapsed += delta
	if _poll_elapsed >= POLL_INTERVAL:
		_poll_elapsed = 0.0
		_poll_command()
	if _telemetry_elapsed >= TELEMETRY_INTERVAL:
		_telemetry_elapsed = 0.0
		_write_telemetry()

func _poll_command() -> void:
	if not FileAccess.file_exists(_command_path):
		return
	var file := FileAccess.open(_command_path, FileAccess.READ)
	if file == null:
		return
	var raw := file.get_as_text()
	file.close()
	var command_absolute_path := _command_path if _command_path.is_absolute_path() else ProjectSettings.globalize_path(_command_path)
	DirAccess.remove_absolute(command_absolute_path)
	var parsed = JSON.parse_string(raw)
	if typeof(parsed) != TYPE_DICTIONARY:
		_append_log({"type": "command_error", "error": "Command file must contain a JSON object."})
		return
	_execute_command(parsed)

func _execute_command(command: Dictionary) -> void:
	var action := str(command.get("action", ""))
	var game := get_tree().get_first_node_in_group("game_root")
	var result := "ignored"
	match action:
		"simulate_game_over":
			var player := get_tree().get_first_node_in_group("player")
			if player and player.has_method("take_damage"):
				player.take_damage(10000.0)
				result = "game_over_requested"
		"start_new_game", "reset_new_game":
			if game and game.has_method("start_new_game"):
				game.start_new_game()
				result = "started_new_game"
		"checkpoint":
			if str(command.get("name", "")) == "market_aisle" and game and bool(game.get("game_active")):
				# Position the test player; all searches still use normal input.
				var test_player: Node3D = game.get("player")
				test_player.global_position = Vector3(14.3, 0.1, 15.7)
				var pivot: Node3D = test_player.get_node("CameraPivot")
				pivot.rotation.y = 0.0
				var view: Camera3D = pivot.get_node("Camera3D")
				view.rotation.x = -0.31
				result = "market_aisle_ready"
			if str(command.get("name", "")) == "fresh_start" and game and game.has_method("start_new_game"):
				if command.has("seed"):
					EventDirector.set_seed(int(command.get("seed", 41027)))
				game.start_new_game()
				result = "checkpoint_fresh_start"
		"set_seed":
			EventDirector.set_seed(int(command.get("seed", 41027)))
			result = "random_seed_set"
		"continue_game":
			if game and game.has_method("continue_game"):
				game.continue_game()
				result = "continue_game_requested"
		"quality":
			if game and game.has_method("apply_quality"):
				game.apply_quality(str(command.get("level", "low")))
				result = "quality_set"
		"save":
			if game and game.has_method("save_game"):
				game.save_game()
				result = "save_requested"
		"key_down":
			result = _send_key(str(command.get("key", "")), true)
		"key_up":
			result = _send_key(str(command.get("key", "")), false)
		"mouse_move":
			result = _send_mouse_motion(Vector2(float(command.get("x", 0.0)), float(command.get("y", 0.0))))
		"release_all":
			_release_all_keys()
			result = "released_all_keys"
		"capture":
			result = _capture_screenshot()
		"snapshot":
			_write_telemetry()
			result = "snapshot_written"
		_:
			result = "unknown_action"
	_append_log({"type": "command", "command_id": str(command.get("command_id", "")), "action": action, "result": result, "command": command})
	_write_telemetry()

func _send_key(key_name: String, pressed: bool) -> String:
	var normalized := key_name.to_upper()
	if not KEY_CODES.has(normalized):
		return "unknown_key"
	var event := InputEventKey.new()
	event.keycode = int(KEY_CODES[normalized])
	event.pressed = pressed
	event.echo = false
	Input.parse_input_event(event)
	return "key_pressed" if pressed else "key_released"

func _send_mouse_motion(relative_motion: Vector2) -> String:
	var event := InputEventMouseMotion.new()
	event.relative = relative_motion
	Input.parse_input_event(event)
	return "mouse_motion_sent"

func _release_all_keys() -> void:
	for key_name in KEY_CODES.keys():
		_send_key(str(key_name), false)

func _capture_screenshot() -> String:
	var viewport := get_viewport()
	if viewport == null:
		return "no_viewport"
	var screenshot := viewport.get_texture().get_image()
	if screenshot.is_empty():
		return "empty_viewport_image"
	var error := screenshot.save_png(_screenshot_path)
	if error != OK:
		return "screenshot_save_failed_%d" % error
	return "screenshot_saved"

func get_snapshot() -> Dictionary:
	var game := get_tree().get_first_node_in_group("game_root")
	var player := get_tree().get_first_node_in_group("player")
	var player_state: Dictionary = {}
	var camera_state: Dictionary = {}
	if player:
		var position: Vector3 = player.global_position
		if player.has_method("get_qa_camera_state"):
			camera_state = player.get_qa_camera_state()
		player_state = {
			"position": [position.x, position.y, position.z],
			"health": float(player.get("health")),
			"stamina": float(player.get("stamina")),
			"hunger": float(player.get("hunger")),
			"thirst": float(player.get("thirst")),
			"active": bool(player.get("is_active")),
			"grounded": player.is_on_floor() if player is CharacterBody3D else false,
			"jump_count": int(player.get("jump_count"))
		}
	var touch_layout: Dictionary = {"enabled": false}
	if game:
		var hud: Variant = game.get("hud")
		if hud and hud.has_method("get_qa_touch_layout"):
			touch_layout = hud.get_qa_touch_layout()
	var restart_rect: Array = []
	if game:
		var hud: Variant = game.get("hud")
		var button: Button = hud.find_child("RestartButton", true, false) as Button if hud else null
		if button and button.is_visible_in_tree():
			var rect := button.get_global_rect()
			var viewport_size := get_viewport().get_visible_rect().size
			restart_rect = [rect.position.x / viewport_size.x, rect.position.y / viewport_size.y, rect.size.x / viewport_size.x, rect.size.y / viewport_size.y]
	var objective := MissionManager.current_objective()
	return {
		"restart_rect": restart_rect,
		"timestamp_unix": Time.get_unix_time_from_system(),
		"elapsed_seconds": float(Time.get_ticks_msec() - _started_at_msec) / 1000.0,
		"engine": Engine.get_version_info(),
		"scene": get_tree().current_scene.scene_file_path if get_tree().current_scene else "",
		"game_active": bool(game.get("game_active")) if game else false,
		"paused": get_tree().paused,
		"player": player_state,
		"touch_layout": touch_layout,
		"camera": camera_state,
		"mission": {
			"id": MissionManager.current_id(),
			"stage": MissionManager.current_stage(),
			"objective": objective
		},
		"inventory": WorldState.inventory.duplicate(true),
		"world_flags": WorldState.flags.duplicate(true),
		"active_event_id": EventDirector.active_event_id,
		"save_exists": WorldState.has_save(),
		"performance": {
			"fps": Performance.get_monitor(Performance.TIME_FPS),
			"frame_time_ms": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			"physics_frame_time_ms": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			"static_memory_bytes": Performance.get_monitor(Performance.MEMORY_STATIC),
			"node_count": Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			"primitives": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
			"video_memory_bytes": Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)
		}
	}

func _write_telemetry() -> void:
	var snapshot := get_snapshot()
	var file := FileAccess.open(_telemetry_path, FileAccess.WRITE)
	if file == null:
		_append_log({"type": "telemetry_error", "error": "Could not open telemetry output."})
	else:
		file.store_string(JSON.stringify(snapshot, "\t"))
		file.close()
	if _web_window != null:
		_web_window.sirenZeroQASnapshot = JSON.stringify(snapshot)

func _append_log(entry: Dictionary) -> void:
	var file := FileAccess.open(_log_path, FileAccess.READ_WRITE)
	if file == null:
		file = FileAccess.open(_log_path, FileAccess.WRITE)
	if file == null:
		return
	file.seek_end()
	file.store_line(JSON.stringify(entry))
	file.close()
