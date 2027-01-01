extends Node3D
## Original articulated human mesh for the Kijani prototype.

var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _phase: float = 0.0
var _sphere: SphereMesh


func configure(outfit: Color, skin_color: Color, pack_color: Color) -> void:
	var cloth := _material(outfit, 0.91)
	var trousers := _material(Color("343e40"), 0.93)
	var skin := _material(skin_color, 0.78)
	var hair := _material(Color("252323"), 0.95)
	var pack := _material(pack_color, 0.87)
	var trim := _material(Color("424947"), 0.85)
	var boot := _material(Color("39312b"), 0.85)
	_oval(self, Vector3(0.39, 0.56, 0.23), Vector3(0, 1.22, 0), cloth)
	_oval(self, Vector3(0.33, 0.23, 0.21), Vector3(0, 0.94, 0), trousers)
	_oval(self, Vector3(0.12, 0.16, 0.12), Vector3(0, 1.49, 0), skin)
	_oval(self, Vector3(0.22, 0.27, 0.22), Vector3(0, 1.63, -0.012), skin)
	_oval(self, Vector3(0.225, 0.13, 0.23), Vector3(0, 1.72, 0.005), hair)
	_oval(self, Vector3(0.29, 0.40, 0.15), Vector3(0, 1.23, 0.16), pack)
	_oval(self, Vector3(0.23, 0.16, 0.08), Vector3(0, 1.13, 0.23), pack)
	for side in [-1.0, 1.0]:
		_oval(self, Vector3(0.045, 0.40, 0.045), Vector3(side * 0.13, 1.27, 0.12), trim)
		var hip := _pivot(self, Vector3(side * 0.092, 0.94, 0))
		_legs.append(hip)
		_oval(hip, Vector3(0.17, 0.43, 0.18), Vector3(0, -0.20, 0), trousers)
		var knee := _pivot(hip, Vector3(0, -0.40, 0))
		_knees.append(knee)
		_oval(knee, Vector3(0.14, 0.40, 0.15), Vector3(0, -0.18, 0), trousers)
		_oval(knee, Vector3(0.15, 0.14, 0.30), Vector3(0, -0.38, -0.055), boot)
		var shoulder := _pivot(self, Vector3(side * 0.20, 1.43, 0))
		_arms.append(shoulder)
		shoulder.rotation.z = side * 0.10
		_oval(shoulder, Vector3(0.13, 0.31, 0.15), Vector3(0, -0.13, 0), cloth)
		_oval(shoulder, Vector3(0.11, 0.27, 0.12), Vector3(0, -0.38, 0), cloth)
		_oval(shoulder, Vector3(0.10, 0.16, 0.09), Vector3(0, -0.54, 0), skin)


func animate(movement: float, delta: float) -> void:
	_phase = fmod(_phase + delta * (5.0 + movement * 4.0), TAU)
	var stride := sin(_phase) * clampf(movement, 0.0, 1.0) * 0.52
	for index in range(_legs.size()):
		var swing := stride if index == 0 else -stride
		_legs[index].rotation.x = lerpf(_legs[index].rotation.x, swing, minf(delta * 12.0, 1.0))
		_knees[index].rotation.x = lerpf(_knees[index].rotation.x, -maxf(0.0, -swing) * 0.55, minf(delta * 12.0, 1.0))
		_arms[index].rotation.x = lerpf(_arms[index].rotation.x, -swing * 0.75, minf(delta * 12.0, 1.0))


func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _pivot(parent: Node3D, pos: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = pos
	parent.add_child(node)
	return node


func _oval(parent: Node3D, dimensions: Vector3, pos: Vector3, material: Material) -> void:
	var node := MeshInstance3D.new()
	if not _sphere:
		_sphere = SphereMesh.new()
		_sphere.radius = 0.5
		_sphere.height = 1.0
		_sphere.radial_segments = 16
		_sphere.rings = 8
	node.mesh = _sphere
	node.scale = dimensions
	node.position = pos
	node.material_override = material
	parent.add_child(node)
