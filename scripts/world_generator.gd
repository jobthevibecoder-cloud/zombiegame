extends Node3D

const HUMAN_VISUAL := preload("res://scripts/human_visual.gd")

var quality_level: String = "balanced"
var mats: Dictionary = {}
var _visual_batches: Dictionary = {}
var _hero_facade_detail_count: int = 0
var _hero_facade_ac_count: int = 0
var _hero_facade_meter_count: int = 0
var _hero_facade_tanks: Array[MeshInstance3D] = []
var _hero_window_dressing_count: int = 0
var _tree_canopy_count: int = 0
var _utility_pole_count: int = 0

func build() -> void:
	_create_material_library()
	_build_environment()
	_build_hero_reflection_probe()
	_build_ground_and_roads()
	_build_world_bounds()
	_build_drainage_ambience()
	_build_hero_street_details()
	_build_utility_network()
	_build_wet_street()
	_build_district_blocks()
	_build_street_life()
	_build_landmarks()
	_build_interactions()
	_build_supplies()
	_build_job_opening()
	_flush_visual_batches()

func _create_material_library() -> void:
	mats = {
		"ground": _mat(Color("7d887b")),
		"road": _mat(Color("343c3d"), 0.34, 0.12),
		"sidewalk": _mat(Color("b4a995")),
		"concrete": _mat(Color("8b8e83")),
		"wall_warm": _mat(Color("c4a37f")),
		"wall_cool": _mat(Color("8d9d98")),
		"wall_pale": _mat(Color("b7b7a6")),
		"wall_dark": _mat(Color("5b6866")),
		"roof": _mat(Color("39484a")),
		"window": _mat(Color("253a40"), 0.28, 0.12),
		"window_lit": _mat(Color("d5ad6d"), 0.3, 0.0, true),
		"wood": _mat(Color("72543c")),
		"metal": _mat(Color("4b5756"), 0.45, 0.35),
		"rust": _mat(Color("8a5539")),
		"leaf": _mat(Color("536b50")),
		"leaf_light": _mat(Color("81916a")),
		"trunk": _mat(Color("5b4837")),
		"paint_blue": _mat(Color("587d82")),
		"paint_ochre": _mat(Color("c18c53")),
		"white": _mat(Color("d8d5c6")),
		"red": _mat(Color("8d493d")),
		"water": _mat(Color("426e77"), 0.3, 0.12),
		# Hero-street finishes are kept separate from the district-wide blockout palette.
		"hero_trim": _mat(Color("c5b7a1"), 0.78, 0.04),
		"hero_metal": _mat(Color("526266"), 0.38, 0.72),
		"hero_glass": _mat(Color("193341"), 0.16, 0.48),
		"hero_canopy": _mat(Color("496e73"), 0.62, 0.02),
		"hero_paint_ochre": _mat(Color("a87348"), 0.76, 0.0),
		"hero_paint_blue": _mat(Color("456c72"), 0.74, 0.0),
		"hero_curtain": _mat(Color("c4b69a"), 0.92, 0.0)
	}

	# World-space mapping keeps the surface scale consistent across façades.
	for key in ["concrete", "sidewalk", "wall_warm", "wall_cool", "wall_pale", "wall_dark"]:
		_apply_surface_maps(mats[key], preload("res://assets/materials/concrete_color.png"), preload("res://assets/materials/concrete_normal.png"), 0.32)
	_apply_surface_maps(mats.road, preload("res://assets/materials/asphalt_color.png"), preload("res://assets/materials/asphalt_normal.png"), 0.65)
	_apply_surface_maps(mats.hero_trim, preload("res://assets/materials/concrete_color.png"), preload("res://assets/materials/concrete_normal.png"), 0.28)
	mats.hero_trim.normal_scale = 0.32
	# The hero block uses a licensed, scanned plaster surface.
	for index in range(4):
		var plaster := _mat([Color("f1d6b7"), Color("c0d6d1"), Color("e2ddc9"), Color("a2b3ae")][index])
		_apply_surface_maps(plaster, preload("res://assets/materials/polyhaven_concrete_wall_003/diff.jpg"), preload("res://assets/materials/polyhaven_concrete_wall_003/nor_gl.jpg"), 0.18)
		plaster.normal_scale = 0.65
		mats["hero_wall_%d" % index] = plaster

func _apply_surface_maps(material: StandardMaterial3D, color_map: Texture2D, normal_map: Texture2D, scale: float) -> void:
	material.albedo_texture = color_map
	material.normal_texture = normal_map
	material.normal_enabled = true
	material.normal_scale = 0.45
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * scale

func _mat(color: Color, roughness: float = 0.92, metallic: float = 0.0, emissive: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if emissive:
		material.emission_enabled = true
		material.emission = color * 0.22
	return material

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("202d49")
	sky_mat.sky_horizon_color = Color("b87979")
	sky_mat.ground_bottom_color = Color("25352e")
	sky_mat.ground_horizon_color = Color("6c6472")
	sky_mat.sun_angle_max = 18.0
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("a1aec7")
	environment.ambient_light_energy = 0.52
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.05
	environment.fog_enabled = true
	environment.fog_light_color = Color("69758e")
	environment.fog_density = 0.008
	world_env.environment = environment
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.name = "WarmCoastalSun"
	sun.rotation_degrees = Vector3(-38, -28, 0)
	sun.light_color = Color("edba98")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.name = "ShelterBounce"
	fill.position = Vector3(0, 7, -27)
	fill.omni_range = 20.0
	fill.light_color = Color("d19c68")
	fill.light_energy = 0.22
	add_child(fill)

func _build_hero_reflection_probe() -> void:
	# A single low-resolution capture is reserved for the High profile.
	var probe := ReflectionProbe.new()
	probe.name = "HeroReflectionProbe"
	probe.position = Vector3(0, 2.5, 10)
	probe.size = Vector3(18, 7, 24)
	probe.max_distance = 26.0
	probe.intensity = 0.55
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.visible = false
	add_child(probe)

func _build_ground_and_roads() -> void:
	_add_static_box("DistrictGround", Vector3(112, 0.6, 122), Vector3(0, -0.38, 0), mats.ground)
	_add_static_box("MainRoad", Vector3(10.5, 0.09, 116), Vector3(0, 0.01, 0), mats.road)
	_add_static_box("WestRoad", Vector3(51, 0.09, 8.5), Vector3(-26, 0.02, -24), mats.road)
	_add_static_box("EastRoad", Vector3(47, 0.09, 8.5), Vector3(28, 0.02, 19), mats.road)
	for side in [-1.0, 1.0]:
		_add_static_box("MainSidewalk", Vector3(4.8, 0.18, 116), Vector3(side * 7.6, 0.05, 0), mats.sidewalk)
		_add_visual_box("RoadEdge", Vector3(0.16, 0.018, 116), Vector3(side * 5.3, 0.066, 0), mats.white)
	for z in range(-48, 52, 12):
		_add_visual_box("RoadMark", Vector3(0.12, 0.025, 3.8), Vector3(0, 0.075, float(z)), mats.white)
	for x in range(-48, 52, 7):
		_add_static_box("MarketSidewalk", Vector3(6.5, 0.16, 2.8), Vector3(float(x), 0.03, -29), mats.sidewalk)
	_add_static_box("DrainageChannel", Vector3(2.0, 0.12, 32), Vector3(27.5, -0.08, 29), mats.water)
	# Low raised strips subtly divide paths, not block the player.
	for z in [-43.0, -10.0, 20.0, 45.0]:
		_add_static_box("Curb", Vector3(24, 0.18, 0.25), Vector3(-18, 0.06, z), mats.sidewalk)

func _build_world_bounds() -> void:
	# The current district is a finite vertical-slice map; invisible perimeter
	# colliders keep the player on the walkable block until adjoining streets exist.
	var bounds := [
		{"name": "WorldBoundaryWest", "size": Vector3(0.8, 14.0, 122.0), "position": Vector3(-55.6, 6.75, 0.0)},
		{"name": "WorldBoundaryEast", "size": Vector3(0.8, 14.0, 122.0), "position": Vector3(55.6, 6.75, 0.0)},
		{"name": "WorldBoundaryNorth", "size": Vector3(112.0, 14.0, 0.8), "position": Vector3(0.0, 6.75, -60.6)},
		{"name": "WorldBoundarySouth", "size": Vector3(112.0, 14.0, 0.8), "position": Vector3(0.0, 6.75, 60.6)}
	]
	for boundary in bounds:
		var body := StaticBody3D.new()
		body.name = str(boundary.name)
		body.position = boundary.position
		body.add_to_group("world_boundary")
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = boundary.size
		collision.shape = shape
		body.add_child(collision)
		add_child(body)

func _build_wet_street() -> void:
	# Soft, static reflections remain visible in the Web renderer.
	var shader: Shader = preload("res://scripts/wet_reflection.gdshader")
	var colors := [Color("51ddd7"), Color("e66ca9")]
	for i in range(4):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := [-15.0, -13.0, 14.0, 16.0][i] as float
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("tint", colors[i % 2])
		material.set_shader_parameter("asphalt", preload("res://assets/materials/asphalt_color.png"))
		var plane := PlaneMesh.new()
		plane.size = Vector2(2.8, 8.0)
		var reflection := MeshInstance3D.new()
		reflection.mesh = plane
		reflection.material_override = material
		reflection.position = Vector3(side * 3.7, 0.065, z + 1.5)
		reflection.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		reflection.add_to_group("wet_reflection")
		add_child(reflection)

func _build_hero_street_details() -> void:
	# Thin joints and drainage grates sit just above the existing street surfaces.
	for side in [-1.0, 1.0]:
		for step in range(-12, 13):
			var z := float(step) * 3.6
			_add_visual_box("PavingJoint", Vector3(4.45, 0.008, 0.025), Vector3(side * 7.6, 0.143, z), mats.wall_dark)
		for z in [-18.0, 0.0, 18.0]:
			_add_visual_box("DrainFrame", Vector3(0.52, 0.018, 1.10), Vector3(side * 4.94, 0.065, z), mats.metal)
			for slot in range(5):
				_add_visual_box("DrainSlot", Vector3(0.36, 0.02, 0.055), Vector3(side * 4.94, 0.077, z - 0.38 + float(slot) * 0.19), mats.wall_dark)
	for stripe in range(7):
		_add_visual_box("CrossingStripe", Vector3(0.58, 0.018, 2.5), Vector3(-4.2 + float(stripe) * 1.4, 0.073, -17.5), mats.white)

func _build_district_blocks() -> void:
	var building_positions := [
		Vector3(-15, 0, -42), Vector3(15, 0, -42),
		Vector3(-16, 0, -15), Vector3(15, 0, -13),
		Vector3(-16, 0, 14), Vector3(15, 0, 16),
		Vector3(-15, 0, 42), Vector3(15, 0, 43),
		Vector3(-39, 0, -39), Vector3(39, 0, -35),
		Vector3(-39, 0, 2), Vector3(40, 0, 4),
		Vector3(-39, 0, 40), Vector3(40, 0, 43)
	]
	var wall_mats := [mats.wall_warm, mats.wall_cool, mats.wall_pale, mats.wall_dark]
	for i in range(building_positions.size()):
		var size := Vector3(7.8 + float(i % 3) * 1.1, 6.2 + float(i % 4) * 1.2, 8.5 + float(i % 2) * 1.0)
		var wall: Material = mats["hero_wall_%d" % (i % 4)] if i >= 2 and i <= 5 else wall_mats[i % wall_mats.size()]
		_add_open_building(building_positions[i], size, wall, i)
		if i == 6 or i == 7:
			_furnish_residence(building_positions[i], size, i)
		if i >= 2 and i <= 5:
			_add_hero_frontage(building_positions[i], size, i)
	# Distant skyline silhouettes create depth without expensive geometry.
	for i in range(12):
		var x := -52.0 + float(i) * 9.2
		var z := -58.0 if i % 2 == 0 else 58.0
		var h := 12.0 + float((i * 7) % 15)
		_add_visual_box("DistantSilhouette", Vector3(6.0, h, 5.0), Vector3(x, h * 0.5 - 0.1, z), mats.wall_dark)

func _add_building(label: String, position: Vector3, size: Vector3, wall: Material, style: int) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = position + Vector3(0, size.y * 0.5, 0)
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.material_override = wall
	body.add_child(mesh_node)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	# Flat, inset-looking windows and lintels provide visual texture at low polygon cost.
	var floors := maxi(1, int(size.y / 3.0))
	for floor_index in range(floors):
		for window_index in range(2):
			var x := (float(window_index) - 0.5) * size.x * 0.42
			var y := 1.55 + float(floor_index) * 2.45
			_add_visual_box("Window", Vector3(1.05, 1.0, 0.06), position + Vector3(x, y, size.z * 0.505), mats.window)
			_add_visual_box("WindowSill", Vector3(1.25, 0.10, 0.13), position + Vector3(x, y - 0.57, size.z * 0.52), mats.sidewalk)
	var door_mat: Material = mats.wood if style != 1 else mats.metal
	_add_visual_box("EntranceDoor", Vector3(1.25, 2.2, 0.09), position + Vector3(0, 1.12, size.z * 0.51), door_mat)
	_add_visual_box("RoofRim", Vector3(size.x + 0.35, 0.22, size.z + 0.35), position + Vector3(0, size.y + 0.11, 0), mats.roof)
	if style == 0:
		_add_visual_box("Balcony", Vector3(size.x * 0.62, 0.12, 1.1), position + Vector3(0, 2.0, -size.z * 0.58), mats.metal)
	elif style == 1:
		_add_visual_box("Awning", Vector3(size.x * 0.88, 0.18, 1.5), position + Vector3(0, 2.6, -size.z * 0.56), mats.paint_ochre)

func _add_open_building(pos: Vector3, size: Vector3, wall: Material, index: int) -> void:
	var side := -1.0 if pos.x > 0 else 1.0
	var front_x := pos.x + side * (size.x * 0.5 - 0.15)
	var back_x := pos.x - side * (size.x * 0.5 - 0.15)
	var wing := (size.z - 1.6) * 0.5
	_add_static_box("InteriorFloor", Vector3(size.x, 0.12, size.z), pos + Vector3(0, -0.115, 0), mats.sidewalk)
	_add_static_box("BackWall", Vector3(0.3, size.y, size.z), Vector3(back_x, size.y * 0.5, pos.z), wall)
	for edge in [-1.0, 1.0]:
		_add_static_box("SideWall", Vector3(size.x, size.y, 0.3), pos + Vector3(0, size.y * 0.5, float(edge) * (size.z * 0.5 - 0.15)), wall)
		_add_static_box("FrontWall", Vector3(0.3, size.y, wing), Vector3(front_x, size.y * 0.5, pos.z + float(edge) * (0.8 + wing * 0.5)), wall)
	_add_static_box("EntryLintel", Vector3(0.3, size.y - 2.35, 1.6), Vector3(front_x, (size.y + 2.35) * 0.5, pos.z), wall)
	_add_visual_box("Roof", Vector3(size.x + 0.3, 0.22, size.z + 0.3), pos + Vector3(0, size.y + 0.11, 0), mats.roof)
	# Keep the street entrance clear of collision and decorative panels.
	for jamb in [-0.86, 0.86]:
		_add_visual_box("DoorJamb", Vector3(0.14, 2.35, 0.10), Vector3(front_x + side * 0.17, 1.175, pos.z + float(jamb)), mats.metal)
	_add_visual_box("DoorHeader", Vector3(0.14, 0.12, 1.82), Vector3(front_x + side * 0.17, 2.35, pos.z), mats.metal)
	var entry := Label3D.new()
	entry.text = "ENTRY"
	entry.font_size = 28
	entry.pixel_size = 0.006
	entry.modulate = Color("72e1ce")
	entry.rotation.y = side * PI * 0.5
	entry.position = Vector3(front_x + side * 0.20, 2.60, pos.z)
	add_child(entry)
	if index != 4 and index != 5 and index != 6 and index != 7:
		_add_static_box("InteriorCounter", Vector3(0.65, 0.95, size.z * 0.36), Vector3(pos.x - side * size.x * 0.30, 0.51, pos.z + size.z * 0.23), mats.wood)
		if index < 2 or index > 5:
			for bay in [-1.0, 1.0]:
				var bay_z: float = pos.z + float(bay) * size.z * 0.29
				_add_visual_box("WindowFrame", Vector3(0.12, 1.45, 1.25), Vector3(front_x + side * 0.17, 1.45, bay_z), mats.metal)
				_add_visual_box("WindowGlass", Vector3(0.06, 1.23, 1.04), Vector3(front_x + side * 0.24, 1.45, bay_z), mats.window)

func _build_job_opening() -> void:
	# The damaged bus remains beside the starting route.
	_add_static_box("AbandonedBus", Vector3(2.35, 2.35, 7.6), Vector3(-3.4, 1.18, 30.0), mats.paint_ochre)
	for index in range(5):
		_add_visual_box("BusWindow", Vector3(0.06, 0.92, 1.08), Vector3(-2.20, 1.78, 27.1 + float(index) * 1.43), mats.window if index % 3 else mats.wall_dark)
	_add_visual_box("BusStripe", Vector3(0.07, 0.14, 7.4), Vector3(-2.19, 0.92, 30.0), mats.rust)
	_build_job_home()
	# Tile joints and checkout fixtures frame the open central aisle.
	for tile in range(8):
		_add_visual_box("MarketTileJoint", Vector3(0.018, 0.006, 8.8), Vector3(11.0 + float(tile) * 1.1, -0.048, 16.0), mats.wall_dark)
	for fixture_x in [12.8, 16.7]:
		_add_visual_box("CeilingFixture", Vector3(0.32, 0.12, 3.2), Vector3(fixture_x, 3.55, 16.0), mats.metal)
		_add_visual_box("CeilingDiffuser", Vector3(0.24, 0.035, 3.0), Vector3(fixture_x, 3.47, 16.0), mats.window_lit)
	# Back-wall tile courses and suspended fittings frame the market aisle.
	for row in range(4):
		_add_visual_box("MarketWallCourse", Vector3(0.018, 0.018, 8.8), Vector3(19.68, 0.28 + float(row) * 0.33, 16.0), mats.wall_dark)
	for fixture_x in [12.8, 16.7]:
		for fixture_z in [14.65, 17.35]:
			_add_visual_box("FixtureStem", Vector3(0.035, 0.50, 0.035), Vector3(fixture_x, 3.82, fixture_z), mats.metal)
	var stock_label := Label3D.new()
	stock_label.text = "BACK STOCK"
	stock_label.font_size = 36
	stock_label.pixel_size = 0.006
	stock_label.modulate = Color("e4ddc9")
	stock_label.rotation.y = -PI * 0.5
	stock_label.position = Vector3(19.66, 2.65, 16.0)
	add_child(stock_label)
	_add_static_box("CheckoutCounter", Vector3(0.70, 0.90, 1.15), Vector3(12.0, 0.40, 19.9), mats.wood)
	_add_visual_box("CheckoutDisplay", Vector3(0.34, 0.28, 0.42), Vector3(12.0, 1.15, 19.9), mats.metal)
	_add_market_shelf(Vector3(14.3, -0.05, 13.15), 0.0, "food", "market_food_searched", "job_market_supplies")
	_add_market_shelf(Vector3(14.3, -0.05, 18.85), PI, "water", "market_water_searched", "job_market_supplies")
	_add_market_shelf(Vector3(18.5, -0.05, 16.0), -PI * 0.5, "stock", "market_stock_searched", "")
	_add_market_stock_box(Vector3(17.1, -0.05, 12.05), 0.18)
	_add_market_stock_box(Vector3(16.7, -0.05, 20.0), -0.22)
	_add_interactable("job_home_note", "Family Note", Vector3(-17.8, 1.0, 14.85), "Read the family note.")
	_add_interactable("home_photo", "Family photograph", Vector3(-13.1, 1.1, 11.15), "Inspect the photograph.")
	_add_interactable("job_supermarket", "Food aisle", Vector3(14.3, 1.15, 14.05), "Search food aisle", "market_food_searched", "job_market_supplies")
	_add_interactable("market_water_shelf", "Water aisle", Vector3(14.3, 1.15, 17.95), "Search water aisle", "market_water_searched", "job_market_supplies")
	_add_interactable("market_back_stock", "Back stock", Vector3(17.6, 1.15, 16.0), "Search back stock", "market_stock_searched")
	_add_interactable("job_shelter_clue", "Shelter Record", Vector3(-1.0, 0.7, -31.2), "Read the evacuation record.")

func _build_job_home() -> void:
	# A living room and bedroom share a clear doorway at z = 14.
	for segment in [Vector2(9.75, 13.2), Vector2(14.8, 18.25)]:
		var span: float = segment.y - segment.x
		_add_static_box("HomePartition", Vector3(0.18, 3.2, span), Vector3(-16.7, 1.54, (segment.x + segment.y) * 0.5), mats.wall_warm)
	_add_static_box("BedroomLintel", Vector3(0.18, 0.9, 1.6), Vector3(-16.7, 2.7, 14.0), mats.wall_warm)
	_add_visual_box("HomeCeiling", Vector3(8.5, 0.10, 8.1), Vector3(-16, 3.25, 14), mats.wall_pale)
	_add_visual_box("LivingRug", Vector3(2.8, 0.018, 2.4), Vector3(-14.2, -0.04, 12.0), mats.paint_blue)
	_add_home_sofa(Vector3(-14.3, -0.05, 10.6))
	_add_static_box("CoffeeTable", Vector3(1.2, 0.44, 0.65), Vector3(-14.3, 0.18, 12.3), mats.wood)
	_add_static_box("KitchenCounter", Vector3(2.7, 0.92, 0.78), Vector3(-14.2, 0.41, 17.65), mats.wood)
	_add_visual_box("KitchenTop", Vector3(2.8, 0.09, 0.84), Vector3(-14.2, 0.91, 17.65), mats.concrete)
	_add_visual_box("KitchenSink", Vector3(0.70, 0.025, 0.48), Vector3(-13.6, 0.97, 17.65), mats.metal)
	for door in range(4):
		_add_visual_box("CabinetDoor", Vector3(0.58, 0.66, 0.045), Vector3(-15.2 + float(door) * 0.68, 0.40, 17.24), mats.paint_blue)
	_add_static_box("LivingShelf", Vector3(1.3, 0.84, 0.45), Vector3(-13.2, 0.36, 10.55), mats.wood)
	_add_visual_box("PhotoFrame", Vector3(0.30, 0.38, 0.07), Vector3(-13.1, 0.98, 10.65), mats.paint_ochre)
	_add_visual_box("PhotoPrint", Vector3(0.22, 0.28, 0.075), Vector3(-13.1, 0.98, 10.69), mats.white)
	_add_visual_box("RadioBody", Vector3(0.42, 0.24, 0.20), Vector3(-13.7, 0.84, 10.55), mats.wall_dark)
	_add_visual_box("RadioDial", Vector3(0.24, 0.09, 0.025), Vector3(-13.7, 0.86, 10.66), mats.window_lit)
	_add_home_bed(Vector3(-19.1, -0.05, 16.8))
	_add_static_box("BedroomDesk", Vector3(1.3, 0.75, 0.78), Vector3(-18.2, 0.32, 15.35), mats.wood)
	_add_visual_box("FamilyNote", Vector3(0.32, 0.018, 0.24), Vector3(-17.9, 0.71, 15.10), mats.white)
	_add_static_box("Wardrobe", Vector3(0.65, 1.85, 1.35), Vector3(-19.9, 0.87, 12.0), mats.wood)
	_add_visual_box("WardrobeHandle", Vector3(0.06, 0.22, 0.05), Vector3(-19.55, 0.95, 12.0), mats.metal)
	_add_visual_box("BedroomLamp", Vector3(0.27, 0.38, 0.27), Vector3(-18.6, 0.92, 15.4), mats.window_lit)
	for z in [11.2, 16.8]:
		_add_visual_box("HomeWindowFrame", Vector3(0.12, 1.35, 1.5), Vector3(-11.45, 1.55, z), mats.metal)
		_add_visual_box("HomeWindowGlass", Vector3(0.06, 1.12, 1.25), Vector3(-11.37, 1.55, z), mats.window)
	_add_visual_box("HomeCeilingLight", Vector3(0.70, 0.09, 0.70), Vector3(-14.3, 3.15, 14.0), mats.window_lit)

func _add_home_sofa(pos: Vector3) -> void:
	_add_static_box("SofaBase", Vector3(2.0, 0.45, 0.82), pos + Vector3(0, 0.25, 0), mats.paint_blue)
	_add_visual_box("SofaBack", Vector3(2.0, 0.48, 0.17), pos + Vector3(0, 0.65, -0.34), mats.paint_blue)
	for cushion in range(3):
		_add_visual_box("SofaCushion", Vector3(0.59, 0.14, 0.64), pos + Vector3(-0.63 + float(cushion) * 0.63, 0.50, 0.04), mats.wall_pale)

func _add_home_bed(pos: Vector3) -> void:
	_add_static_box("BedFrame", Vector3(1.65, 0.35, 2.05), pos + Vector3(0, 0.20, 0), mats.wood)
	_add_visual_box("Mattress", Vector3(1.58, 0.20, 1.98), pos + Vector3(0, 0.46, 0), mats.wall_pale)
	_add_visual_box("BedCover", Vector3(1.60, 0.12, 1.38), pos + Vector3(0, 0.59, 0.27), mats.paint_blue)
	_add_visual_box("Pillow", Vector3(0.85, 0.18, 0.40), pos + Vector3(0, 0.62, -0.72), mats.white)

func _furnish_residence(pos: Vector3, size: Vector3, index: int) -> void:
	# Keep the street doorway and central walking lane clear.
	var side := -1.0 if pos.x > 0 else 1.0
	_add_home_bed(pos + Vector3(-side * size.x * 0.25, -0.05, size.z * 0.25))
	_add_home_sofa(pos + Vector3(0, -0.05, -size.z * 0.34))
	_add_static_box("ResidenceTable", Vector3(0.85, 0.72, 0.75), pos + Vector3(-side * size.x * 0.22, 0.31, -size.z * 0.25), mats.wood)

func _add_hero_frontage(pos: Vector3, size: Vector3, index: int) -> void:
	# Street-facing details on the four buildings bordering the hero street.
	var side := -1.0 if pos.x > 0.0 else 1.0
	var face_x := pos.x + side * size.x * 0.5
	var accent := Color("55d9d0") if index % 2 == 0 else Color("d96a9e")
	var neon := _mat(accent, 0.38, 0.12, true)
	neon.emission_energy_multiplier = 1.8
	_add_visual_box("ShopSignBacking", Vector3(0.16, 0.85, size.z * 0.76), Vector3(face_x + side * 0.08, 2.85, pos.z), mats.hero_metal)
	_add_visual_box("ShopSignTube", Vector3(0.08, 0.055, size.z * 0.70), Vector3(face_x + side * 0.18, 2.48, pos.z), neon)
	_add_visual_box("ShopCanopy", Vector3(1.05, 0.12, size.z * 0.80), Vector3(face_x + side * 0.48, 2.34, pos.z), mats.hero_canopy)
	var title := Label3D.new()
	title.text = ["KIJANI REPAIR", "PORT PHARMACY", "JOB HOME", "SUPERMARKET"][index - 2]
	title.font_size = 36
	title.pixel_size = 0.007
	title.modulate = Color("f4e5ce")
	title.rotation.y = side * PI * 0.5
	title.position = Vector3(face_x + side * 0.18, 2.88, pos.z)
	add_child(title)

	# Narrow corner pilasters and a weathering band make each frontage read as
	# a built façade rather than a flat box, without adding collision bodies.
	for edge in [-1.0, 1.0]:
		var edge_z := pos.z + float(edge) * (size.z * 0.5 - 0.14)
		_add_visual_box("FacadePilaster", Vector3(0.18, size.y, 0.20), Vector3(face_x + side * 0.08, size.y * 0.5, edge_z), mats.hero_trim)
		_add_visual_box("PilasterBase", Vector3(0.28, 0.20, 0.30), Vector3(face_x + side * 0.13, 0.20, edge_z), mats.hero_trim)
		_add_visual_box("PilasterCap", Vector3(0.28, 0.16, 0.30), Vector3(face_x + side * 0.13, size.y - 0.20, edge_z), mats.hero_trim)
	for course_y in [3.15, 5.95]:
		if course_y < size.y - 0.35:
			_add_visual_box("FacadeStringCourse", Vector3(0.16, 0.075, size.z - 0.12), Vector3(face_x + side * 0.12, course_y, pos.z), mats.wall_pale)
	if index < 4:
		# Ground-floor glazing and a recessed service door face the street.
		for bay in [-1.0, 1.0]:
			var bay_z: float = pos.z + float(bay) * size.z * 0.23
			_add_visual_box("ShopFrame", Vector3(0.12, 1.72, 1.65), Vector3(face_x + side * 0.06, 1.08, bay_z), mats.hero_metal)
			_add_visual_box("ShopGlass", Vector3(0.05, 1.47, 1.43), Vector3(face_x + side * 0.14, 1.10, bay_z), mats.hero_glass)
			_add_visual_box("ShopMullion", Vector3(0.07, 1.48, 0.045), Vector3(face_x + side * 0.18, 1.10, bay_z), mats.hero_metal)
			_add_visual_box("CanopyBracket", Vector3(0.68, 0.07, 0.07), Vector3(face_x + side * 0.35, 2.18, bay_z), mats.rust)
	# Rainwater pipes, gutter outlets and balcony structure follow the façades.
	_add_visual_box("RainPipe", Vector3(0.12, size.y, 0.12), Vector3(face_x + side * 0.12, size.y * 0.5, pos.z + size.z * 0.46), mats.rust)
	_add_visual_box("RainPipeOffset", Vector3(0.24, 0.12, 0.12), Vector3(face_x + side * 0.18, 0.28, pos.z + size.z * 0.46), mats.rust)
	_add_visual_box("BalconyDeck", Vector3(0.85, 0.14, size.z * 0.72), Vector3(face_x + side * 0.40, 3.78, pos.z), mats.hero_trim)
	_add_visual_box("BalconyRail", Vector3(0.065, 0.065, size.z * 0.72), Vector3(face_x + side * 0.79, 4.68, pos.z), mats.hero_metal)
	for rail_index in range(7):
		var rail_z := pos.z + (float(rail_index) / 6.0 - 0.5) * size.z * 0.70
		_add_visual_box("BalconyPost", Vector3(0.055, 0.86, 0.055), Vector3(face_x + side * 0.79, 4.23, rail_z), mats.hero_metal)
	for support_index in range(3):
		var support_z := pos.z + (float(support_index) - 1.0) * size.z * 0.22
		_add_visual_box("BalconyCorbel", Vector3(0.32, 0.34, 0.30), Vector3(face_x + side * 0.32, 3.51, support_z), mats.hero_trim)
	# Shallow cornices and canopy seams catch the warm street light.
	_add_visual_box("FacadeCornice", Vector3(0.24, 0.16, size.z + 0.12), Vector3(face_x + side * 0.10, size.y - 0.30, pos.z), mats.hero_trim)
	_add_visual_box("CanopyGutter", Vector3(0.12, 0.12, size.z * 0.80), Vector3(face_x + side * 0.98, 2.29, pos.z), mats.hero_metal)
	for seam in range(8):
		var seam_z := pos.z + (float(seam) / 7.0 - 0.5) * size.z * 0.76
		_add_visual_box("CanopySeam", Vector3(0.94, 0.025, 0.025), Vector3(face_x + side * 0.48, 2.41, seam_z), mats.hero_metal)
	if index == 2 or index == 3:
		var light := OmniLight3D.new()
		light.name = "ShopPractical"
		light.position = Vector3(face_x + side * 0.62, 2.65, pos.z)
		light.light_color = accent
		light.light_energy = 0.34
		light.omni_range = 4.5
		light.shadow_enabled = false
		add_child(light)
		light.add_to_group("hero_practical")
	for floor_index in range(1, maxi(2, int(size.y / 3.0))):
		for bay in [-1.0, 1.0]:
			var window_z: float = pos.z + float(bay) * size.z * 0.24
			var window_y := 1.5 + float(floor_index) * 2.45
			_add_visual_box("WindowRecess", Vector3(0.06, 1.10, 1.42), Vector3(face_x + side * 0.035, window_y, window_z), mats.wall_dark)
			_add_visual_box("StreetWindowFrame", Vector3(0.10, 1.18, 1.28), Vector3(face_x + side * 0.04, window_y, window_z), mats.hero_metal)
			_add_visual_box("StreetWindowGlass", Vector3(0.04, 0.98, 1.08), Vector3(face_x + side * 0.11, window_y, window_z), mats.window_lit if (index + floor_index) % 3 == 0 else mats.hero_glass)
			_add_hero_window_trim(face_x, side, window_y, window_z, index, floor_index)
	# Wall-mounted condenser units and visible refrigerant drains give the
	# apartments a believable service layer without adding dynamic simulation.
	_add_facade_ac_unit(face_x, side, pos.z - size.z * 0.39, index)
	_add_facade_ac_unit(face_x, side, pos.z + size.z * 0.39, index + 1)
	_add_facade_service_meter(face_x, side, pos.z + size.z * 0.34, index)
	# A compact rooftop service tank gives the mixed-use block a coastal utility detail.
	if index == 2 or index == 5:
		var tank_pos := Vector3(pos.x, size.y + 0.86, pos.z - size.z * 0.20)
		_add_visual_box("RoofTankBase", Vector3(1.35, 0.18, 1.20), Vector3(pos.x, size.y + 0.10, tank_pos.z), mats.hero_metal)
		var tank_mesh := CylinderMesh.new()
		tank_mesh.top_radius = 0.55
		tank_mesh.bottom_radius = 0.55
		tank_mesh.height = 1.32
		tank_mesh.radial_segments = 20
		tank_mesh.rings = 3
		var tank_body := MeshInstance3D.new()
		tank_body.name = "RoofWaterTank"
		tank_body.mesh = tank_mesh
		tank_body.position = tank_pos
		tank_body.material_override = mats.wall_pale
		add_child(tank_body)
		_hero_facade_tanks.append(tank_body)
		for band_y in [0.28, 1.42]:
			var band_mesh := CylinderMesh.new()
			band_mesh.top_radius = 0.57
			band_mesh.bottom_radius = 0.57
			band_mesh.height = 0.055
			band_mesh.radial_segments = 20
			var band := MeshInstance3D.new()
			band.name = "TankSteelBand"
			band.mesh = band_mesh
			band.position = tank_pos + Vector3(0, float(band_y) - 0.86, 0)
			band.material_override = mats.metal
			add_child(band)
		_add_visual_box("TankOutlet", Vector3(0.10, 0.55, 0.10), Vector3(pos.x + 0.52, size.y + 0.35, tank_pos.z), mats.rust)



func _add_facade_service_meter(face_x: float, side: float, meter_z: float, style_index: int) -> void:
	_hero_facade_meter_count += 1
	var meter_x := face_x + side * 0.16
	_add_visual_box("UtilityMeterCasing", Vector3(0.30, 0.46, 0.20), Vector3(meter_x, 1.22, meter_z), mats.wall_dark)
	_add_visual_box("UtilityMeterDoor", Vector3(0.035, 0.34, 0.15), Vector3(face_x + side * 0.275, 1.22, meter_z), mats.hero_metal)
	_add_visual_box("UtilityMeterGlass", Vector3(0.018, 0.12, 0.085), Vector3(face_x + side * 0.298, 1.27, meter_z), mats.window_lit)
	_add_visual_box("UtilityMeterLabel", Vector3(0.02, 0.055, 0.11), Vector3(face_x + side * 0.298, 1.12, meter_z), mats.white)
	_add_visual_box("MeterConduit", Vector3(0.045, 0.70, 0.045), Vector3(face_x + side * 0.10, 0.65, meter_z + 0.13), mats.rust)
	_add_visual_box("MeterCableRun", Vector3(0.04, 0.04, 0.45), Vector3(face_x + side * 0.11, 1.62, meter_z + 0.24), mats.hero_metal)
	_add_visual_box("MeterJunction", Vector3(0.16, 0.18, 0.15), Vector3(face_x + side * 0.14, 1.66, meter_z + 0.48), mats.wall_pale if style_index % 2 == 0 else mats.wall_cool)

func _add_facade_ac_unit(face_x: float, side: float, unit_z: float, style_index: int) -> void:
	_hero_facade_ac_count += 1
	var unit_x := face_x + side * 0.22
	var unit_y := 2.92
	var casing: Material = mats.wall_pale if style_index % 2 == 0 else mats.wall_cool
	_add_visual_box("ACCondenserCasing", Vector3(0.36, 0.48, 0.68), Vector3(unit_x, unit_y, unit_z), casing)
	_add_visual_box("ACCondenserFace", Vector3(0.045, 0.34, 0.54), Vector3(face_x + side * 0.415, unit_y, unit_z), mats.hero_metal)
	for vent in range(6):
		_add_visual_box("ACVent", Vector3(0.025, 0.025, 0.48), Vector3(face_x + side * 0.444, unit_y - 0.135 + float(vent) * 0.054, unit_z), mats.wall_dark)
	for bracket_side in [-1.0, 1.0]:
		_add_visual_box("ACMount", Vector3(0.22, 0.055, 0.11), Vector3(unit_x, 2.64, unit_z + bracket_side * 0.22), mats.rust)
	_add_visual_box("ACDrain", Vector3(0.035, 0.56, 0.035), Vector3(face_x + side * 0.18, 2.36, unit_z + 0.34), mats.rust)

func _add_hero_window_trim(face_x: float, side: float, window_y: float, window_z: float, building_index: int, floor_index: int) -> void:
	var trim_x := face_x + side * 0.19
	# Deep sill and lintel shadows create a readable recess at player height.
	_add_visual_box("WindowLintel", Vector3(0.24, 0.13, 1.55), Vector3(trim_x, window_y + 0.65, window_z), mats.concrete)
	_add_visual_box("WindowSill", Vector3(0.30, 0.14, 1.62), Vector3(trim_x + side * 0.015, window_y - 0.65, window_z), mats.sidewalk)
	for jamb_side in [-1.0, 1.0]:
		_add_visual_box("WindowJamb", Vector3(0.22, 1.20, 0.11), Vector3(trim_x, window_y, window_z + float(jamb_side) * 0.72), mats.concrete)
	# A metal transom and central mullion add subdivisions to the glazing.
	_add_visual_box("WindowTransom", Vector3(0.07, 0.045, 1.08), Vector3(face_x + side * 0.165, window_y + 0.13, window_z), mats.hero_metal)
	_add_visual_box("WindowMullion", Vector3(0.07, 0.96, 0.045), Vector3(face_x + side * 0.165, window_y, window_z), mats.hero_metal)
	# Curtains and blinds sit just behind the glazing. Alternating the treatment
	# keeps repeated window bays from reading as copy-pasted empty rectangles.
	if (building_index + floor_index) % 2 == 0:
		for panel_side in [-1.0, 1.0]:
			var panel_z := window_z + float(panel_side) * 0.34
			_add_visual_box("WindowCurtainPanel", Vector3(0.018, 0.78, 0.29), Vector3(face_x + side * 0.082, window_y, panel_z), mats.hero_curtain)
			for fold in range(3):
				var fold_z := panel_z - 0.09 + float(fold) * 0.09
				_add_visual_box("CurtainFold", Vector3(0.022, 0.70, 0.022), Vector3(face_x + side * 0.088, window_y, fold_z), mats.hero_trim)
		_add_visual_box("CurtainRod", Vector3(0.035, 0.035, 1.12), Vector3(face_x + side * 0.085, window_y + 0.43, window_z), mats.hero_metal)
	else:
		_add_visual_box("BlindHeadRail", Vector3(0.04, 0.075, 1.02), Vector3(face_x + side * 0.082, window_y + 0.40, window_z), mats.hero_metal)
		for blind_index in range(5):
			var blind_y := window_y + 0.28 - float(blind_index) * 0.14
			_add_visual_box("BlindSlat", Vector3(0.025, 0.035, 0.96), Vector3(face_x + side * 0.086, blind_y, window_z), mats.hero_curtain)
		_add_visual_box("BlindCord", Vector3(0.018, 0.62, 0.018), Vector3(face_x + side * 0.10, window_y + 0.02, window_z + 0.39), mats.hero_metal)
	_hero_window_dressing_count += 1
	# One painted timber shutter is kept partly open; the opposite reveal stays clear.
	var shutter_side := -1.0 if (building_index + floor_index) % 2 == 0 else 1.0
	var shutter_z := window_z + shutter_side * 0.88
	var shutter_material: Material = mats.hero_paint_blue if building_index % 2 == 0 else mats.hero_paint_ochre
	_add_visual_box("TimberShutter", Vector3(0.10, 0.92, 0.17), Vector3(face_x + side * 0.23, window_y, shutter_z), shutter_material)
	for slat in range(5):
		_add_visual_box("ShutterSlat", Vector3(0.035, 0.035, 0.18), Vector3(face_x + side * 0.29, window_y - 0.34 + float(slat) * 0.17, shutter_z), mats.hero_metal)
	# Selected windows carry a shallow planter, not every bay.
	if (building_index + floor_index) % 3 == 0:
		_add_visual_box("WindowPlanter", Vector3(0.24, 0.18, 0.78), Vector3(face_x + side * 0.26, window_y - 0.84, window_z + shutter_side * 0.23), mats.wood)
		for plant in range(3):
			_add_visual_box("PlanterLeaf", Vector3(0.10, 0.16, 0.10), Vector3(face_x + side * 0.28, window_y - 0.68, window_z + shutter_side * (0.12 + float(plant) * 0.14)), mats.leaf)
	_hero_facade_detail_count += 1

func _build_drainage_ambience() -> void:
	# A localized water recording gives the drainage channel its own sound.
	var water_audio := AudioStreamPlayer3D.new()
	water_audio.name = "DrainageWater"
	var recording := preload("res://assets/audio/swale.ogg") as AudioStreamOggVorbis
	recording.loop = true
	water_audio.stream = recording
	water_audio.position = Vector3(27.5, 0.25, 29.0)
	water_audio.max_distance = 16.0
	water_audio.volume_db = -16.0
	water_audio.autoplay = DisplayServer.get_name() != "headless"
	add_child(water_audio)

 
func _build_utility_network() -> void:
	# Three timber poles and one batched cable assembly establish the familiar
	# overhead service silhouette without scattering individual wire objects.
	var pole_positions := [Vector3(-9.6, 0.0, -38.0), Vector3(-9.6, 0.0, 0.0), Vector3(-9.6, 0.0, 38.0)]
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.095
	pole_mesh.bottom_radius = 0.17
	pole_mesh.height = 7.2
	pole_mesh.radial_segments = 10
	var poles := MultiMesh.new()
	poles.transform_format = MultiMesh.TRANSFORM_3D
	poles.mesh = pole_mesh
	poles.instance_count = pole_positions.size()
	for index in range(pole_positions.size()):
		poles.set_instance_transform(index, Transform3D(Basis.IDENTITY, pole_positions[index] + Vector3(0, 3.6, 0)))
	var pole_batch := MultiMeshInstance3D.new()
	pole_batch.name = "CoastalTimberUtilityPoles"
	pole_batch.multimesh = poles
	pole_batch.material_override = mats.trunk
	pole_batch.add_to_group("utility_poles")
	add_child(pole_batch)
	_utility_pole_count = pole_positions.size()

	# Crossarms, pole steps and service boxes share the existing box-sector batches.
	for pole_position: Vector3 in pole_positions:
		_add_visual_box("UtilityCrossarm", Vector3(2.45, 0.16, 0.18), pole_position + Vector3(0, 6.42, 0), mats.hero_metal)
		for step in range(4):
			_add_visual_box("PoleStep", Vector3(0.42, 0.07, 0.07), pole_position + Vector3(0.19, 1.0 + float(step) * 0.48, 0), mats.hero_metal)
	_add_visual_box("StreetTransformer", Vector3(0.78, 0.92, 0.64), pole_positions[1] + Vector3(0.0, 5.25, 0.0), mats.hero_metal)
	_add_visual_box("TransformerCoolingRib", Vector3(0.12, 0.68, 0.58), pole_positions[1] + Vector3(0.45, 5.25, 0.0), mats.metal)

	var insulator_mesh := CylinderMesh.new()
	insulator_mesh.top_radius = 0.045
	insulator_mesh.bottom_radius = 0.075
	insulator_mesh.height = 0.24
	insulator_mesh.radial_segments = 8
	var insulators := MultiMesh.new()
	insulators.transform_format = MultiMesh.TRANSFORM_3D
	insulators.mesh = insulator_mesh
	insulators.instance_count = pole_positions.size() * 3
	var insulator_index := 0
	for pole_position: Vector3 in pole_positions:
		for offset in [-0.88, 0.0, 0.88]:
			var insulator_pos: Vector3 = pole_position + Vector3(float(offset), 6.60, 0.0)
			insulators.set_instance_transform(insulator_index, Transform3D(Basis.IDENTITY, insulator_pos))
			insulator_index += 1
	var insulator_batch := MultiMeshInstance3D.new()
	insulator_batch.name = "UtilityCeramicInsulators"
	insulator_batch.multimesh = insulators
	insulator_batch.material_override = mats.white
	add_child(insulator_batch)

	var wire_mesh := CylinderMesh.new()
	wire_mesh.top_radius = 0.016
	wire_mesh.bottom_radius = 0.022
	wire_mesh.height = 1.0
	wire_mesh.radial_segments = 6
	var wires := MultiMesh.new()
	wires.transform_format = MultiMesh.TRANSFORM_3D
	wires.mesh = wire_mesh
	wires.instance_count = 12
	var wire_index := 0
	for span_index in range(pole_positions.size() - 1):
		var start_z: float = pole_positions[span_index].z
		var end_z: float = pole_positions[span_index + 1].z
		for wire_offset in [-0.88, 0.0, 0.88]:
			var start := Vector3(-9.6 + float(wire_offset), 6.74, start_z)
			var end := Vector3(-9.6 + float(wire_offset), 6.74, end_z)
			var sag := (start + end) * 0.5 + Vector3(0, -0.52, 0)
			wires.set_instance_transform(wire_index, _utility_wire_transform(start, sag))
			wire_index += 1
			wires.set_instance_transform(wire_index, _utility_wire_transform(sag, end))
			wire_index += 1
	var wire_batch := MultiMeshInstance3D.new()
	wire_batch.name = "SaggedUtilityLines"
	wire_batch.multimesh = wires
	wire_batch.material_override = mats.hero_metal
	wire_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wire_batch.add_to_group("utility_lines")
	add_child(wire_batch)


func _utility_wire_transform(start: Vector3, end: Vector3) -> Transform3D:
	var axis := (end - start).normalized()
	var right := axis.cross(Vector3.UP).normalized()
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	var forward := right.cross(axis).normalized()
	var basis := Basis(right, axis, forward)
	basis = basis.scaled(Vector3(1.0, start.distance_to(end), 1.0))
	return Transform3D(basis, (start + end) * 0.5)


func _build_street_life() -> void:
	for position in [Vector3(-8, 0, -39), Vector3(8, 0, -7), Vector3(-8, 0, 17), Vector3(8, 0, 39), Vector3(-34, 0, -18), Vector3(34, 0, 28)]:
		_add_tree(position)
	_add_vehicle(Vector3(-3.7, 0, 15), -0.12, mats.paint_blue)
	_add_vehicle(Vector3(3.7, 0, -4), 0.08, mats.rust)
	_add_vehicle(Vector3(-35, 0, -25), 1.45, mats.paint_ochre)
	for i in range(8):
		var x := -31.0 + float(i % 4) * 4.2
		var z := -34.0 + float(i / 4) * 4.0
		_add_market_stall(Vector3(x, 0, z), i % 2 == 0)
	for i in range(10):
		var x := -4.0 + float(i % 5) * 2.0
		var z := 30.0 + float(i / 5) * 7.0
		_add_crate(Vector3(x, 0.0, z), i % 3 == 0)
	_add_lamp(Vector3(-7.0, 0, -21.0))
	_add_lamp(Vector3(7.0, 0, 21.0))
	_add_sign("KIJANI WARD", Vector3(0, 3.1, 49), mats.paint_ochre)
	_add_sign("OLD PORT MARKET", Vector3(-25, 3.3, -39), mats.paint_blue)

func _add_tree(pos: Vector3) -> void:
	_tree_canopy_count += 1
	# Tapered trunk and grouped branches preserve the street silhouette with
	# fewer separate render submissions than the old stack of prism crowns.
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.27
	trunk_mesh.height = 3.2
	trunk_mesh.radial_segments = 14
	trunk_mesh.rings = 3
	trunk.mesh = trunk_mesh
	trunk.position = pos + Vector3(0, 1.6, 0)
	trunk.material_override = mats.trunk
	add_child(trunk)

	var branch_mesh := CylinderMesh.new()
	branch_mesh.top_radius = 0.055
	branch_mesh.bottom_radius = 0.09
	branch_mesh.height = 1.0
	branch_mesh.radial_segments = 8
	var branch_batch := MultiMesh.new()
	branch_batch.transform_format = MultiMesh.TRANSFORM_3D
	branch_batch.mesh = branch_mesh
	branch_batch.instance_count = 3
	var branch_transforms := [
		Transform3D(Basis.from_euler(Vector3(0, 0, -0.78)) * Basis.from_scale(Vector3(1.0, 1.65, 1.0)), pos + Vector3(0, 2.25, 0)),
		Transform3D(Basis.from_euler(Vector3(0, 0, 0.78)) * Basis.from_scale(Vector3(1.0, 1.65, 1.0)), pos + Vector3(0, 2.25, 0)),
		Transform3D(Basis.from_euler(Vector3(0.78, 0.0, 0.0)) * Basis.from_scale(Vector3(1.0, 1.45, 1.0)), pos + Vector3(0, 2.35, 0))
	]
	for index in range(branch_transforms.size()):
		branch_batch.set_instance_transform(index, branch_transforms[index])
	var branches := MultiMeshInstance3D.new()
	branches.multimesh = branch_batch
	branches.material_override = mats.trunk
	branches.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(branches)

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 0.5
	crown_mesh.height = 1.0
	crown_mesh.radial_segments = 14
	crown_mesh.rings = 8
	var dark_leaf_transforms := [
		Transform3D(Basis.from_scale(Vector3(2.7, 1.10, 2.5)), pos + Vector3(0.0, 3.35, 0.0)),
		Transform3D(Basis.from_scale(Vector3(2.1, 1.25, 2.0)), pos + Vector3(-0.72, 3.78, 0.18)),
		Transform3D(Basis.from_scale(Vector3(2.15, 1.16, 2.05)), pos + Vector3(0.74, 3.70, -0.12))
	]
	var light_leaf_transforms := [
		Transform3D(Basis.from_scale(Vector3(1.65, 1.03, 1.55)), pos + Vector3(-0.12, 4.12, 0.30)),
		Transform3D(Basis.from_scale(Vector3(1.55, 0.92, 1.48)), pos + Vector3(0.55, 3.34, 0.62))
	]
	_add_tree_canopy_batch("TreeCanopyDark", crown_mesh, dark_leaf_transforms, mats.leaf)
	_add_tree_canopy_batch("TreeCanopyLight", crown_mesh, light_leaf_transforms, mats.leaf_light)


func _add_tree_canopy_batch(label: String, mesh: Mesh, transforms: Array, material: Material) -> void:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for index in range(transforms.size()):
		instances.set_instance_transform(index, transforms[index])
	var canopy := MultiMeshInstance3D.new()
	canopy.name = label
	canopy.multimesh = instances
	canopy.material_override = material
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	canopy.add_to_group("tree_canopy")
	add_child(canopy)

func _add_vehicle(pos: Vector3, yaw: float, paint: Material) -> void:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	_add_visual_box("VehicleBody", Vector3(2.0, 0.72, 4.0), Vector3(0, 0.78, 0), paint, root)
	_add_visual_box("VehicleCabin", Vector3(1.65, 0.72, 1.9), Vector3(0, 1.48, -0.12), mats.wall_dark, root)
	_add_visual_box("Windshield", Vector3(1.48, 0.48, 0.04), Vector3(0, 1.50, -1.09), mats.window, root)
	for side in [-1.0, 1.0]:
		for front_back in [-1.0, 1.0]:
			var wheel := MeshInstance3D.new()
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.38
			cylinder.bottom_radius = 0.38
			cylinder.height = 0.22
			wheel.mesh = cylinder
			wheel.position = Vector3(side * 1.0, 0.43, front_back * 1.28)
			wheel.rotation.z = PI * 0.5
			wheel.material_override = mats.metal
			root.add_child(wheel)

func _add_market_stall(pos: Vector3, striped: bool) -> void:
	_add_static_box("MarketCounter", Vector3(2.7, 0.9, 1.25), pos + Vector3(0, 0.45, 0), mats.wood)
	_add_visual_box("MarketCanopy", Vector3(3.0, 0.16, 1.7), pos + Vector3(0, 2.2, 0), mats.paint_ochre if striped else mats.paint_blue)
	for side in [-1.0, 1.0]:
		_add_visual_box("CanopyPost", Vector3(0.12, 2.0, 0.12), pos + Vector3(side * 1.3, 1.0, 0), mats.wood)

func _add_crate(pos: Vector3, stacked: bool) -> void:
	_add_static_box("SupplyCrate", Vector3(1.1, 0.85, 0.9), pos + Vector3(0, 0.42, 0), mats.wood)
	if stacked:
		_add_static_box("SupplyCrateTop", Vector3(0.85, 0.72, 0.85), pos + Vector3(0.12, 1.2, 0), mats.rust)

func _add_lamp(pos: Vector3) -> void:
	_add_visual_box("LampPost", Vector3(0.12, 5.2, 0.12), pos + Vector3(0, 2.6, 0), mats.metal)
	_add_visual_box("LampHead", Vector3(0.6, 0.16, 0.34), pos + Vector3(0, 5.15, 0), mats.window_lit)

func _add_sign(label: String, pos: Vector3, material: Material) -> void:
	_add_visual_box("DistrictSign", Vector3(7.0, 0.8, 0.15), pos, material)
	var text := Label3D.new()
	text.text = label
	text.font_size = 40
	text.pixel_size = 0.005
	text.position = pos + Vector3(0, 0, -0.12)
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.modulate = Color("f5e8d2")
	add_child(text)

func _build_landmarks() -> void:
	# Radio station is the story's first persistent safe contact.
	# Hand-built shelter room with an open entrance: the player can physically walk inside.
	_add_static_box("RadioStationFloor", Vector3(9.2, 0.12, 7.6), Vector3(0, -0.01, -29), mats.sidewalk)
	_add_static_box("RadioStationLeftWall", Vector3(0.34, 5.8, 7.6), Vector3(-4.55, 2.9, -29), mats.wall_cool)
	_add_static_box("RadioStationRightWall", Vector3(0.34, 5.8, 7.6), Vector3(4.55, 2.9, -29), mats.wall_cool)
	_add_static_box("RadioStationBackWall", Vector3(9.2, 5.8, 0.34), Vector3(0, 2.9, -32.7), mats.wall_cool)
	_add_static_box("RadioStationFrontLeft", Vector3(3.15, 5.8, 0.34), Vector3(-3.0, 2.9, -25.25), mats.wall_cool)
	_add_static_box("RadioStationFrontRight", Vector3(3.15, 5.8, 0.34), Vector3(3.0, 2.9, -25.25), mats.wall_cool)
	_add_static_box("RadioStationLintel", Vector3(3.0, 1.0, 0.34), Vector3(0, 5.35, -25.25), mats.wall_cool)
	_add_visual_box("RadioStationRoof", Vector3(9.8, 0.35, 8.2), Vector3(0, 5.85, -29), mats.roof)
	_add_visual_box("RadioDesk", Vector3(2.3, 0.92, 0.85), Vector3(0.4, 0.75, -31.2), mats.wood)
	_add_visual_box("RadioConsole", Vector3(1.45, 0.28, 0.48), Vector3(0.4, 1.32, -31.2), mats.metal)
	_add_visual_box("EmergencyBoard", Vector3(2.0, 1.25, 0.08), Vector3(-2.2, 2.3, -32.48), mats.paint_ochre)
	_add_visual_box("RadioAntenna", Vector3(0.18, 5.5, 0.18), Vector3(-2.8, 8.65, -29), mats.metal)
	_add_visual_box("RadioAntennaArm", Vector3(2.1, 0.12, 0.12), Vector3(-2.8, 9.4, -29), mats.metal)
	_add_sign("ROOFLINE RADIO", Vector3(0, 4.0, -24.9), mats.paint_blue)
	_add_survivor("MaraVisual", Vector3(3.0, 0.0, -29.0), mats.paint_ochre, Color("73513d"))
	_add_survivor("KitoVisual", Vector3(9.0, 0.0, -17.0), mats.paint_blue, Color("805c42"))
	# Water utility station at the eastern edge of the playable slice.
	_add_static_box("PumpStation", Vector3(8.0, 4.2, 7.2), Vector3(27, 2.1, 19), mats.wall_dark)
	_add_visual_box("PumpStationDoor", Vector3(1.8, 2.7, 0.12), Vector3(27, 1.35, 15.35), mats.metal)
	_add_sign("PUMP STATION 4", Vector3(27, 3.5, 15.25), mats.paint_ochre)

func _build_interactions() -> void:
	_add_interactable("relay_terminal", "Municipal Relay", Vector3(0, 0, 5.0), "Inspect the damaged relay terminal.")
	_add_interactable("radio_station", "Roofline Radio", Vector3(0, 0, -24.2), "A community radio shelter.")
	_add_interactable("mara_npc", "Mara Dube", Vector3(3.0, 0, -28.0), "Community organizer. Press E to speak.")
	_add_interactable("kito_npc", "Kito Rami", Vector3(9.0, 0, -17.0), "Courier and local scout. Press E to speak.")
	_add_interactable("safehouse_panel", "Shelter Control Panel", Vector3(-3.1, 0, -28.0), "Secure the shelter's power and doors.")
	_add_interactable("market_cache", "Market Supply Dispute", Vector3(-25.5, 0, -22.5), "A small crowd is arguing over supplies.")
	_add_interactable("pump_panel", "Pump Station Controls", Vector3(22.0, 0, 16.0), "The water controls are damaged.")
	_add_event_window_marker("KijaniWindowMarker", Vector3(-15.0, 0.0, -15.0))
	_add_event_window_marker("OldPortWindowMarker", Vector3(-27.0, 0.0, -40.0))

func _add_event_window_marker(marker_name: String, position: Vector3) -> void:
	var marker := Marker3D.new()
	marker.name = marker_name
	marker.position = position
	marker.add_to_group("event_window")
	add_child(marker)

func _add_market_stock_box(pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.name = "StockCarton"
	body.add_to_group("market_stock_cartons")
	body.position = pos
	body.rotation.y = yaw
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.38, 0.34, 0.51)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.17
	body.add_child(collision)
	var model := (preload("res://assets/props/cardboard_box_01/cardboard_box_01_1k.gltf") as PackedScene).instantiate()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).visibility_range_end = 24.0
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(model)
	add_child(body)

func _add_market_shelf(pos: Vector3, yaw: float, category: String, empty_flag: String, legacy_flag: String) -> void:
	var shelf := Node3D.new()
	shelf.set_script(preload("res://scripts/market_shelf.gd"))
	shelf.category = category
	shelf.empty_flag = empty_flag
	shelf.legacy_flag = legacy_flag
	shelf.position = pos
	shelf.rotation.y = yaw
	add_child(shelf)

func _add_interactable(target_id: String, display_name: String, pos: Vector3, hint: String, empty_flag: String = "", legacy_flag: String = "") -> void:
	var node := Area3D.new()
	node.set_script(preload("res://scripts/interactable.gd"))
	node.target_id = target_id
	node.display_name = display_name
	node.hint = hint
	node.empty_flag = empty_flag
	node.legacy_flag = legacy_flag
	node.position = pos + Vector3(0, 0.05, 0)
	add_child(node)

func _build_supplies() -> void:
	_add_pickup("radio_cell", 1, "Radio Cell", Vector3(7.2, 0.0, 0.5))
	_add_pickup("scrap", 1, "Electrical Scrap", Vector3(-7.3, 0.0, 11.0))
	_add_pickup("scrap", 1, "Copper Scrap", Vector3(8.1, 0.0, 12.7))
	_add_pickup("food", 1, "Canned Food", Vector3(-20.5, 0.0, -18.0))
	_add_pickup("food", 1, "Sealed Rations", Vector3(-30.0, 0.0, -19.0))
	_add_pickup("water", 1, "Bottled Water", Vector3(4.0, 0.0, 37.0))
	_add_pickup("food", 1, "Canned Beans", Vector3(33.0, 0.0, 0.0))

func _add_pickup(item_id: String, amount: int, display_name: String, pos: Vector3) -> void:
	var node := Area3D.new()
	node.set_script(preload("res://scripts/pickup.gd"))
	node.item_id = item_id
	node.amount = amount
	node.display_name = display_name
	node.position = pos
	add_child(node)

func _add_static_box(label: String, size: Vector3, pos: Vector3, material: Material, parent: Node = null) -> StaticBody3D:
	if parent == null:
		parent = self
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	body.add_child(mesh_node)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body

func _add_visual_box(label: String, size: Vector3, pos: Vector3, material: Material, parent: Node = null) -> void:
	if parent == null or parent == self:
		# Keep batches local to a street sector for useful frustum culling.
		var key := "%d:%d:%d" % [material.get_instance_id(), floori(pos.x / 24.0), floori(pos.z / 24.0)]
		if not _visual_batches.has(key):
			_visual_batches[key] = {"material": material, "transforms": []}
		var batch: Dictionary = _visual_batches[key]
		batch.transforms.append(Transform3D(Basis.from_scale(size), pos))
		return
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.material_override = material
	parent.add_child(mesh_node)

func _flush_visual_batches() -> void:
	var box := BoxMesh.new()
	for key in _visual_batches:
		var batch: Dictionary = _visual_batches[key]
		var transforms: Array = batch.transforms
		var instances := MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = box
		instances.instance_count = transforms.size()
		for index in range(transforms.size()):
			instances.set_instance_transform(index, transforms[index])
		var node := MultiMeshInstance3D.new()
		node.multimesh = instances
		node.material_override = batch.material
		add_child(node)
	_visual_batches.clear()

func _add_survivor(label: String, pos: Vector3, outfit: Material, skin_color: Color) -> void:
	var figure := HUMAN_VISUAL.new()
	figure.name = label
	figure.position = pos
	figure.configure(outfit.get("albedo_color"), skin_color, Color("665039"))
	add_child(figure)

func set_quality(level: String) -> void:
	quality_level = level if level in ["low", "balanced", "high"] else "balanced"
	for key in ["concrete", "sidewalk", "wall_warm", "wall_cool", "wall_pale", "wall_dark", "road", "hero_trim", "hero_wall_0", "hero_wall_1", "hero_wall_2", "hero_wall_3"]:
		var surface: StandardMaterial3D = mats[key]
		surface.normal_enabled = quality_level != "low"
	var probe := get_node_or_null("HeroReflectionProbe") as ReflectionProbe
	if probe:
		probe.visible = quality_level == "high"
	var sun := get_node_or_null("WarmCoastalSun") as DirectionalLight3D
	if sun:
		sun.shadow_enabled = quality_level != "low"
		sun.directional_shadow_max_distance = 30.0 if quality_level == "low" else (42.0 if quality_level == "balanced" else 58.0)
	var world_environment := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_environment and world_environment.environment:
		world_environment.environment.fog_density = 0.012 if quality_level == "low" else (0.008 if quality_level == "balanced" else 0.006)
	for reflection in get_tree().get_nodes_in_group("wet_reflection"):
		if is_ancestor_of(reflection):
			reflection.visible = true
	for batch in get_tree().get_nodes_in_group("market_food_batches"):
		if is_ancestor_of(batch) and batch.multimesh:
			batch.multimesh.visible_instance_count = 6 if quality_level == "low" else -1
	for light in get_tree().get_nodes_in_group("hero_practical"):
		if is_ancestor_of(light):
			light.visible = quality_level != "low"
	var fill := get_node_or_null("ShelterBounce") as OmniLight3D
	if fill:
		fill.light_energy = 0.14 if quality_level == "low" else (0.22 if quality_level == "balanced" else 0.28)
	var player := get_tree().get_first_node_in_group("player")
	if player:
		var camera := player.get_node_or_null("CameraPivot/Camera3D") as Camera3D
		if camera:
			camera.far = 56.0 if quality_level == "low" else (74.0 if quality_level == "balanced" else 90.0)
