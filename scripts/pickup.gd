extends Area3D

@export var item_id: String = "scrap"
@export var amount: int = 1
@export var display_name: String = "Supplies"
var _phase: float = 0.0

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	monitoring = true
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.9
	shape_node.shape = sphere
	add_child(shape_node)
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.62, 0.42, 0.48)
	mesh_node.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _item_color(item_id)
	mat.roughness = 0.88
	mesh_node.material_override = mat
	mesh_node.position.y = 0.48
	add_child(mesh_node)
	var label := Label3D.new()
	label.text = display_name.to_upper()
	label.font_size = 24
	label.pixel_size = 0.004
	label.position.y = 1.05
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.87, 0.90, 0.83)
	add_child(label)
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_phase += delta
	if get_child_count() > 2:
		var item_mesh := get_child(2) as MeshInstance3D
		if item_mesh:
			item_mesh.position.y = 0.48 + sin(_phase * 2.0) * 0.07
			item_mesh.rotation.y += delta * 0.42

func _item_color(id: String) -> Color:
	match id:
		"food": return Color(0.66, 0.46, 0.25)
		"medicine": return Color(0.75, 0.82, 0.72)
		"radio_cell": return Color(0.76, 0.68, 0.30)
		"water": return Color(0.30, 0.57, 0.69)
		_: return Color(0.50, 0.55, 0.53)

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	WorldState.add_item(item_id, amount)
	MissionManager.on_item_collected(item_id)
	var game := get_tree().get_first_node_in_group("game_root")
	if game and game.has_method("show_notification"):
		game.show_notification("Collected %d %s" % [amount, display_name.to_lower()])
	queue_free()
