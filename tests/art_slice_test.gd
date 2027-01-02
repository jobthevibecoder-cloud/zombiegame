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
	var hero_trim: StandardMaterial3D = world.mats.hero_trim
	if hero_trim.albedo_texture == null or hero_trim.normal_texture == null:
		failures.append("Hero plaster trim should use textured color and normal maps")
	var hero_glass: StandardMaterial3D = world.mats.hero_glass
	var hero_metal: StandardMaterial3D = world.mats.hero_metal
	if hero_glass.roughness > 0.25 or hero_glass.metallic < 0.25:
		failures.append("Hero glazing should use a dark, low-roughness PBR finish")
	if hero_metal.roughness > 0.5 or hero_metal.metallic < 0.5:
		failures.append("Hero metalwork should use a distinct metallic PBR finish")
	var water := world.get_node_or_null("DrainageWater") as AudioStreamPlayer3D
	if water == null or water.stream == null:
		failures.append("Missing drainage audio")
	elif not (water.stream as AudioStreamOggVorbis).loop:
		failures.append("Drainage audio should loop")
	if world._hero_facade_detail_count < 10:
		failures.append("Expected layered upper-floor façade windows across the hero block")
	if world._hero_window_dressing_count < 10:
		failures.append("Expected curtains or blinds behind most hero-street upper windows")
	if world._hero_facade_ac_count < 8:
		failures.append("Expected paired wall-mounted condenser units on each hero frontage")
	if world._hero_facade_meter_count < 4:
		failures.append("Expected electrical meters and conduit on all hero-frontage buildings")
	if world._hero_facade_tanks.size() != 2:
		failures.append("Expected two rooftop water tanks on the hero block")
	else:
		for tank_node: MeshInstance3D in world._hero_facade_tanks:
			if not (tank_node.mesh is CylinderMesh):
				failures.append("Rooftop water tanks should use cylindrical geometry")
	if not world._visual_batches.is_empty():
		failures.append("Hero façade details should be flushed through the sector batching path")
	if world._tree_canopy_count != 6:
		failures.append("Expected six improved coastal street trees")
	if world._utility_pole_count != 3:
		failures.append("Expected three coastal street utility poles")
	var utility_poles := world.get_node_or_null("CoastalTimberUtilityPoles") as MultiMeshInstance3D
	var utility_insulators := world.get_node_or_null("UtilityCeramicInsulators") as MultiMeshInstance3D
	var utility_wires := world.get_node_or_null("SaggedUtilityLines") as MultiMeshInstance3D
	if utility_poles == null or utility_poles.multimesh == null or utility_poles.multimesh.instance_count != 3:
		failures.append("Utility poles should be rendered through a three-instance batch")
	if utility_insulators == null or utility_insulators.multimesh == null or utility_insulators.multimesh.instance_count != 9:
		failures.append("Utility insulators should be rendered through a nine-instance batch")
	if utility_wires == null or utility_wires.multimesh == null or utility_wires.multimesh.instance_count != 12:
		failures.append("Overhead utility wires should use twelve sagged cable segments in one batch")
	var tree_canopies := get_tree().get_nodes_in_group("tree_canopy")
	if tree_canopies.size() != 12:
		failures.append("Expected two batched foliage materials for each street tree")
	for canopy_node in tree_canopies:
		if not (canopy_node is MultiMeshInstance3D) or (canopy_node as MultiMeshInstance3D).multimesh == null:
			failures.append("Tree foliage should use batched MultiMesh instances")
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
	if world.mats["hero_wall_0"].normal_enabled or world.mats.hero_trim.normal_enabled:
		failures.append("Low profile should disable normal mapping on all hero plaster surfaces")
	world.set_quality("high")
	var probe := world.get_node_or_null("HeroReflectionProbe") as ReflectionProbe
	if probe == null or not probe.visible or probe.update_mode != ReflectionProbe.UPDATE_ONCE:
		failures.append("High profile should enable the one-shot reflection probe")
	world.set_quality("balanced")
	if probe and probe.visible:
		failures.append("Balanced profile should disable the reflection probe")
	if not world.mats["hero_wall_0"].normal_enabled or not world.mats.hero_trim.normal_enabled:
		failures.append("Balanced profile should restore normal mapping on hero plaster surfaces")
	var human := preload("res://scripts/human_visual.gd").new()
	human.configure(Color("526f75"), Color("9a694e"), Color("394c45"))
	add_child(human)
	if human.get_child_count() < 20:
		failures.append("Human visual is missing expected face and garment detail")
	if human._legs.size() != 2 or human._arms.size() != 2:
		failures.append("Human visual lost articulated limb pivots")
	if human._hands.size() != 2:
		failures.append("Human visual should retain two articulated hand pivots")
	if human._sphere == null or human._sphere.radial_segments < 20:
		failures.append("Human visual should use a smooth shared body mesh")
	human.animate(0.8, 1.0 / 60.0)

	var infected := CharacterBody3D.new()
	infected.set_script(preload("res://scripts/infected.gd"))
	infected.set("visual_variant", 1)
	add_child(infected)
	if infected.body_material.albedo_color != Color("454044"):
		failures.append("Infected visual variant should change clothing palette")
	if infected._leg_pivots.size() != 2 or infected._arm_pivots.size() != 2:
		failures.append("Infected visual should have two articulated legs and arms")
	var infected_collision := infected.get_node_or_null("InfectedBodyCollider") as CollisionShape3D
	if infected_collision == null or not (infected_collision.shape is CapsuleShape3D):
		failures.append("Infected visual should retain a capsule gameplay collider")
	else:
		if infected_collision.position.y < 0.9:
			failures.append("Infected collision collider should align with its full-body silhouette")
	infected._animate_visual(0.25, 0.8)
	if infected._leg_pivots.size() == 2 and absf(infected._leg_pivots[0].rotation.x) < 0.1:
		failures.append("Infected gait should animate the leg pivots while moving")

	# The player pilot is a fetched, licensed GLB with a humanoid rig and four clips.
	var player_pilot := preload("res://scenes/player.tscn").instantiate() as CharacterBody3D
	add_child(player_pilot)
	if player_pilot._animation_player == null:
		failures.append("Player should load the rigged character pilot and its animation player")
	else:
		if not player_pilot._animation_player.has_animation("Idle") or not player_pilot._animation_player.has_animation("Walk") or not player_pilot._animation_player.has_animation("Run") or not player_pilot._animation_player.has_animation("Wave"):
			failures.append("Rigged character pilot should expose Idle, Walk, Run and Wave clips")
		player_pilot._update_visual_animation(0.8, 1.0 / 60.0)
		if player_pilot._animation_player.current_animation != "Walk":
			failures.append("Player should switch to Walk while moving")
		player_pilot.is_sprinting = true
		player_pilot._update_visual_animation(0.8, 1.0 / 60.0)
		if player_pilot._animation_player.current_animation != "Run":
			failures.append("Player should switch to Run while sprinting")
	player_pilot.queue_free()

	if failures.is_empty():
		print("[PASS] Hero materials, quality profiles and spatial audio")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
