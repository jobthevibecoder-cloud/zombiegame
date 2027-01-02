extends Node3D

func _ready() -> void:
	var failures: Array[String] = []
	var world := load("res://scripts/world_generator.gd").new()
	add_child(world)
	world.build()
	if get_tree().get_nodes_in_group("world_boundary").size() != 4:
		failures.append("Expected four perimeter boundary colliders.")

	var player := load("res://scenes/player.tscn").instantiate() as CharacterBody3D
	add_child(player)
	player.global_position = Vector3(53.0, 0.12, 0.0)
	player.set_physics_process(false)
	await get_tree().physics_frame
	for step in range(90):
		player.velocity = Vector3(5.0, 0.0, 0.0)
		player.move_and_slide()
		await get_tree().physics_frame
	if player.global_position.x > 55.0:
		failures.append("Player crossed the east perimeter: %s" % player.global_position)

	player.global_position = Vector3(0.0, 0.12, 58.0)
	await get_tree().physics_frame
	for step in range(90):
		player.velocity = Vector3(0.0, 0.0, 5.0)
		player.move_and_slide()
		await get_tree().physics_frame
	if player.global_position.z > 60.0:
		failures.append("Player crossed the south perimeter: %s" % player.global_position)

	if failures.is_empty():
		print("[PASS] Finite world bounds and player collision")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
