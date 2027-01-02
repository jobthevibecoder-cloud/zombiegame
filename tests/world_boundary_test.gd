extends Node3D

func _ready() -> void:
	var failures: Array[String] = []
	var world = load("res://scripts/world_generator.gd").new()
	add_child(world)
	# Build only the four perimeter colliders, not the unrelated district art.
	world._build_world_bounds()
	if get_tree().get_nodes_in_group("world_boundary").size() != 4:
		failures.append("Expected four perimeter boundary colliders.")
	await get_tree().physics_frame

	var space := get_world_3d().direct_space_state
	var routes := [
		{"name": "east", "from": Vector3(54.0, 1.0, 0.0), "to": Vector3(58.0, 1.0, 0.0)},
		{"name": "west", "from": Vector3(-54.0, 1.0, 0.0), "to": Vector3(-58.0, 1.0, 0.0)},
		{"name": "south", "from": Vector3(0.0, 1.0, 59.0), "to": Vector3(0.0, 1.0, 63.0)},
		{"name": "north", "from": Vector3(0.0, 1.0, -59.0), "to": Vector3(0.0, 1.0, -63.0)}
	]
	for route in routes:
		var query := PhysicsRayQueryParameters3D.create(route["from"], route["to"], 1)
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			failures.append("Missing collision at the %s perimeter." % route.name)
		elif not (hit.get("collider") as Node).is_in_group("world_boundary"):
			failures.append("The %s perimeter ray hit an unexpected collider." % route.name)

	if failures.is_empty():
		print("[PASS] Four world perimeter colliders are active in physics space")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
