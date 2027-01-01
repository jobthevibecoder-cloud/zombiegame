extends Node3D

var failures: Array[String] = []

func _ready() -> void:
	var game = load("res://scenes/main.tscn").instantiate()
	add_child(game)
	await get_tree().physics_frame
	game.start_new_game()
	await get_tree().physics_frame
	var routes := [
		{"position": Vector3(14.3, 0.1, 15.7), "target": Vector3(14.3, 1.20, 14.05), "flag": "market_food_searched", "item": "food", "amount": 2},
		{"position": Vector3(14.3, 0.1, 16.3), "target": Vector3(14.3, 1.20, 17.95), "flag": "market_water_searched", "item": "water", "amount": 2},
		{"position": Vector3(16.0, 0.1, 16.0), "target": Vector3(17.6, 1.20, 16.0), "flag": "market_stock_searched", "item": "medicine", "amount": 1}
	]
	for route in routes:
		game.player.global_position = route.position
		var direction: Vector3 = (Vector3(route.target) - (game.player.global_position + Vector3.UP * 1.62)).normalized()
		game.player.camera_pivot.rotation.y = atan2(-direction.x, -direction.z)
		game.player.camera.rotation.x = asin(direction.y)
		await get_tree().physics_frame
		await get_tree().physics_frame
		game.player._interact()
		_expect(WorldState.has_flag(route.flag), "search sets " + str(route.flag))
		_expect(WorldState.item_count(route.item) == route.amount, "search grants " + str(route.item))
		game.player._interact()
		_expect(WorldState.item_count(route.item) == route.amount, "repeat search gives no extra supplies")
	game.save_game()
	WorldState.flags.clear()
	WorldState.inventory.clear()
	_expect(WorldState.load_game(), "save reloads")
	_expect(WorldState.has_flag("market_food_searched") and WorldState.has_flag("market_water_searched") and WorldState.has_flag("market_stock_searched"), "searched shelves persist")
	if failures.is_empty():
		print("[PASS] Supermarket searches, depletion and save restoration")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)

func _expect(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
