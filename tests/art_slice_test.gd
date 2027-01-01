extends Node3D

func _ready() -> void:
	var world = preload("res://scripts/world_generator.gd").new()
	add_child(world)
	world.build()
	var failures: Array[String] = []
	for index in range(4):
		var material: StandardMaterial3D = world.mats["hero_wall_%d" % index]
		if material.albedo_texture == null or material.normal_texture == null:
			failures.append("Missing hero wall maps")
	var water := world.get_node_or_null("DrainageWater") as AudioStreamPlayer3D
	if water == null or water.stream == null:
		failures.append("Missing drainage audio")
	elif not (water.stream as AudioStreamOggVorbis).loop:
		failures.append("Drainage audio should loop")
	var shelf := Node3D.new()
	shelf.set_script(preload("res://scripts/market_shelf.gd"))
	shelf.category = "food"
	add_child(shelf)
	var batches := 0
	for child in shelf._stock.get_children():
		if child is MultiMeshInstance3D and child.multimesh and child.multimesh.instance_count == 12:
			batches += 1
	if batches != 4:
		failures.append("Expected four batched grocery meshes")
	if get_tree().get_nodes_in_group("market_stock_cartons").size() != 2:
		failures.append("Expected two stock cartons")
	world.set_quality("low")
	if world.mats["hero_wall_0"].normal_enabled:
		failures.append("Low profile should disable normal mapping")
	world.set_quality("high")
	var probe := world.get_node_or_null("HeroReflectionProbe") as ReflectionProbe
	if probe == null or not probe.visible or probe.update_mode != ReflectionProbe.UPDATE_ONCE:
		failures.append("High profile should enable the one-shot reflection probe")
	world.set_quality("balanced")
	if probe and probe.visible:
		failures.append("Balanced profile should disable the reflection probe")
	if not world.mats["hero_wall_0"].normal_enabled:
		failures.append("Balanced profile should restore normal mapping")
	if failures.is_empty():
		print("[PASS] Hero materials, quality profiles and spatial audio")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
