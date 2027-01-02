extends CharacterBody3D

@export var move_speed: float = 1.55
@export var health: float = 55.0
@export var detection_range: float = 16.0
@export var attack_damage: float = 9.0
@export_range(0, 3, 1) var visual_variant: int = 0
var attack_cooldown: float = 0.0
var wander_target: Vector3
var wander_timer: float = 0.0
var rng := RandomNumberGenerator.new()
var player: Node3D
var body_material: StandardMaterial3D
var _arm_pivots: Array[Node3D] = []
var _leg_pivots: Array[Node3D] = []
var _walk_phase: float = 0.0

func _ready() -> void:
	add_to_group("infected")
	rng.randomize()
	player = get_tree().get_first_node_in_group("player")
	wander_target = global_position + Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5))
	_build_visual()

func _build_visual() -> void:
	var torso := MeshInstance3D.new()
	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.34
	torso_mesh.height = 1.18
	torso.mesh = torso_mesh
	torso.position.y = 1.12
	body_material = StandardMaterial3D.new()
	body_material.albedo_color = Color(0.22, 0.29, 0.27)
	body_material.roughness = 1.0
	torso.material_override = body_material
	add_child(torso)

	var torn_cloth := StandardMaterial3D.new()
	torn_cloth.albedo_color = Color("343a35")
	torn_cloth.roughness = 0.98
	var exposed := StandardMaterial3D.new()
	exposed.albedo_color = Color("786d59")
	exposed.roughness = 1.0
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color("b6ac91")
	bone.roughness = 0.96
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("171b19")
	dark.roughness = 0.92
	var pale_eye := StandardMaterial3D.new()
	pale_eye.albedo_color = Color("c3bda4")
	pale_eye.roughness = 0.72
	var cloth_variants := [Color("303734"), Color("454044"), Color("373d45"), Color("4a4237")]
	var skin_variants := [Color("777d68"), Color("8b765e"), Color("697a73"), Color("87745f")]
	var variant_index := posmod(visual_variant, cloth_variants.size())
	body_material.albedo_color = cloth_variants[variant_index]
	torn_cloth.albedo_color = cloth_variants[(variant_index + 1) % cloth_variants.size()]
	exposed.albedo_color = skin_variants[variant_index]
	var boot_mat := StandardMaterial3D.new()
	boot_mat.albedo_color = Color("282a27")
	boot_mat.roughness = 1.0

	# Uneven neck and head tilt make the silhouette feel less mannequin-like.
	_add_oval(Vector3(0.15, 0.20, 0.15), Vector3(0, 1.72, -0.015), exposed)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.48
	head_mesh.radial_segments = 16
	head_mesh.rings = 10
	head.mesh = head_mesh
	head.position = Vector3(0, 1.91, -0.025)
	head.rotation.z = -0.08
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = skin_variants[variant_index].lightened(0.06)
	head_mat.roughness = 0.95
	head.material_override = head_mat
	add_child(head)
	_add_oval(Vector3(0.26, 0.12, 0.24), Vector3(0, 2.08, 0.015), dark)
	for eye_side in [-1.0, 1.0]:
		_add_oval(Vector3(0.05, 0.055, 0.028), Vector3(eye_side * 0.09, 1.96, -0.235), pale_eye)
		_add_oval(Vector3(0.022, 0.03, 0.015), Vector3(eye_side * 0.09, 1.96, -0.259), dark)
	_add_oval(Vector3(0.12, 0.035, 0.025), Vector3(0, 1.81, -0.241), dark)
	_add_oval(Vector3(0.07, 0.07, 0.04), Vector3(0, 1.91, -0.24), exposed)

	# Ragged shirt panels and visible damage break up the torso capsule.
	_add_oval(Vector3(0.23, 0.18, 0.035), Vector3(-0.17, 1.24, -0.19), torn_cloth)
	_add_oval(Vector3(0.17, 0.13, 0.03), Vector3(0.19, 0.98, -0.19), exposed)
	_add_oval(Vector3(0.09, 0.15, 0.025), Vector3(0.02, 1.27, -0.205), torn_cloth)
	_add_oval(Vector3(0.08, 0.06, 0.03), Vector3(0.18, 1.30, -0.20), exposed)
	_add_oval(Vector3(0.34, 0.20, 0.22), Vector3(0, 0.72, 0), torn_cloth)

	# Articulated arms hang forward in a loose, uneven zombie posture.
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.38, 1.42, -0.015)
		shoulder.rotation.z = side * -0.18
		add_child(shoulder)
		_arm_pivots.append(shoulder)
		_add_capsule(shoulder, 0.13, 0.78, Vector3(0, -0.29, -0.025), head_mat)
		_add_capsule(shoulder, 0.105, 0.68, Vector3(side * 0.025, -0.78, -0.075), exposed)
		_add_oval_local(shoulder, Vector3(0.10, 0.13, 0.09), Vector3(side * 0.035, -1.06, -0.085), exposed)
		for finger in range(3):
			_add_oval_local(shoulder, Vector3(0.025, 0.11, 0.03), Vector3(side * (0.02 + float(finger) * 0.035), -1.16, -0.09), exposed)

	# Two leg pivots, knees and worn boots give the infected a proper walk cycle.
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.17, 0.96, 0)
		add_child(hip)
		_leg_pivots.append(hip)
		_add_capsule(hip, 0.16, 0.70, Vector3(0, -0.18, 0), torn_cloth)
		var knee := Node3D.new()
		knee.position = Vector3(0, -0.42, 0)
		hip.add_child(knee)
		_add_capsule(knee, 0.13, 0.52, Vector3(0, -0.18, 0.015), exposed)
		_add_box(knee, Vector3(0.25, 0.14, 0.38), Vector3(0, -0.43, -0.09), boot_mat)
		_add_oval_local(knee, Vector3(0.13, 0.07, 0.20), Vector3(0, -0.45, -0.17), boot_mat)

	var collision := CollisionShape3D.new()
	collision.name = "InfectedBodyCollider"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.95
	collision.shape = capsule
	collision.position.y = 1.0
	add_child(collision)


func _add_oval(dimensions: Vector3, pos: Vector3, material: Material) -> void:
	_add_oval_local(self, dimensions, pos, material)


func _add_oval_local(parent: Node3D, dimensions: Vector3, pos: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	sphere.radial_segments = 12
	sphere.rings = 8
	mesh.mesh = sphere
	mesh.scale = dimensions
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)


func _add_capsule(parent: Node3D, radius: float, height: float, pos: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	capsule.radial_segments = 10
	mesh.mesh = capsule
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> void:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.position = pos
	mesh.material_override = material
	parent.add_child(mesh)


func _animate_visual(delta: float, movement: float) -> void:
	_walk_phase = fmod(_walk_phase + delta * (4.6 + movement * 3.2), TAU)
	var stride := sin(_walk_phase) * clampf(movement, 0.0, 1.0) * 0.48
	for index in range(_leg_pivots.size()):
		var swing := stride if index == 0 else -stride
		_leg_pivots[index].rotation.x = lerpf(_leg_pivots[index].rotation.x, swing, minf(delta * 10.0, 1.0))
	for index in range(_arm_pivots.size()):
		var swing := -stride * 0.6 if index == 0 else stride * 0.6
		_arm_pivots[index].rotation.x = lerpf(_arm_pivots[index].rotation.x, swing - 0.16, minf(delta * 8.0, 1.0))

func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	var to_player := player.global_position - global_position
	var distance := to_player.length()
	var noise_position: Vector3 = EventDirector.get_meta("last_noise_position", Vector3(99999, 0, 99999))
	var noise_radius := float(EventDirector.get_meta("last_noise_radius", 0.0))
	var noise_time := float(EventDirector.get_meta("last_noise_time", -999.0))
	var now := Time.get_ticks_msec() / 1000.0
	var hears_noise := now - noise_time < 8.0 and global_position.distance_to(noise_position) <= noise_radius
	var target := wander_target
	var speed := move_speed * 0.48
	if distance < detection_range or hears_noise:
		target = player.global_position if distance < detection_range else noise_position
		speed = move_speed * (1.55 if distance < 7.0 else 1.0)
		if distance < 1.45 and attack_cooldown <= 0.0 and player.has_method("take_damage"):
			player.take_damage(attack_damage)
			attack_cooldown = 1.25
	else:
		wander_timer -= delta
		if wander_timer <= 0.0 or global_position.distance_to(wander_target) < 1.0:
			wander_target = global_position + Vector3(rng.randf_range(-7, 7), 0, rng.randf_range(-7, 7))
			wander_timer = rng.randf_range(2.5, 5.0)
	var flat := target - global_position
	flat.y = 0
	if flat.length() > 0.15:
		var direction := flat.normalized()
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		rotation.y = atan2(-direction.x, -direction.z)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 4.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 4.0 * delta)
	velocity.y -= 24.0 * delta
	move_and_slide()
	_animate_visual(delta, Vector2(velocity.x, velocity.z).length() / maxf(move_speed * 1.55, 0.01))

func take_damage(amount: float) -> void:
	health -= amount
	if body_material:
		body_material.albedo_color = Color(0.54, 0.22, 0.19)
		var timer := get_tree().create_timer(0.16)
		timer.timeout.connect(func():
			if is_instance_valid(self) and body_material:
				body_material.albedo_color = Color(0.22, 0.29, 0.27)
		)
	if health <= 0.0:
		queue_free()
