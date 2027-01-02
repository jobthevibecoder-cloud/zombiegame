extends Node

func _ready() -> void:
	var failures: Array[String] = []
	var player := load("res://scenes/player.tscn").instantiate() as CharacterBody3D
	add_child(player)
	var hud := load("res://scripts/hud.gd").new()
	add_child(hud)
	hud.show_game()
	var damage_events: Array[Dictionary] = []
	player.damage_taken.connect(func(amount: float, health_remaining: float) -> void:
		damage_events.append({"amount": amount, "health": health_remaining})
		hud.show_damage_feedback(amount, health_remaining)
	)
	player.activate()
	player.take_damage(12.0)
	if absf(player.health - 88.0) > 0.01:
		failures.append("First infected hit should reduce health by 12.")
	if damage_events.size() != 1 or damage_events[0].amount != 12.0:
		failures.append("Player should emit one damage event for the accepted hit.")
	if hud.damage_flash_overlay == null or not hud.damage_flash_overlay.visible:
		failures.append("HUD should show the red damage flash after a hit.")
	if hud.damage_feedback_label == null or not hud.damage_feedback_label.visible or not hud.damage_feedback_label.text.contains("12 HP"):
		failures.append("HUD should identify the damage amount.")

	player.take_damage(15.0)
	if absf(player.health - 88.0) > 0.01 or damage_events.size() != 1:
		failures.append("A second overlapping hit should be blocked by the short grace period.")

	await get_tree().create_timer(player.damage_grace_period + 0.10).timeout
	player.take_damage(9.0)
	if absf(player.health - 79.0) > 0.01 or damage_events.size() != 2:
		failures.append("A new hit should be accepted after the grace period.")

	player.deactivate()
	if failures.is_empty():
		print("[PASS] Survival damage feedback and hit grace")
		get_tree().quit(0)
	else:
		for failure in failures:
			push_error(failure)
		get_tree().quit(1)
