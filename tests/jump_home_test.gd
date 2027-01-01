extends Node3D

var failures: Array[String] = []

func _ready() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().physics_frame
	game.start_new_game()
	var player = game.player
	for frame in range(60):
		await get_tree().physics_frame
		if player.is_on_floor():
			break
	_expect(player.is_on_floor(), "player starts grounded")
	var start_y: float = player.global_position.y
	var key := InputEventKey.new()
	key.keycode = KEY_SPACE
	key.pressed = true
	Input.parse_input_event(key)
	var peak := start_y
	for frame in range(55):
		await get_tree().physics_frame
		peak = maxf(peak, player.global_position.y)
		if frame == 12:
			player.request_jump()
	_expect(peak - start_y > 0.45, "space launches the player")
	_expect(peak - start_y < 1.05, "airborne input cannot double jump")
	_expect(player.is_on_floor(), "player lands")
	key.pressed = false
	Input.parse_input_event(key)
	player.global_position = Vector3(0, 0.2, 14)
	player.set_physics_process(false)
	for frame in range(400):
		await get_tree().physics_frame
		player.velocity = Vector3(-3, -2, 0)
		player.move_and_slide()
	_expect(player.global_position.x < -17.5, "walk through home and bedroom doorway")
	player.global_position = Vector3(-18, 0.1, 13.0)
	var direction: Vector3 = (Vector3(-17.8, 1.05, 14.85) - (player.global_position + Vector3.UP * 1.62)).normalized()
	player.camera_pivot.rotation.y = atan2(-direction.x, -direction.z)
	player.camera.rotation.x = asin(direction.y)
	await get_tree().physics_frame
	await get_tree().physics_frame
	player._interact()
	_expect(WorldState.has_flag("job_home_note_read"), "family note is reachable in bedroom")
	if failures.is_empty():
		print("[PASS] Grounded jump, home navigation and family note")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)

func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
