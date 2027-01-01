extends CharacterBody3D

@export var move_speed: float = 1.55
@export var health: float = 55.0
@export var detection_range: float = 16.0
@export var attack_damage: float = 9.0
var attack_cooldown: float = 0.0
var wander_target: Vector3
var wander_timer: float = 0.0
var rng := RandomNumberGenerator.new()
var player: Node3D
var body_material: StandardMaterial3D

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
	torso.position.y = 0.94
	body_material = StandardMaterial3D.new()
	body_material.albedo_color = Color(0.22, 0.29, 0.27)
	body_material.roughness = 1.0
	torso.material_override = body_material
	add_child(torso)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.48
	head.mesh = head_mesh
	head.position = Vector3(0, 1.68, 0)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(0.43, 0.49, 0.42)
	head.material_override = head_mat
	add_child(head)
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.11
		arm_mesh.height = 0.76
		arm.mesh = arm_mesh
		arm.position = Vector3(side * 0.42, 0.94, -0.03)
		arm.rotation.z = side * -0.24
		arm.material_override = head_mat
		add_child(arm)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.34
	capsule.height = 1.72
	collision.shape = capsule
	collision.position.y = 0.90
	add_child(collision)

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
