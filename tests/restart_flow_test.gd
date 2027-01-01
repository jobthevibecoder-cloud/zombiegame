extends Node

var failures: Array[String] = []

func _ready() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().process_frame
	game.start_new_game()
	await get_tree().process_frame
	game.player.global_position = Vector3(0, 0.12, 12)
	game.save_game()
	var saved_position: Vector3 = game.player.global_position
	var old_player: Node = game.player
	game.player.take_damage(10000)
	game.player.take_damage(10000)
	_expect(not game.game_active, "death stops gameplay")
	var button: Button = game.hud.find_child("RestartButton", true, false)
	_expect(button != null, "restart button appears")
	if button:
		button.pressed.emit()
	for frame in range(8):
		await get_tree().process_frame
	_expect(game.game_active, "restart resumes gameplay")
	_expect(game.player != old_player and game.player.is_active, "restart activates a new player")
	_expect(game.player.health > 0, "restart restores health")
	_expect(game.player.global_position.distance_to(saved_position) < 0.5, "restart restores checkpoint")
	_expect(not is_instance_valid(game.hud.game_over_overlay), "game over overlay is removed")
	if failures.is_empty():
		print("[PASS] Restart button restores checkpoint")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)

func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
