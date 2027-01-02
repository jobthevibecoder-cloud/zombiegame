extends Node3D

func _ready() -> void:
	var failures: Array[String] = []
	var player := load("res://scenes/player.tscn").instantiate() as CharacterBody3D
	add_child(player)
	player.global_position = Vector3.ZERO
	await get_tree().physics_frame
	player._update_camera_distance()
	if absf(player.camera.position.z - 5.15) > 0.05:
		failures.append("Camera should remain at its full extension in open space.")

	var wall := StaticBody3D.new()
	wall.name = "CameraOcclusionWall"
	wall.position = Vector3(0.0, 1.5, 2.5)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.0, 4.0, 0.3)
	collision.shape = shape
	wall.add_child(collision)
	add_child(wall)
	await get_tree().physics_frame
	player._update_camera_distance()
	var blocked_distance := player.camera.position.z
	if blocked_distance >= 2.3 or blocked_distance <= 0.65:
		failures.append("Camera did not maintain safe clearance from a wall: %s" % blocked_distance)

	wall.queue_free()
	await get_tree().process_frame
	await get_tree().physics_frame
	player._update_camera_distance()
	if absf(player.camera.position.z - 5.15) > 0.05:
		failures.append("Camera did not restore full extension after the wall cleared.")

	if failures.is_empty():
		print("[PASS] Multi-ray camera wall clearance and recovery")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
