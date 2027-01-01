extends Node3D

var failures: Array[String] = []

func _ready() -> void:
	var world = load("res://scripts/world_generator.gd").new()
	add_child(world)
	world.build()
	var player = load("res://scenes/player.tscn").instantiate()
	add_child(player)
	player.activate()
	player.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	# Walk the actual collision geometry from the road into both shops.
	for route in [{"z": 16.0, "direction": 1.0, "name": "supermarket"}, {"z": 14.0, "direction": -1.0, "name": "home"}, {"z": -15.0, "direction": -1.0, "name": "roadside shop"}]:
		player.global_position = Vector3(0, 0.20, route.z)
		for step in range(260):
			await get_tree().physics_frame
			player.velocity = Vector3(float(route.direction) * 3.0, -2.0, 0)
			player.move_and_slide()
		if player.global_position.x * float(route.direction) < 12.0:
			failures.append("Could not enter %s, position %s" % [route.name, player.global_position])
	player._look_by(Vector2(PI * 2.0 / player.mouse_sensitivity, 0), player.mouse_sensitivity)
	if absf(player.camera_pivot.rotation.y) > 0.01:
		failures.append("Camera did not wrap after a full turn")
	player._look_by(Vector2(PI * 0.5 / player.mouse_sensitivity, 0), player.mouse_sensitivity)
	var facing: Vector3 = -player.camera_pivot.global_transform.basis.z
	if facing.dot(Vector3.RIGHT) < 0.99:
		failures.append("Camera facing did not match a quarter turn")
	if failures.is_empty():
		print("[PASS] Roadside entrances and 360 camera")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
