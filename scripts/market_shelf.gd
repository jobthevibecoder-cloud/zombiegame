extends Node3D
## A fixed supermarket fixture with persistent, removable stock.

var category: String = "food"
var empty_flag: String = ""
var legacy_flag: String = ""
var _stock: Node3D
var _was_empty := false
var _initialized := false
var _metal: StandardMaterial3D
var _wood: StandardMaterial3D
var _sign: Label3D
var _box_batches: Dictionary = {}

func _ready() -> void:
	_metal = _material(Color("59676a"), 0.48, 0.48)
	_wood = _material(Color("827260"), 0.78, 0.08)
	var body := StaticBody3D.new()
	add_child(body)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.8, 1.55, 0.68)
	collision.shape = shape
	collision.position.y = 0.775
	body.add_child(collision)
	for x in [-1.34, 1.34]:
		for z in [-0.29, 0.29]:
			_box(Vector3(0.055, 1.6, 0.055), Vector3(x, 0.80, z), _metal)
	for y in [0.20, 0.64, 1.08, 1.52]:
		_box(Vector3(2.8, 0.065, 0.68), Vector3(0, y, 0), _wood)
		_box(Vector3(2.76, 0.055, 0.035), Vector3(0, y + 0.04, 0.34), _metal)
	_flush_boxes()
	_stock = Node3D.new()
	add_child(_stock)
	if category == "food":
		_add_scanned_food()
	else:
		var colors := [Color("b98a42"), Color("6f9b83"), Color("ad6753")] if category == "food" else ([Color("6fabb9"), Color("b7d2ca"), Color("477c9c")] if category == "water" else [Color("d4c6a5"), Color("76948a"), Color("bc8460")])
		var bands: Array[Transform3D] = []
		for color_index in range(3):
			var transforms: Array[Transform3D] = []
			for row in range(3):
				for column in range(8):
					# Leave gaps where the shelves have already been picked over.
					if (column + row * 3) % 7 == 0 or (column + row) % 3 != color_index:
						continue
					var size := Vector3(0.22, 0.29, 0.22) if category == "water" else Vector3(0.25, 0.25 + float(column % 2) * 0.06, 0.26)
					var position := Vector3(-1.12 + float(column) * 0.32, 0.235 + float(row) * 0.44 + size.y * 0.5, 0.0)
					transforms.append(Transform3D(Basis.from_scale(size), position))
					var band_size := Vector3(size.x * 1.012, 0.055, size.z * 1.012)
					bands.append(Transform3D(Basis.from_scale(band_size), position + Vector3(0, 0.015, 0)))
			var mesh: Mesh = BoxMesh.new()
			if category == "water":
				var bottle := CylinderMesh.new()
				bottle.top_radius = 0.40
				bottle.bottom_radius = 0.50
				bottle.height = 1.0
				bottle.radial_segments = 8
				mesh = bottle
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = mesh
			batch.instance_count = transforms.size()
			for i in range(transforms.size()):
				batch.set_instance_transform(i, transforms[i])
			var visual := MultiMeshInstance3D.new()
			visual.multimesh = batch
			visual.material_override = _material(colors[color_index], 0.55, 0.03)
			visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_stock.add_child(visual)
		var band_mesh: Mesh = BoxMesh.new()
		if category == "water":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = 0.5
			cylinder.bottom_radius = 0.5
			cylinder.height = 1.0
			cylinder.radial_segments = 8
			band_mesh = cylinder
		var band_batch := MultiMesh.new()
		band_batch.transform_format = MultiMesh.TRANSFORM_3D
		band_batch.mesh = band_mesh
		band_batch.instance_count = bands.size()
		for i in range(bands.size()):
			band_batch.set_instance_transform(i, bands[i])
		var band_visual := MultiMeshInstance3D.new()
		band_visual.multimesh = band_batch
		band_visual.material_override = _material(Color("e3d7b7"), 0.7, 0.0)
		band_visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stock.add_child(band_visual)
	var sign_label := Label3D.new()
	_sign = sign_label
	sign_label.text = {"food": "01  /  FOOD", "water": "02  /  WATER", "stock": "03  /  STORES"}.get(category, "STORES")
	sign_label.font_size = 28
	sign_label.pixel_size = 0.006
	sign_label.position = Vector3(0, 1.76, 0.34)
	sign_label.modulate = Color("e6d6b5")
	add_child(sign_label)
	WorldState.changed.connect(_refresh_stock)
	_refresh_stock()

func _add_scanned_food() -> void:
	# Batch each part of the sourced glTF set across the three shelves.
	var source := (preload("res://assets/props/long_life_food/long_life_food_1k.gltf") as PackedScene).instantiate()
	var parts := source.find_children("*", "MeshInstance3D", true, false)
	for part in parts:
		var mesh_node := part as MeshInstance3D
		var local_transform := mesh_node.transform
		var ancestor := mesh_node.get_parent()
		while ancestor is Node3D and ancestor != source:
			local_transform = (ancestor as Node3D).transform * local_transform
			ancestor = ancestor.get_parent()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh_node.mesh
		batch.instance_count = 12
		for row in range(3):
			for column_index in range(4):
				var column: int = [0, 2, 1, 3][column_index]
				var placement := Transform3D(Basis(Vector3.UP, 0.035 * float((row + column) % 3 - 1)), Vector3(-0.99 + float(column) * 0.66, 0.235 + float(row) * 0.44, 0.0))
				batch.set_instance_transform(column_index * 3 + row, placement * local_transform)
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = batch
		visual.add_to_group("market_food_batches")
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_stock.add_child(visual)
	source.free()

func _refresh_stock() -> void:
	var empty := WorldState.has_flag(empty_flag) or (not legacy_flag.is_empty() and WorldState.has_flag(legacy_flag))
	if not _initialized or empty != _was_empty:
		_initialized = true
		_was_empty = empty
		_stock.visible = not empty
		if _sign:
			_sign.modulate = Color("9a9d90") if empty else Color("e6d6b5")

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _box(size: Vector3, position: Vector3, material: Material) -> void:
	var key := material.get_instance_id()
	if not _box_batches.has(key):
		_box_batches[key] = {"material": material, "transforms": []}
	_box_batches[key].transforms.append(Transform3D(Basis.from_scale(size), position))

func _flush_boxes() -> void:
	for key in _box_batches:
		var batch_data: Dictionary = _box_batches[key]
		var transforms: Array = batch_data.transforms
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = BoxMesh.new()
		batch.instance_count = transforms.size()
		for i in range(transforms.size()):
			batch.set_instance_transform(i, transforms[i])
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = batch
		visual.material_override = batch_data.material
		add_child(visual)
	_box_batches.clear()
