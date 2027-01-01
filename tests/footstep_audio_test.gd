extends Node3D

func _ready() -> void:
	var game = preload("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().physics_frame
	game.start_new_game()
	var player = game.player
	player.set_touch_move(Vector2(0, -1))
	for frame in range(65):
		await get_tree().physics_frame
	var moving_steps: int = player.footstep_count
	player.set_touch_move(Vector2.ZERO)
	for frame in range(30):
		await get_tree().physics_frame
	var resting_steps: int = player.footstep_count
	for frame in range(35):
		await get_tree().physics_frame
	if moving_steps < 2 or player.footstep_count != resting_steps:
		push_error("Footstep cadence did not follow grounded movement")
		get_tree().quit(1)
		return
	print("[PASS] Grounded footstep cadence and stopping")
	get_tree().quit(0)
