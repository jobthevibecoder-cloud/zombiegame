extends CanvasLayer

const WARD_MAP := preload("res://scripts/ward_map.gd")

signal restart_requested
signal menu_start
signal menu_continue
signal menu_quit
signal pause_resume
signal save_requested
signal choice_made(choice_id: String)
signal supply_requested(item_id: String)
signal quality_selected(level: String)
signal touch_move_changed(direction: Vector2)
signal touch_look_changed(relative: Vector2)
signal touch_attack_requested
signal touch_interact_requested
signal touch_sprint_changed(active: bool)
signal touch_jump_requested
signal touch_pause_requested
signal touch_journal_requested
signal touch_supply_requested(item_id: String)

var root_ui: Control
var game_over_overlay: ColorRect
var menu_overlay: ColorRect
var hud_root: Control
var objective_title: Label
var objective_body: Label
var status_label: Label
var inventory_label: Label
var clock_label: Label
var location_label: Label
var prompt_label: Label
var notification_label: Label
var dialogue_panel: PanelContainer
var dialogue_title: Label
var dialogue_body: Label
var dialogue_choices: VBoxContainer
var pause_overlay: ColorRect
var settings_panel: PanelContainer
var menu_continue_button: Button
var top_left_panel: PanelContainer
var top_right_panel: PanelContainer
var bottom_left_panel: PanelContainer
var controls_label: Label
var crosshair_label: Label
var menu_composition: BoxContainer
var menu_title_label: Label
var menu_right_panel: PanelContainer
var dialogue_body_width: float = 560.0
var touch_stick: PanelContainer
var touch_action_box: VBoxContainer
var touch_jump_button: Button
var touch_supply_box: HBoxContainer
var touch_pause_button: Button
var touch_journal_button: Button
var pause_panel: PanelContainer
var _touch_controls_enabled: bool = false
var _move_touch_index: int = -1
var _look_touch_indices: Dictionary = {}
var _compact_layout: bool = false
var _is_paused_panel: bool = false
var _event_responses: Array = []
var damage_flash_overlay: ColorRect
var damage_feedback_label: Label
var _damage_feedback_tween: Tween

const TEXT_MAIN := Color("f1eadb")
const TEXT_MUTED := Color("b6b5a7")
const ACCENT := Color("d6a56b")
const PANEL := Color("101b1e")
const PANEL_LIGHT := Color("1c2b2d")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_ui = Control.new()
	root_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ui)
	_build_hud()
	var ward_map := WARD_MAP.new()
	hud_root.add_child(ward_map)
	ward_map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_damage_feedback()
	_build_menu()
	_build_dialogue()
	_build_pause()
	_build_credits()
	_touch_controls_enabled = DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")
	if _touch_controls_enabled:
		_build_touch_controls()
	get_viewport().size_changed.connect(_apply_responsive_layout)
	_apply_responsive_layout()

func _style_panel(panel: PanelContainer, color: Color = PANEL) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.48)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", style)

func _style_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(220, 42)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", TEXT_MAIN)
	button.add_theme_color_override("font_hover_color", Color("fff4dd"))
	button.add_theme_color_override("font_pressed_color", ACCENT)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("26383a")
	normal.border_color = Color("9a805c")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("34494a")
	hover.border_color = ACCENT
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("172426")	
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)

func _label(text: String, size: int, color: Color = TEXT_MAIN) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

func _button(text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = text
	_style_button(button)
	button.pressed.connect(callback)
	return button

func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	root_ui.add_child(hud_root)
	top_left_panel = PanelContainer.new()
	top_left_panel.position = Vector2(22, 20)
	top_left_panel.custom_minimum_size = Vector2(360, 112)
	_style_panel(top_left_panel, Color(0.055, 0.085, 0.09, 0.92))
	hud_root.add_child(top_left_panel)
	var objective_box := VBoxContainer.new()
	objective_box.add_theme_constant_override("separation", 5)
	top_left_panel.add_child(objective_box)
	objective_title = _label("THE SIREN", 17, ACCENT)
	objective_box.add_child(objective_title)
	objective_body = _label("Reach the municipal relay terminal.", 14, TEXT_MAIN)
	objective_body.custom_minimum_size = Vector2(320, 46)
	objective_box.add_child(objective_body)
	top_right_panel = PanelContainer.new()
	top_right_panel.anchor_left = 1.0
	top_right_panel.anchor_right = 1.0
	top_right_panel.offset_left = -236
	top_right_panel.offset_right = -22
	top_right_panel.offset_top = 20
	top_right_panel.offset_bottom = 78
	_style_panel(top_right_panel, Color(0.055, 0.085, 0.09, 0.92))
	hud_root.add_child(top_right_panel)
	var top_box := VBoxContainer.new()
	clock_label = _label("08:00", 19, ACCENT)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	location_label = _label("KIJANI WARD", 11, TEXT_MUTED)
	location_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_box.add_child(clock_label)
	top_box.add_child(location_label)
	top_right_panel.add_child(top_box)
	bottom_left_panel = PanelContainer.new()
	bottom_left_panel.anchor_top = 1.0
	bottom_left_panel.anchor_bottom = 1.0
	bottom_left_panel.offset_left = 22
	bottom_left_panel.offset_top = -126
	bottom_left_panel.offset_right = 360
	bottom_left_panel.offset_bottom = -20
	_style_panel(bottom_left_panel, Color(0.055, 0.085, 0.09, 0.92))
	hud_root.add_child(bottom_left_panel)
	var bottom_box := VBoxContainer.new()
	bottom_box.add_theme_constant_override("separation", 4)
	status_label = _label("VITALS   HP 100   STAMINA 100   FOOD 100   WATER 100", 12, TEXT_MAIN)
	inventory_label = _label("PACK   SCRAP 0   CELL 0   FOOD 0   MED 0   WATER 0", 11, TEXT_MUTED)
	bottom_box.add_child(status_label)
	bottom_box.add_child(inventory_label)
	bottom_left_panel.add_child(bottom_box)
	controls_label = _label("WASD MOVE   SPACE JUMP   ARROWS LOOK   SHIFT RUN   E INTERACT   LMB MELEE   TAB JOURNAL   M MAP   ESC PAUSE", 10, Color(0.78, 0.77, 0.68, 0.88))
	controls_label.anchor_left = 1.0
	controls_label.anchor_right = 1.0
	controls_label.anchor_top = 1.0
	controls_label.anchor_bottom = 1.0
	controls_label.offset_left = -520
	controls_label.offset_right = -20
	controls_label.offset_top = -35
	controls_label.offset_bottom = -15
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_root.add_child(controls_label)
	prompt_label = _label("", 16, ACCENT)
	prompt_label.anchor_left = 0.5
	prompt_label.anchor_right = 0.5
	prompt_label.anchor_top = 1.0
	prompt_label.anchor_bottom = 1.0
	prompt_label.offset_left = -220
	prompt_label.offset_right = 220
	prompt_label.offset_top = -82
	prompt_label.offset_bottom = -52
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_root.add_child(prompt_label)
	crosshair_label = _label("+", 24, Color(0.95, 0.89, 0.77, 0.75))
	crosshair_label.anchor_left = 0.5
	crosshair_label.anchor_right = 0.5
	crosshair_label.anchor_top = 0.5
	crosshair_label.anchor_bottom = 0.5
	crosshair_label.offset_left = -8
	crosshair_label.offset_right = 8
	crosshair_label.offset_top = -13
	crosshair_label.offset_bottom = 13
	crosshair_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_root.add_child(crosshair_label)
	notification_label = _label("", 16, ACCENT)
	notification_label.anchor_left = 0.5
	notification_label.anchor_right = 0.5
	notification_label.offset_left = -280
	notification_label.offset_right = 280
	notification_label.offset_top = 110
	notification_label.offset_bottom = 150
	notification_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_root.add_child(notification_label)

func _build_damage_feedback() -> void:
	damage_flash_overlay = ColorRect.new()
	damage_flash_overlay.name = "DamageFlash"
	damage_flash_overlay.color = Color(0.62, 0.035, 0.025, 0.0)
	damage_flash_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_flash_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	damage_flash_overlay.visible = false
	damage_flash_overlay.z_index = 40
	hud_root.add_child(damage_flash_overlay)

	damage_feedback_label = _label("", 16, Color("ffd0c4"))
	damage_feedback_label.name = "DamageFeedback"
	damage_feedback_label.anchor_left = 0.5
	damage_feedback_label.anchor_right = 0.5
	damage_feedback_label.offset_left = -220
	damage_feedback_label.offset_right = 220
	damage_feedback_label.offset_top = 86
	damage_feedback_label.offset_bottom = 116
	damage_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	damage_feedback_label.visible = false
	damage_feedback_label.z_index = 41
	hud_root.add_child(damage_feedback_label)

func show_damage_feedback(amount: float, health_remaining: float) -> void:
	if not is_instance_valid(damage_flash_overlay) or not is_instance_valid(damage_feedback_label):
		return
	if _damage_feedback_tween and _damage_feedback_tween.is_running():
		_damage_feedback_tween.kill()
	damage_flash_overlay.visible = true
	damage_flash_overlay.color = Color(0.62, 0.035, 0.025, 0.20)
	damage_feedback_label.text = "UNDER ATTACK   /   -%d HP   /   %d REMAINING" % [int(round(amount)), int(round(health_remaining))]
	damage_feedback_label.modulate = Color.WHITE
	damage_feedback_label.visible = true
	_damage_feedback_tween = create_tween()
	_damage_feedback_tween.tween_property(damage_flash_overlay, "color", Color(0.62, 0.035, 0.025, 0.0), 0.34)
	_damage_feedback_tween.parallel().tween_property(damage_feedback_label, "modulate:a", 0.0, 0.78)
	_damage_feedback_tween.tween_callback(func():
		damage_flash_overlay.visible = false
		damage_feedback_label.visible = false
		damage_feedback_label.modulate = Color.WHITE
	)

func _build_menu() -> void:
	menu_overlay = ColorRect.new()
	menu_overlay.color = Color(0, 0, 0, 0)
	menu_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_ui.add_child(menu_overlay)
	var shade := TextureRect.new()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.015, 0.025, 0.045, 0.96), Color(0.015, 0.025, 0.045, 0.72), Color(0.015, 0.025, 0.045, 0.02)])
	gradient.offsets = PackedFloat32Array([0.0, 0.36, 1.0])
	var shade_texture := GradientTexture2D.new()
	shade_texture.gradient = gradient
	shade_texture.fill_from = Vector2(0, 0.5)
	shade_texture.fill_to = Vector2(1, 0.5)
	shade.texture = shade_texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_overlay.add_child(shade)
	menu_composition = BoxContainer.new()
	menu_composition.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_composition.add_theme_constant_override("separation", 46)
	menu_composition.offset_left = 70
	menu_composition.offset_right = -70
	menu_overlay.add_child(menu_composition)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 16)
	menu_composition.add_child(left)
	left.add_child(_label("S I R E N   Z E R O", 15, ACCENT))
	menu_title_label = _label("SIREN\nZERO", 52, TEXT_MAIN)
	menu_title_label.add_theme_font_size_override("font_size", 52)
	left.add_child(menu_title_label)
	var subtitle := _label("MAWIMBI  /  DAY THREE\nA living-world survival story", 17, TEXT_MUTED)
	left.add_child(subtitle)
	menu_right_panel = PanelContainer.new()
	menu_right_panel.custom_minimum_size = Vector2(330, 360)
	_style_panel(menu_right_panel, Color(0.07, 0.105, 0.11, 0.96))
	menu_right_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(menu_right_panel)
	var menu_box := VBoxContainer.new()
	menu_box.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_box.add_theme_constant_override("separation", 12)
	menu_right_panel.add_child(menu_box)
	menu_box.add_child(_label("CONTINUE SURVIVING", 18, ACCENT))
	menu_box.add_child(_button("NEW GAME", func(): menu_start.emit()))
	menu_continue_button = _button("CONTINUE", func(): menu_continue.emit())
	menu_box.add_child(menu_continue_button)
	menu_box.add_child(_button("SETTINGS", func(): _show_settings(false)))
	menu_box.add_child(_button("CREDITS & LICENCES", func(): _show_credits()))
	menu_box.add_child(_button("QUIT", func(): menu_quit.emit()))
	menu_box.add_child(_label("WASD to move  ·  E to interact\nMouse / arrows to look  ·  Right-drag to look", 12, TEXT_MUTED))

func _build_dialogue() -> void:
	dialogue_panel = PanelContainer.new()
	dialogue_panel.anchor_left = 0.5
	dialogue_panel.anchor_right = 0.5
	dialogue_panel.anchor_top = 1.0
	dialogue_panel.anchor_bottom = 1.0
	dialogue_panel.offset_left = -310
	dialogue_panel.offset_right = 310
	dialogue_panel.offset_top = -260
	dialogue_panel.offset_bottom = -24
	_style_panel(dialogue_panel, Color(0.045, 0.072, 0.077, 0.98))
	dialogue_panel.visible = false
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_root.add_child(dialogue_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	dialogue_panel.add_child(box)
	dialogue_title = _label("RADIO TRANSMISSION", 18, ACCENT)
	box.add_child(dialogue_title)
	dialogue_body = _label("", 14, TEXT_MAIN)
	dialogue_body.custom_minimum_size = Vector2(dialogue_body_width, 48)
	box.add_child(dialogue_body)
	dialogue_choices = VBoxContainer.new()
	dialogue_choices.add_theme_constant_override("separation", 5)
	box.add_child(dialogue_choices)

func _build_pause() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0.015, 0.025, 0.03, 0.84)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ui.add_child(pause_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)
	pause_panel = PanelContainer.new()
	pause_panel.custom_minimum_size = Vector2(340, 360)
	_style_panel(pause_panel)
	center.add_child(pause_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	pause_panel.add_child(box)
	box.add_child(_label("PAUSED", 30, ACCENT))
	box.add_child(_button("RESUME", func(): pause_resume.emit()))
	box.add_child(_button("SAVE GAME", func(): save_requested.emit()))
	box.add_child(_button("SETTINGS", func(): _show_settings(true)))
	box.add_child(_button("MAIN MENU", func(): _ask_main_menu()))

func _build_credits() -> void:
	var shade := ColorRect.new()
	shade.name = "ThirdPartyCreditsOverlay"
	shade.color = Color(0.01, 0.02, 0.025, 0.88)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.visible = false
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ui.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 260)
	_style_panel(panel, Color(0.045, 0.072, 0.077, 0.99))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	box.add_child(_label("THIRD-PARTY CREDITS", 21, ACCENT))
	var credit := _label("Character pilot: “Base Bodies” by vinish.dev.\nLicensed under Creative Commons Attribution 4.0 International (CC BY 4.0).\nhttps://vinish.dev/free-3d-models/base-bodies\nhttps://creativecommons.org/licenses/by/4.0/\n\nThis is a temporary player visual pilot; the final survivor outfit is still in production.", 14, TEXT_MAIN)
	credit.custom_minimum_size = Vector2(500, 118)
	box.add_child(credit)
	box.add_child(_button("CLOSE", func(): shade.visible = false))

func _show_credits() -> void:
	var panel := root_ui.get_node_or_null("ThirdPartyCreditsOverlay")
	if panel:
		panel.visible = true

func _build_touch_controls() -> void:
	touch_stick = PanelContainer.new()
	touch_stick.name = "TouchMoveStick"
	touch_stick.anchor_left = 0.0
	touch_stick.anchor_right = 0.0
	touch_stick.anchor_top = 1.0
	touch_stick.anchor_bottom = 1.0
	touch_stick.offset_left = 22
	touch_stick.offset_right = 154
	touch_stick.offset_top = -158
	touch_stick.offset_bottom = -26
	touch_stick.mouse_filter = Control.MOUSE_FILTER_STOP
	_style_panel(touch_stick, Color(0.045, 0.07, 0.075, 0.58))
	var stick_label := _label("MOVE", 13, TEXT_MUTED)
	stick_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stick_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_stick.add_child(stick_label)
	hud_root.add_child(touch_stick)

	touch_action_box = VBoxContainer.new()
	touch_action_box.name = "TouchActions"
	touch_action_box.anchor_left = 1.0
	touch_action_box.anchor_right = 1.0
	touch_action_box.anchor_top = 1.0
	touch_action_box.anchor_bottom = 1.0
	touch_action_box.offset_left = -102
	touch_action_box.offset_right = -16
	touch_action_box.offset_top = -230
	touch_action_box.offset_bottom = -18
	touch_action_box.add_theme_constant_override("separation", 7)
	hud_root.add_child(touch_action_box)
	touch_jump_button = _button("JUMP", func(): pass)
	touch_jump_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch_jump_button.custom_minimum_size = Vector2(86, 48)
	touch_action_box.add_child(touch_jump_button)
	var attack_button := _button("HIT", func(): touch_attack_requested.emit())
	attack_button.custom_minimum_size = Vector2(86, 48)
	touch_action_box.add_child(attack_button)
	var interact_button := _button("ACT", func(): touch_interact_requested.emit())
	interact_button.custom_minimum_size = Vector2(86, 48)
	touch_action_box.add_child(interact_button)
	var sprint_button := _button("RUN", func(): pass)
	sprint_button.custom_minimum_size = Vector2(86, 48)
	sprint_button.button_down.connect(func(): touch_sprint_changed.emit(true))
	sprint_button.button_up.connect(func(): touch_sprint_changed.emit(false))
	touch_action_box.add_child(sprint_button)

	touch_supply_box = HBoxContainer.new()
	touch_supply_box.name = "TouchSupplies"
	touch_supply_box.anchor_left = 1.0
	touch_supply_box.anchor_right = 1.0
	touch_supply_box.anchor_top = 1.0
	touch_supply_box.anchor_bottom = 1.0
	touch_supply_box.offset_left = -218
	touch_supply_box.offset_right = -10
	touch_supply_box.offset_top = -280
	touch_supply_box.offset_bottom = -236
	touch_supply_box.add_theme_constant_override("separation", 4)
	hud_root.add_child(touch_supply_box)
	for item in [{"id":"food", "label":"FOOD"}, {"id":"water", "label":"WATER"}, {"id":"medicine", "label":"MED"}]:
		var item_id := str(item["id"])
		var item_button := _button(str(item["label"]), func(): touch_supply_requested.emit(item_id))
		item_button.custom_minimum_size = Vector2(66, 40)
		item_button.add_theme_font_size_override("font_size", 11)
		touch_supply_box.add_child(item_button)

	touch_pause_button = _button("PAUSE", func(): touch_pause_requested.emit())
	touch_pause_button.anchor_left = 1.0
	touch_pause_button.anchor_right = 1.0
	touch_pause_button.anchor_top = 0.0
	touch_pause_button.anchor_bottom = 0.0
	touch_pause_button.offset_left = -94
	touch_pause_button.offset_right = -10
	touch_pause_button.offset_top = 76
	touch_pause_button.offset_bottom = 116
	touch_pause_button.custom_minimum_size = Vector2(84, 40)
	touch_pause_button.add_theme_font_size_override("font_size", 12)
	hud_root.add_child(touch_pause_button)
	touch_journal_button = _button("LOG", func(): touch_journal_requested.emit())
	touch_journal_button.anchor_left = 1.0
	touch_journal_button.anchor_right = 1.0
	touch_journal_button.anchor_top = 0.0
	touch_journal_button.anchor_bottom = 0.0
	touch_journal_button.offset_left = -94
	touch_journal_button.offset_right = -10
	touch_journal_button.offset_top = 122
	touch_journal_button.offset_bottom = 162
	touch_journal_button.custom_minimum_size = Vector2(84, 40)
	touch_journal_button.add_theme_font_size_override("font_size", 12)
	hud_root.add_child(touch_journal_button)

func get_qa_touch_layout() -> Dictionary:
	if not _touch_controls_enabled or not touch_stick:
		return {"enabled": false}
	# Convert canvas coordinates through the viewport's stretch and letterbox transform.
	var screen_size := Vector2(get_window().size)
	var to_screen := get_viewport().get_final_transform()
	var center := to_screen * (touch_stick.get_global_transform_with_canvas() * (touch_stick.size * 0.5))
	var jump_center := to_screen * (touch_jump_button.get_global_transform_with_canvas() * (touch_jump_button.size * 0.5))
	return {"enabled": true, "stick_center": [center.x / screen_size.x, center.y / screen_size.y], "jump_center": [jump_center.x / screen_size.x, jump_center.y / screen_size.y]}

func _update_touch_move(position: Vector2, center: Vector2, radius: float) -> void:
	var direction := (position - center) / maxf(radius, 1.0)
	touch_move_changed.emit(direction.limit_length(1.0))

func _input(event: InputEvent) -> void:
	if not _touch_controls_enabled or not hud_root or not hud_root.visible or get_tree().paused:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == _move_touch_index:
				_move_touch_index = -1
				touch_move_changed.emit(Vector2.ZERO)
			_look_touch_indices.erase(event.index)
			return
		if touch_jump_button and touch_jump_button.is_visible_in_tree():
			var jump_position: Vector2 = touch_jump_button.get_global_transform_with_canvas().affine_inverse() * event.position
			if Rect2(Vector2.ZERO, touch_jump_button.size).has_point(jump_position):
				touch_jump_requested.emit()
				get_viewport().set_input_as_handled()
				return
		if touch_stick and _move_touch_index == -1:
			var local_position: Vector2 = touch_stick.get_global_transform_with_canvas().affine_inverse() * event.position
			if Rect2(Vector2.ZERO, touch_stick.size).has_point(local_position):
				_move_touch_index = event.index
				_update_touch_move(local_position, touch_stick.size * 0.5, minf(touch_stick.size.x, touch_stick.size.y) * 0.38)
				return
		if event.position.x > viewport_size.x * 0.48 and event.position.y < viewport_size.y - 280.0:
			_look_touch_indices[event.index] = true
	elif event is InputEventScreenDrag:
		if event.index == _move_touch_index and touch_stick:
			var local_position: Vector2 = touch_stick.get_global_transform_with_canvas().affine_inverse() * event.position
			_update_touch_move(local_position, touch_stick.size * 0.5, minf(touch_stick.size.x, touch_stick.size.y) * 0.38)
		elif _look_touch_indices.has(event.index):
			touch_look_changed.emit(event.relative)

func _apply_responsive_layout() -> void:
	if not is_inside_tree() or not root_ui:
		return
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var width := viewport_size.x
	var height := viewport_size.y
	_compact_layout = width < 900.0 or height < 620.0
	if _compact_layout:
		var objective_width := maxf(180.0, width - 150.0)
		top_left_panel.position = Vector2(12, 10)
		top_left_panel.custom_minimum_size = Vector2(objective_width, 88)
		objective_body.custom_minimum_size = Vector2(objective_width - 30.0, 38)
		objective_title.add_theme_font_size_override("font_size", 14)
		objective_body.add_theme_font_size_override("font_size", 11)
		top_right_panel.offset_left = -126
		top_right_panel.offset_right = -10
		top_right_panel.offset_top = 10
		top_right_panel.offset_bottom = 68
		clock_label.add_theme_font_size_override("font_size", 15)
		location_label.add_theme_font_size_override("font_size", 9)
		bottom_left_panel.anchor_left = 0.0
		bottom_left_panel.anchor_right = 0.0
		bottom_left_panel.anchor_top = 0.0
		bottom_left_panel.anchor_bottom = 0.0
		bottom_left_panel.position = Vector2(12, 105)
		bottom_left_panel.custom_minimum_size = Vector2(minf(width - 24.0, 220.0), 54)
		status_label.add_theme_font_size_override("font_size", 10)
		inventory_label.visible = false
		controls_label.visible = false
		prompt_label.offset_left = -160
		prompt_label.offset_right = 160
		prompt_label.offset_top = -210
		prompt_label.offset_bottom = -180
		crosshair_label.visible = not _touch_controls_enabled
		menu_composition.vertical = true
		menu_composition.offset_left = 14
		menu_composition.offset_right = -14
		menu_composition.offset_top = 16
		menu_composition.offset_bottom = -16
		menu_composition.add_theme_constant_override("separation", 12)
		menu_right_panel.custom_minimum_size = Vector2(maxf(260.0, width - 32.0), 270)
		menu_title_label.add_theme_font_size_override("font_size", 34)
		dialogue_body_width = maxf(220.0, width - 70.0)
		dialogue_panel.offset_left = -minf(310.0, width * 0.5 - 12.0)
		dialogue_panel.offset_right = minf(310.0, width * 0.5 - 12.0)
		dialogue_panel.offset_top = -minf(340.0, height - 20.0)
		dialogue_panel.offset_bottom = -10
		dialogue_body.custom_minimum_size = Vector2(dialogue_body_width, 56)
		notification_label.offset_left = -width * 0.5 + 12.0
		notification_label.offset_right = width * 0.5 - 12.0
		if pause_panel:
			pause_panel.custom_minimum_size = Vector2(minf(340.0, width - 28.0), 340.0)
		if touch_stick:
			touch_stick.offset_left = 14
			touch_stick.offset_right = 136
			touch_stick.offset_top = -145
			touch_stick.offset_bottom = -23
		if touch_action_box:
			touch_action_box.offset_left = -104
			touch_action_box.offset_right = -10
			touch_action_box.offset_top = -224
			touch_action_box.offset_bottom = -10
		if touch_supply_box:
			touch_supply_box.offset_left = -218
			touch_supply_box.offset_right = -10
			touch_supply_box.offset_top = -270
			touch_supply_box.offset_bottom = -228
		if touch_pause_button:
			touch_pause_button.visible = _touch_controls_enabled and hud_root.visible
		if touch_journal_button:
			touch_journal_button.visible = _touch_controls_enabled and hud_root.visible
	else:
		top_left_panel.position = Vector2(22, 20)
		top_left_panel.custom_minimum_size = Vector2(360, 112)
		objective_body.custom_minimum_size = Vector2(320, 46)
		objective_title.add_theme_font_size_override("font_size", 17)
		objective_body.add_theme_font_size_override("font_size", 14)
		top_right_panel.offset_left = -236
		top_right_panel.offset_right = -22
		top_right_panel.offset_top = 20
		top_right_panel.offset_bottom = 78
		clock_label.add_theme_font_size_override("font_size", 19)
		location_label.add_theme_font_size_override("font_size", 11)
		bottom_left_panel.anchor_left = 0.0
		bottom_left_panel.anchor_right = 0.0
		bottom_left_panel.anchor_top = 1.0
		bottom_left_panel.anchor_bottom = 1.0
		bottom_left_panel.offset_left = 22
		bottom_left_panel.offset_top = -126
		bottom_left_panel.offset_right = 360
		bottom_left_panel.offset_bottom = -20
		status_label.add_theme_font_size_override("font_size", 12)
		inventory_label.visible = true
		controls_label.visible = true
		prompt_label.offset_left = -220
		prompt_label.offset_right = 220
		prompt_label.offset_top = -82
		prompt_label.offset_bottom = -52
		crosshair_label.visible = true
		menu_composition.vertical = true
		menu_composition.offset_left = 70
		menu_composition.offset_right = -70
		menu_composition.offset_top = 0
		menu_composition.offset_bottom = 0
		menu_composition.add_theme_constant_override("separation", 46)
		menu_right_panel.custom_minimum_size = Vector2(330, 400)
		menu_title_label.add_theme_font_size_override("font_size", 52)
		dialogue_body_width = 560.0
		dialogue_panel.offset_left = -310
		dialogue_panel.offset_right = 310
		dialogue_panel.offset_top = -260
		dialogue_panel.offset_bottom = -24
		dialogue_body.custom_minimum_size = Vector2(dialogue_body_width, 48)
		notification_label.offset_left = -280
		notification_label.offset_right = 280
		if pause_panel:
			pause_panel.custom_minimum_size = Vector2(340, 360)
	if touch_stick:
		touch_stick.visible = _touch_controls_enabled and hud_root.visible
	if touch_action_box:
		touch_action_box.visible = _touch_controls_enabled and hud_root.visible
	if touch_supply_box:
		touch_supply_box.visible = _touch_controls_enabled and hud_root.visible
	if touch_pause_button:
		touch_pause_button.visible = _touch_controls_enabled and hud_root.visible
	if touch_journal_button:
		touch_journal_button.visible = _touch_controls_enabled and hud_root.visible
	if settings_panel and is_instance_valid(settings_panel):
		settings_panel.offset_left = -minf(205.0, width * 0.5 - 12.0)
		settings_panel.offset_right = minf(205.0, width * 0.5 - 12.0)

func show_menu(has_save: bool) -> void:
	_clear_game_over()
	menu_continue_button.disabled = not has_save
	menu_overlay.visible = true
	hud_root.visible = false
	if touch_stick:
		touch_stick.visible = false
	if touch_action_box:
		touch_action_box.visible = false
	if touch_supply_box:
		touch_supply_box.visible = false
	if touch_pause_button:
		touch_pause_button.visible = false
	if touch_journal_button:
		touch_journal_button.visible = false
	pause_overlay.visible = false
	dialogue_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func show_game() -> void:
	_clear_game_over()
	menu_overlay.visible = false
	hud_root.visible = true
	if touch_stick:
		touch_stick.visible = _touch_controls_enabled
	if touch_action_box:
		touch_action_box.visible = _touch_controls_enabled
	if touch_supply_box:
		touch_supply_box.visible = _touch_controls_enabled
	if touch_pause_button:
		touch_pause_button.visible = _touch_controls_enabled
	if touch_journal_button:
		touch_journal_button.visible = _touch_controls_enabled
	_apply_responsive_layout()
	pause_overlay.visible = false
	dialogue_panel.visible = false
	prompt_label.text = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _touch_controls_enabled else Input.MOUSE_MODE_CAPTURED

func update_objective(title: String, description: String) -> void:
	objective_title.text = title.to_upper()
	objective_body.text = description

func update_status(health: float, stamina: float, hunger: float, thirst: float, inventory: Dictionary) -> void:
	status_label.text = "HP %03d    STAMINA %03d    FOOD %03d    WATER %03d" % [int(health), int(stamina), int(hunger), int(thirst)]
	inventory_label.text = "PACK   SCRAP %d   CELL %d   FOOD %d   MED %d   WATER %d" % [int(inventory.get("scrap", 0)), int(inventory.get("radio_cell", 0)), int(inventory.get("food", 0)), int(inventory.get("medicine", 0)), int(inventory.get("water", 0))]

func update_clock(clock: String, location: String = "KIJANI WARD") -> void:
	clock_label.text = clock
	location_label.text = location.to_upper()

func set_prompt(value: String) -> void:
	prompt_label.text = value

func show_notification(message: String) -> void:
	notification_label.text = message
	notification_label.visible = true
	var tween := create_tween()
	tween.tween_interval(3.2)
	tween.tween_property(notification_label, "modulate:a", 0.0, 0.55)
	tween.finished.connect(func():
		notification_label.text = ""
		notification_label.modulate.a = 1.0
	)

func show_dialogue(title: String, body: String, choices: Array) -> void:
	for child in dialogue_choices.get_children():
		child.queue_free()
	dialogue_title.text = title.to_upper()
	dialogue_body.text = body
	dialogue_panel.visible = true
	for option in choices:
		var choice_id := "continue"
		var label := "CONTINUE"
		if typeof(option) == TYPE_DICTIONARY:
			choice_id = str(option.get("id", "continue"))
			label = str(option.get("label", choice_id.replace("_", " ").capitalize()))
		else:
			choice_id = str(option)
			label = choice_id.replace("_", " ").capitalize()
		var button := _button(label, func():
			dialogue_panel.visible = false
			choice_made.emit(choice_id)
		)
		button.custom_minimum_size = Vector2(dialogue_body_width, 36)
		dialogue_choices.add_child(button)
	if choices.is_empty():
		dialogue_panel.visible = false

func hide_dialogue() -> void:
	dialogue_panel.visible = false

func show_event(title: String, body: String, responses: Array) -> void:
	var choices: Array = []
	for response in responses:
		var response_id := str(response)
		choices.append({"id": response_id, "label": response_id.replace("_", " ").capitalize()})
	show_dialogue("WORLD EVENT  /  " + title, body, choices)

func show_pause() -> void:
	pause_overlay.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func hide_pause() -> void:
	pause_overlay.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _touch_controls_enabled else Input.MOUSE_MODE_CAPTURED

func _show_settings(from_pause: bool) -> void:
	if settings_panel and is_instance_valid(settings_panel):
		settings_panel.queue_free()
	settings_panel = PanelContainer.new()
	settings_panel.anchor_left = 0.5
	settings_panel.anchor_right = 0.5
	settings_panel.anchor_top = 0.5
	settings_panel.anchor_bottom = 0.5
	settings_panel.offset_left = -205
	settings_panel.offset_right = 205
	settings_panel.offset_top = -180
	settings_panel.offset_bottom = 180
	_style_panel(settings_panel)
	root_ui.add_child(settings_panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 9)
	settings_panel.add_child(box)
	box.add_child(_label("DISPLAY & PERFORMANCE", 19, ACCENT))
	box.add_child(_label("Choose a quality tier for your hardware.", 12, TEXT_MUTED))
	box.add_child(_button("LOW  /  30 FPS CAP", func(): quality_selected.emit("low")))
	box.add_child(_button("BALANCED  /  45 FPS CAP", func(): quality_selected.emit("balanced")))
	box.add_child(_button("HIGH  /  60 FPS CAP", func(): quality_selected.emit("high")))
	box.add_child(_button("BACK", func():
		settings_panel.queue_free()
		settings_panel = null
		if not from_pause:
			menu_overlay.visible = true
	))

func close_settings() -> void:
	if settings_panel and is_instance_valid(settings_panel):
		settings_panel.queue_free()
		settings_panel = null

func _ask_main_menu() -> void:
	show_dialogue("Return to title", "Your progress should be saved before leaving. Return to the title screen?", [
		{"id": "save_and_menu", "label": "Save and return to title"},
		{"id": "cancel", "label": "Stay here"}
	])

func show_game_over() -> void:
	_clear_game_over()
	var overlay := ColorRect.new()
	game_over_overlay = overlay
	overlay.color = Color(0.02, 0.025, 0.03, 0.94)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	root_ui.add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(390, 260)
	_style_panel(panel)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	box.add_child(_label("THE SIGNAL WENT QUIET", 25, ACCENT))
	box.add_child(_label("Return to your last save, or start again if none exists.", 14, TEXT_MUTED))
	var restart := _button("RESTART", func():
		_clear_game_over()
		restart_requested.emit()
	)
	restart.name = "RestartButton"
	box.add_child(restart)
	restart.grab_focus.call_deferred()

func _clear_game_over() -> void:
	if is_instance_valid(game_over_overlay):
		game_over_overlay.hide()
		game_over_overlay.queue_free()
	game_over_overlay = null
