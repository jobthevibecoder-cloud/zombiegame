extends CharacterBody3D

const HUMAN_VISUAL := preload("res://scripts/human_visual.gd")
const CHARACTER_PILOT_RELATIVE_PATH := "assets/characters/job_pilot.glb"
const FOOTSTEP_SOUNDS := [preload("res://assets/audio/concrete_step_166509.mp3"), preload("res://assets/audio/concrete_step_166507.mp3")]

signal stats_changed(health: float, stamina: float, hunger: float, thirst: float)
signal died
signal interaction_focus_changed(label: String)
signal damage_taken(amount: float, health_remaining: float)

@export var walk_speed: float = 4.2
@export var sprint_speed: float = 6.4
@export var jump_velocity: float = 6.5
const JUMP_COST := 8.0
const JUMP_BUFFER := 0.12
const COYOTE_TIME := 0.10
@export var mouse_sensitivity: float = 0.0022
@export var melee_damage: float = 28.0
@export_range(0.0, 1.0, 0.05) var damage_grace_period: float = 0.45
@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D

var health: float = 100.0
var stamina: float = 100.0
var hunger: float = 100.0
var thirst: float = 100.0
var is_active: bool = false
var is_sprinting: bool = false
var attack_cooldown: float = 0.0
var _damage_grace_timer: float = 0.0
var noise_timer: float = 0.0
var _last_stats_emit: float = 0.0
var _visual_root: Node3D
var _animation_player: AnimationPlayer
var _visual_yaw_offset: float = 0.0
var _touch_move: Vector2 = Vector2.ZERO
var _touch_sprint: bool = false
var _focus_timer := 0.0
var _focus_label := ""
var jump_count := 0
var _jump_buffer := 0.0
var _coyote := 0.0
var _step_audio: AudioStreamPlayer3D
var _step_cooldown := 0.12
var footstep_count := 0

func _ready() -> void:
	add_to_group("player")
	_build_character()
	_step_audio = AudioStreamPlayer3D.new()
	_step_audio.name = "Footsteps"
	_step_audio.position.y = 0.10
	_step_audio.max_distance = 18.0
	_step_audio.volume_db = -12.0
	add_child(_step_audio)
	set_physics_process(false)

func _build_character() -> void:
	# The rigged GLB is fetched from its licensed source during cloud builds.
	# A procedural fallback keeps source checkouts playable before the fetch step.
	var pilot_path := "res://" + CHARACTER_PILOT_RELATIVE_PATH
	if ResourceLoader.exists(pilot_path):
		var pilot_scene := ResourceLoader.load(pilot_path) as PackedScene
		if pilot_scene:
			var model_instance := pilot_scene.instantiate() as Node3D
			if model_instance:
				var animation_nodes := model_instance.find_children("*", "AnimationPlayer", true, false)
				if not animation_nodes.is_empty():
					var candidate_player := animation_nodes[0] as AnimationPlayer
					var required_clips := ["Idle", "Walk", "Run", "Wave"]
					var clips_ready := candidate_player != null
					if candidate_player:
						for clip_name in required_clips:
							clips_ready = clips_ready and candidate_player.has_animation(clip_name)
					if clips_ready:
						_visual_root = model_instance
						_visual_root.name = "CharacterVisual"
						_visual_yaw_offset = PI
						_visual_root.rotation.y = _visual_yaw_offset
						add_child(_visual_root)
						_animation_player = candidate_player
						_animation_player.play("Idle")
						return
				model_instance.free()
	_visual_root = HUMAN_VISUAL.new()
	_visual_root.name = "CharacterVisual"
	add_child(_visual_root)
	_visual_root.call("configure", Color("354e50"), Color("73513d"), Color("665039"))

func _update_visual_animation(movement: float, delta: float) -> void:
	if _animation_player:
		var next_animation := "Idle"
		if movement > 0.08:
			next_animation = "Run" if is_sprinting else "Walk"
		if not _animation_player.has_animation(next_animation):
			next_animation = "Idle"
		if _animation_player.current_animation != next_animation or not _animation_player.is_playing():
			_animation_player.play(next_animation, 0.16)
	elif _visual_root and _visual_root.has_method("animate"):
		_visual_root.call("animate", movement, delta)

func activate(saved_position: Variant = null) -> void:
	camera.make_current()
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
	if _step_audio:
		_step_audio.stop()
	_step_cooldown = 0.12
	_jump_buffer = 0.0
	_coyote = 0.0
	_touch_move = Vector2.ZERO
	_touch_sprint = false
	set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(event: InputEvent) -> void:
	if not is_active or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		request_jump()
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_look_by(event.relative, mouse_sensitivity)

func _look_by(relative: Vector2, sensitivity: float) -> void:
	camera_pivot.rotation.y = wrapf(camera_pivot.rotation.y - relative.x * sensitivity, -PI, PI)
	camera.rotation.x = clampf(camera.rotation.x - relative.y * sensitivity, -1.15, 0.95)

func _unhandled_input(event: InputEvent) -> void:
	if not is_active or get_tree().paused:
		return
	if event is InputEventKey and event.pressed and not event.echo:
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
	_damage_grace_timer = maxf(0.0, _damage_grace_timer - delta)
	var input_dir := _touch_move
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D): input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S): input_dir.y += 1.0
	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()
	var look_axis := 0.0
	if Input.is_key_pressed(KEY_LEFT): look_axis -= 1.0
	if Input.is_key_pressed(KEY_RIGHT): look_axis += 1.0
	if look_axis != 0.0:
		_look_by(Vector2(look_axis * 550.0 * delta, 0), mouse_sensitivity)
	if Input.is_key_pressed(KEY_UP): _look_by(Vector2(0, -400.0 * delta), mouse_sensitivity)
	if Input.is_key_pressed(KEY_DOWN): _look_by(Vector2(0, 400.0 * delta), mouse_sensitivity)
	var yaw := camera_pivot.rotation.y
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var direction := (right * input_dir.x + forward * -input_dir.y).normalized()
	is_sprinting = (_touch_sprint or Input.is_key_pressed(KEY_SHIFT)) and stamina > 2.0 and direction.length() > 0.1
	var speed := sprint_speed if is_sprinting else walk_speed
	if Input.is_key_pressed(KEY_CTRL):
		speed *= 0.58
	if direction.length() > 0.08:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		_visual_root.rotation.y = lerp_angle(_visual_root.rotation.y, atan2(-direction.x, -direction.z) + _visual_yaw_offset, 10.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)
	_coyote = COYOTE_TIME if is_on_floor() else maxf(0.0, _coyote - delta)
	if _jump_buffer > 0.0 and _coyote > 0.0 and stamina >= JUMP_COST:
		jump_count += 1
		velocity.y = jump_velocity
		stamina = maxf(0.0, stamina - JUMP_COST)
		_jump_buffer = 0.0
		_coyote = 0.0
	else:
		_jump_buffer = maxf(0.0, _jump_buffer - delta)
	velocity.y -= 24.0 * delta
	move_and_slide()
	_update_footsteps(delta)
	_update_camera_distance()
	_focus_timer += delta
	if _focus_timer >= 0.12:
		_focus_timer = 0.0
		_update_interaction_focus()
	_update_visual_animation(direction.length(), delta)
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
		deactivate()
		died.emit()

func _update_footsteps(delta: float) -> void:
	var horizontal_speed := Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if not is_on_floor() or horizontal_speed < 1.0:
		_step_cooldown = 0.12
		return
	_step_cooldown -= delta
	if _step_cooldown > 0.0:
		return
	footstep_count += 1
	if _step_audio and DisplayServer.get_name() != "headless":
		_step_audio.stream = FOOTSTEP_SOUNDS[footstep_count % FOOTSTEP_SOUNDS.size()]
		_step_audio.pitch_scale = 1.03 if footstep_count % 2 == 0 else 0.97
		_step_audio.play()
	_step_cooldown = 0.28 if is_sprinting else 0.42

func request_jump() -> void:
	if is_active and not get_tree().paused:
		_jump_buffer = JUMP_BUFFER

func set_touch_move(value: Vector2) -> void:
	_touch_move = value.limit_length(1.0)

func set_touch_sprint(active: bool) -> void:
	_touch_sprint = active

func apply_touch_look(relative: Vector2) -> void:
	if not is_active or get_tree().paused:
		return
	_look_by(relative, mouse_sensitivity * 1.25)

func _update_camera_distance() -> void:
	# Sample the camera's centre and outer edges so corners do not slip through walls.
	var origin := camera_pivot.global_position
	var desired := camera_pivot.to_global(Vector3(0, 0.12, 5.15))
	var ray_offsets := [
		Vector3.ZERO,
		Vector3(-0.22, 0.0, 0.0),
		Vector3(0.22, 0.0, 0.0),
		Vector3(0.0, -0.18, 0.0),
		Vector3(0.0, 0.18, 0.0)
	]
	var closest_distance := 5.15
	var basis := camera_pivot.global_transform.basis
	for local_offset in ray_offsets:
		var world_offset: Vector3 = basis * local_offset
		var ray_origin := origin + world_offset
		var ray_end := desired + world_offset
		var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end, 1, [get_rid()])
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var clearance := ray_origin.distance_to(hit.position) - 0.35
			closest_distance = minf(closest_distance, maxf(0.65, clearance))
	camera.position = Vector3(0, 0.12, closest_distance)

func get_qa_camera_state() -> Dictionary:
	return {"yaw": camera_pivot.rotation.y, "pitch": camera.rotation.x}

func perform_interaction() -> void:
	_interact()

func perform_attack() -> void:
	_attack()

func get_focused_interaction() -> Node:
	var origin := camera_pivot.global_position
	var end := origin + (-camera.global_transform.basis.z * 4.6)
	var query := PhysicsRayQueryParameters3D.create(origin, end, 2)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var target: Node = hit.get("collider")
	if not target or not target.has_method("interact"):
		return null
	# A wall between the player and the shelf blocks interaction.
	var wall_query := PhysicsRayQueryParameters3D.create(origin, end, 1, [get_rid()])
	var wall := get_world_3d().direct_space_state.intersect_ray(wall_query)
	if not wall.is_empty() and origin.distance_to(wall.position) + 0.20 < origin.distance_to(hit.position):
		return null
	return target

func _update_interaction_focus() -> void:
	var target := get_focused_interaction()
	var label := ""
	if target and target.has_method("get_prompt"):
		var prefix := "ACT  /  " if _is_touch_device() else "E  /  "
		label = prefix + str(target.get_prompt())
	if label != _focus_label:
		_focus_label = label
		interaction_focus_changed.emit(label)

func _interact() -> void:
	var target := get_focused_interaction()
	if target:
		target.interact(self)
		_update_interaction_focus()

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
	if not is_active or health <= 0.0 or amount <= 0.0 or _damage_grace_timer > 0.0:
		return
	var applied_damage := minf(amount, health)
	health = maxf(0.0, health - applied_damage)
	_damage_grace_timer = damage_grace_period
	stats_changed.emit(health, stamina, hunger, thirst)
	damage_taken.emit(applied_damage, health)
	if health <= 0.0:
		deactivate()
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
