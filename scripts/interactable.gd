extends Area3D

@export var target_id: String = "unknown"
@export var display_name: String = "Interact"
@export var hint: String = "Press E to interact"
@export var empty_flag: String = ""
@export var legacy_flag: String = ""

func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.15
	shape_node.shape = sphere
	add_child(shape_node)
	var marker := MeshInstance3D.new()
	var ring := CylinderMesh.new()
	ring.top_radius = 0.42
	ring.bottom_radius = 0.42
	ring.height = 0.055
	marker.mesh = ring
	marker.position.y = 0.08
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.84, 0.62, 0.35, 0.82)
	material.emission_enabled = true
	material.emission = Color(0.35, 0.16, 0.06)
	marker.material_override = material
	add_child(marker)
	var label := Label3D.new()
	label.text = display_name.to_upper()
	label.font_size = 34
	label.pixel_size = 0.0045
	label.position = Vector3(0, 1.65, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.95, 0.86, 0.70)
	add_child(label)

func interact(_player: Node) -> void:
	var game := get_tree().get_first_node_in_group("game_root")
	if game and game.has_method("handle_interaction"):
		game.handle_interaction(target_id)

func is_searched() -> bool:
	return (not empty_flag.is_empty() and WorldState.has_flag(empty_flag)) or (not legacy_flag.is_empty() and WorldState.has_flag(legacy_flag))

func get_prompt() -> String:
	if is_searched():
		return display_name + " searched"
	return hint
