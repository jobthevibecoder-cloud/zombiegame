extends Node3D
## Original articulated human mesh for the Kijani prototype.

var _legs: Array[Node3D] = []
var _knees: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _hands: Array[Node3D] = []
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
	var sole := _material(Color("201f1c"), 0.96)
	var stitch := _material(outfit.lightened(0.16), 0.94)
	_oval(self, Vector3(0.39, 0.56, 0.23), Vector3(0, 1.22, 0), cloth)
	_oval(self, Vector3(0.33, 0.23, 0.21), Vector3(0, 0.94, 0), trousers)
	# Belt, buckle and workwear pockets give the outfit a readable silhouette.
	_oval(self, Vector3(0.345, 0.055, 0.225), Vector3(0, 1.025, 0), trim)
	_oval(self, Vector3(0.055, 0.065, 0.028), Vector3(0, 1.025, -0.118), boot)
	for pocket_side in [-1.0, 1.0]:
		_oval(self, Vector3(0.105, 0.12, 0.025), Vector3(pocket_side * 0.105, 1.29, -0.142), trim)
		_oval(self, Vector3(0.11, 0.018, 0.03), Vector3(pocket_side * 0.105, 1.36, -0.145), stitch)
	_oval(self, Vector3(0.12, 0.16, 0.12), Vector3(0, 1.49, 0), skin)
	_oval(self, Vector3(0.22, 0.27, 0.22), Vector3(0, 1.63, -0.012), skin)
	_oval(self, Vector3(0.225, 0.13, 0.23), Vector3(0, 1.72, 0.005), hair)
	# Face reads from the front (-Z): small features add human scale without
	# introducing high-cost imported textures or a dense facial rig.
	var eye_white := _material(Color("d8d0bd"), 0.52)
	var eye_dark := _material(Color("211f20"), 0.42)
	var lip := _material(Color("76534b"), 0.82)
	var collar := _material(Color("303b3b"), 0.88)
	for side in [-1.0, 1.0]:
		_oval(self, Vector3(0.045, 0.055, 0.025), Vector3(side * 0.092, 1.65, -0.204), eye_white)
		_oval(self, Vector3(0.022, 0.032, 0.014), Vector3(side * 0.092, 1.65, -0.225), eye_dark)
		_oval(self, Vector3(0.075, 0.025, 0.025), Vector3(side * 0.092, 1.715, -0.205), hair)
		_oval(self, Vector3(0.055, 0.09, 0.07), Vector3(side * 0.225, 1.62, -0.005), skin)
	_oval(self, Vector3(0.055, 0.075, 0.055), Vector3(0, 1.59, -0.225), skin)
	_oval(self, Vector3(0.085, 0.018, 0.025), Vector3(0, 1.535, -0.211), lip)
	_oval(self, Vector3(0.25, 0.075, 0.18), Vector3(0, 1.47, -0.015), collar)
	# Layered garment panels and restrained stitching break up the torso silhouette.
	_oval(self, Vector3(0.30, 0.34, 0.025), Vector3(0, 1.23, -0.119), trim)
	for side in [-1.0, 1.0]:
		_oval(self, Vector3(0.018, 0.28, 0.018), Vector3(side * 0.105, 1.23, -0.145), _material(Color("8b8a79"), 0.95))
	_oval(self, Vector3(0.12, 0.045, 0.035), Vector3(0.13, 1.32, -0.155), trim)
	for strap_side in [-1.0, 1.0]:
		_oval(self, Vector3(0.042, 0.42, 0.035), Vector3(strap_side * 0.15, 1.24, -0.13), trim)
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
		_oval(knee, Vector3(0.155, 0.035, 0.31), Vector3(0, -0.445, -0.055), sole)
		for lace in range(3):
			_oval(knee, Vector3(0.075, 0.012, 0.018), Vector3(0, -0.325 + float(lace) * 0.035, -0.205), stitch)
		var shoulder := _pivot(self, Vector3(side * 0.20, 1.43, 0))
		_arms.append(shoulder)
		shoulder.rotation.z = side * 0.10
		_oval(shoulder, Vector3(0.13, 0.31, 0.15), Vector3(0, -0.13, 0), cloth)
		_oval(shoulder, Vector3(0.11, 0.27, 0.12), Vector3(0, -0.38, 0), cloth)
		_oval(shoulder, Vector3(0.10, 0.16, 0.09), Vector3(0, -0.54, 0), skin)
		var palm := _pivot(shoulder, Vector3(0, -0.67, -0.01))
		_hands.append(palm)
		_oval(palm, Vector3(0.105, 0.13, 0.075), Vector3(0, -0.045, -0.01), skin)
		for finger in range(4):
			var finger_x := (float(finger) - 1.5) * 0.031
			_oval(palm, Vector3(0.025, 0.085, 0.027), Vector3(finger_x, -0.135, -0.018), skin)
		_oval(palm, Vector3(0.036, 0.075, 0.032), Vector3(side * 0.075, -0.045, 0.0), skin)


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
		_sphere.radial_segments = 20
		_sphere.rings = 12
	node.mesh = _sphere
	node.scale = dimensions
	node.position = pos
	node.material_override = material
	parent.add_child(node)
