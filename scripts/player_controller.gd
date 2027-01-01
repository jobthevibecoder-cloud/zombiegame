extends CharacterBody3D

signal stats_changed(health: float, stamina: float, hunger: float, thirst: float)
signal died

@export var walk_speed: float = 4.2
@export var sprint_speed: float = 6.4
@export var mouse_sensitivity: float = 0.0022
@export var melee_damage: float = 28.0
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var health: float = 100.0
var stamina: float = 100.0
var hunger: float = 100.0
var thirst: float = 100.0
var is_active: bool = false
var is_sprinting: bool = false
var attack_cooldown: float = 0.0
var noise_timer: float = 0.0
var _last_stats_emit: float = 0.0
var _visual_root: Node3D
var _touch_move: Vector2 = Vector2.ZERO
var _touch_sprint: bool = false

func _ready() -> void:
	add_to_group("player")
	_build_character()
	set_physics_process(false)

func _build_character() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "CharacterVisual"
	add_child(_visual_root)
	var jacket := _mat(Color(0.18, 0.29, 0.30))
	var trousers := _mat(Color(0.16, 0.19, 0.18))
	var skin := _mat(Color(0.40, 0.29, 0.22))
	var bag := _mat(Color(0.39, 0.30, 0.20))
	_add_capsule("Jacket", 0.36, 0.92, Vector3(0, 1.0, 0), jacket)
	_add_sphere("Head", 0.23, Vector3(0, 1.67, 0), skin)
	_add_box("Backpack", Vector3(0.48, 0.55, 0.22), Vector3(0, 1.06, 0.29), bag)
	for side in [-1.0, 1.0]:
		_add_capsule("Arm", 0.12, 0.68, Vector3(side * 0.43, 1.0, 0), jacket, Vector3(0, 0, side * -0.18))
		_add_capsule("Leg", 0.15, 0.76, Vector3(side * 0.18, 0.42, 0), trousers)

func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.94
	return mat

func _add_capsule(label: String, radius: float, height: float, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	node.mesh = mesh
	node.position = pos
	node.rotation = rot
	node.material_override = mat
	_visual_root.add_child(node)

func _add_sphere(label: String, radius: float, pos: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	node.mesh = mesh
	node.position = pos
	node.material_override = mat
	_visual_root.add_child(node)

func _add_box(label: String, size: Vector3, pos: Vector3, mat: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = pos
	node.material_override = mat
	_visual_root.add_child(node)

func activate(saved_position: Variant = null) -> void:
	is_active = true
	set_physics_process(true)
	if saved_position is Array and saved_position.size() == 3:
		global_position = Vector3(float(saved_position[0]), float(saved_position[1]), float(saved_position[2]))
	if not _is_touch_device():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _is_touch_device() -> bool:
	return DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")

func deactivate() -> void:
	is_active = false
	_touch_move = Vector2.ZERO
	_touch_sprint = false
	set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if not is_active or get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_pivot.rotation.y -= event.relative.x * mouse_sensitivity
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * mouse_sensitivity, -0.72, 0.36)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_interact()
		elif event.keycode == KEY_ESCAPE:
			var game := get_tree().get_first_node_in_group("game_root")
			if game and game.has_method("toggle_pause"):
				game.toggle_pause()
	elif event is InputEventMouseButton and event.pressed and not _is_touch_device():
		if event.button_index == MOUSE_BUTTON_LEFT:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			else:
				_attack()

func _physics_process(delta: float) -> void:
	if not is_active or get_tree().paused:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var input_dir := _touch_move
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D): input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S): input_dir.y += 1.0
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
	var yaw := camera_pivot.rotation.y
	var forward := Vector3(sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, sin(yaw))
	var direction := (right * input_dir.x + forward * -input_dir.y).normalized()
	is_sprinting = (_touch_sprint or Input.is_key_pressed(KEY_SHIFT)) and stamina > 2.0 and direction.length() > 0.1
	var speed := sprint_speed if is_sprinting else walk_speed
	if Input.is_key_pressed(KEY_CTRL):
		speed *= 0.58
	if direction.length() > 0.08:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(-direction.x, -direction.z), 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)
	velocity.y -= 24.0 * delta
	move_and_slide()
	if is_sprinting:
		stamina = maxf(0.0, stamina - 20.0 * delta)
	else:
		stamina = minf(100.0, stamina + 12.0 * delta)
	hunger = maxf(0.0, hunger - 0.055 * delta)
	thirst = maxf(0.0, thirst - 0.085 * delta)
	if hunger < 18.0 or thirst < 18.0:
		health = maxf(0.0, health - 0.5 * delta)
	noise_timer -= delta
	if direction.length() > 0.1 and noise_timer <= 0.0:
		EventDirector.emit_noise(global_position, 18.0 if is_sprinting else 8.0, "sprinting" if is_sprinting else "footsteps")
		noise_timer = 0.7 if is_sprinting else 1.15
	WorldState.advance_time(delta * (0.42 if is_sprinting else 0.30))
	if Time.get_ticks_msec() / 1000.0 - _last_stats_emit > 0.16:
		_last_stats_emit = Time.get_ticks_msec() / 1000.0
		stats_changed.emit(health, stamina, hunger, thirst)
	if health <= 0.0:
		died.emit()
		deactivate()

func set_touch_move(value: Vector2) -> void:
	_touch_move = value.limit_length(1.0)

func set_touch_sprint(active: bool) -> void:
	_touch_sprint = active

func apply_touch_look(relative: Vector2) -> void:
	if not is_active or get_tree().paused:
		return
	camera_pivot.rotation.y -= relative.x * mouse_sensitivity * 1.25
	camera.rotation.x = clampf(camera.rotation.x - relative.y * mouse_sensitivity * 1.25, -0.72, 0.36)

func get_qa_camera_state() -> Dictionary:
	return {"yaw": camera_pivot.rotation.y, "pitch": camera.rotation.x}

func perform_interaction() -> void:
	_interact()

func perform_attack() -> void:
	_attack()

func _interact() -> void:
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z * 4.6)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 2
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	var collider = hit.get("collider")
	if collider and collider.has_method("interact"):
		collider.interact(self)
	elif collider and collider.get_parent() and collider.get_parent().has_method("interact"):
		collider.get_parent().interact(self)

func _attack() -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.62
	EventDirector.emit_noise(global_position, 23.0, "melee")
	var from := camera.global_position
	var to := from + (-camera.global_transform.basis.z * 2.15)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider = hit.get("collider")
		if collider and collider.is_in_group("infected") and collider.has_method("take_damage"):
			collider.take_damage(melee_damage)
			var game := get_tree().get_first_node_in_group("game_root")
			if game and game.has_method("show_notification"):
				game.show_notification("You struck the infected.")

func take_damage(amount: float) -> void:
	health = maxf(0.0, health - amount)
	stats_changed.emit(health, stamina, hunger, thirst)
	if health <= 0.0:
		died.emit()

func use_supply(item_id: String) -> bool:
	if item_id not in ["food", "water", "medicine"]:
		return false
	if not WorldState.consume_item(item_id, 1):
		return false
	match item_id:
		"food": hunger = minf(100.0, hunger + 35.0)
		"water": thirst = minf(100.0, thirst + 45.0)
		"medicine": health = minf(100.0, health + 38.0)
	stats_changed.emit(health, stamina, hunger, thirst)
	return true

func get_save_values() -> Dictionary:
	return {"health": health, "stamina": stamina, "hunger": hunger, "thirst": thirst}

func apply_save_values(values: Dictionary) -> void:
	health = float(values.get("health", 100.0))
	stamina = float(values.get("stamina", 100.0))
	hunger = float(values.get("hunger", 100.0))
	thirst = float(values.get("thirst", 100.0))
	stats_changed.emit(health, stamina, hunger, thirst)
