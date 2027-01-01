extends Control
## Local street map and a schematic country atlas.

const INK := Color("101b1e")
const PAPER := Color("dfd2b5")
const MUTED := Color("a9b6ac")
const WATER := Color("294950")
const ROAD := Color("b6a98c")
const SIGNAL := Color("63ded0")

var expanded := false
var _position := Vector3.ZERO
var _refresh := 0.0
var _button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button = Button.new()
	_button.text = "MAP  [M]"
	_button.add_theme_font_size_override("font_size", 12)
	_button.pressed.connect(_toggle)
	add_child(_button)
	resized.connect(_layout_button)
	_layout_button()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_refresh += delta
	if _refresh < 0.2:
		return
	_refresh = 0.0
	var game := get_tree().get_first_node_in_group("game_root")
	if game:
		var player: Node3D = game.get("player")
		if player:
			_position = player.global_position
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M or (expanded and event.keycode == KEY_ESCAPE):
			_toggle()
			get_viewport().set_input_as_handled()


func _toggle() -> void:
	var game := get_tree().get_first_node_in_group("game_root")
	if not game or not bool(game.get("game_active")):
		return
	if not expanded and bool(game.get("paused")):
		return
	expanded = not expanded
	game.set("paused", expanded)
	get_tree().paused = expanded
	if expanded:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		game.call("_set_game_pointer_mode")
	mouse_filter = Control.MOUSE_FILTER_STOP if expanded else Control.MOUSE_FILTER_IGNORE
	_button.text = "CLOSE MAP" if expanded else "MAP  [M]"
	_layout_button()
	queue_redraw()


func _mini_rect() -> Rect2:
	var y := 14.0 if size.x >= 800.0 else maxf(8.0, size.y - 160.0)
	return Rect2(Vector2((size.x - 210.0) * 0.5, y), Vector2(210, 140))


func _layout_button() -> void:
	if not _button:
		return
	if expanded:
		_button.position = Vector2(maxf(8.0, size.x - 126.0), 12)
		_button.size = Vector2(112, 34)
	else:
		var rect := _mini_rect()
		_button.position = rect.position + Vector2(8, 112)
		_button.size = Vector2(194, 24)
	queue_redraw()


func _draw() -> void:
	if expanded:
		_draw_atlas()
	else:
		_draw_local()


func _local_point(point: Vector2, area: Rect2, view: Rect2) -> Vector2:
	return area.position + (point - view.position) / view.size * area.size


func _draw_local() -> void:
	var panel := _mini_rect()
	draw_rect(panel, INK)
	draw_rect(panel, ROAD, false, 1.0)
	var font := ThemeDB.fallback_font
	draw_string(font, panel.position + Vector2(9, 15), "KIJANI  /  LOCAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, PAPER)
	var area := Rect2(panel.position + Vector2(8, 22), Vector2(194, 85))
	var view := Rect2(Vector2(_position.x, _position.z) - Vector2(22, 22), Vector2(44, 44))
	draw_rect(area, WATER.darkened(0.25))
	var roads := [
		Rect2(-5.25, -58, 10.5, 116),
		Rect2(-51.5, -28.25, 51, 8.5),
		Rect2(4.5, 14.75, 47, 8.5)
	]
	for road: Rect2 in roads:
		var clipped := road.intersection(view)
		if clipped.has_area():
			var start := _local_point(clipped.position, area, view)
			var end := _local_point(clipped.end, area, view)
			draw_rect(Rect2(start, end - start), ROAD.darkened(0.22))
	var places := [
		[Vector2(-16, 14), "Home"],
		[Vector2(15, 16), "Market"],
		[Vector2(0, -29), "Radio"],
		[Vector2(-25, -34), "Old Port"]
	]
	for place: Array in places:
		var point: Vector2 = place[0]
		if view.has_point(point):
			var screen := _local_point(point, area, view)
			draw_circle(screen, 2.5, PAPER)
			var label_pos := screen + Vector2(3, -3)
			label_pos.x = minf(label_pos.x, area.end.x - 37.0)
			draw_string(font, label_pos, str(place[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, PAPER)
	draw_circle(area.get_center(), 5.0, INK)
	draw_circle(area.get_center(), 3.2, SIGNAL)


func _draw_atlas() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color("101b1ef5"))
	draw_string(font, Vector2(24, 37), "COUNTRY MAP  /  MAWIMBI", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, PAPER)
	var area := Rect2(Vector2(24, 60), Vector2(maxf(1.0, size.x - 48), maxf(1.0, size.y - 88)))
	draw_rect(area, WATER)
	var coast := PackedVector2Array([
		_atlas_point(Vector2(0.03, 0.05), area), _atlas_point(Vector2(0.74, 0.02), area),
		_atlas_point(Vector2(0.80, 0.16), area), _atlas_point(Vector2(0.72, 0.30), area),
		_atlas_point(Vector2(0.84, 0.40), area), _atlas_point(Vector2(0.75, 0.52), area),
		_atlas_point(Vector2(0.86, 0.64), area), _atlas_point(Vector2(0.73, 0.77), area),
		_atlas_point(Vector2(0.77, 0.94), area), _atlas_point(Vector2(0.04, 0.96), area)
	])
	draw_colored_polygon(coast, Color("687a60"))
	draw_polyline(coast, Color("b6b99a"), 2.0, true)
	var regions := [
		[Vector2(0.57, 0.51), "Kijani Ward"],
		[Vector2(0.68, 0.43), "Old Port"],
		[Vector2(0.45, 0.40), "Glass Quarter"],
		[Vector2(0.33, 0.57), "Quarry Belt"],
		[Vector2(0.40, 0.23), "Tideglass Enclave"],
		[Vector2(0.68, 0.75), "Mangrove Reach"],
		[Vector2(0.24, 0.15), "Beacon Ridge"]
	]
	for pair: Array in [[0, 1], [0, 2], [0, 3], [2, 4], [4, 6], [0, 5]]:
		var a: Vector2 = regions[pair[0]][0]
		var b: Vector2 = regions[pair[1]][0]
		draw_line(_atlas_point(a, area), _atlas_point(b, area), ROAD, 2.0, true)
	for region: Array in regions:
		var point := _atlas_point(region[0], area)
		draw_circle(point, 4.0, SIGNAL if region[1] == "Kijani Ward" else PAPER)
		draw_string(font, point + Vector2(6, -5), str(region[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, PAPER)
	draw_string(font, Vector2(24, size.y - 8), "Schematic atlas  /  Local position shown in Kijani Ward", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, MUTED)


func _atlas_point(point: Vector2, area: Rect2) -> Vector2:
	return area.position + point * area.size
