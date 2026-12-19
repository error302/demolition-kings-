extends Node3D

# Two rigid links solved in the turret plane. The query sweeps the teeth from
# the previous physics pose and stops the working stroke at first contact.
signal struck(target: Object, velocity: Vector3, normal: Vector3, point: Vector3)
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const CAB := preload("res://assets/models/environment/excavator_cab.glb")
const TOOL := preload("res://assets/models/environment/excavator_bucket.glb")
const SHOULDER := Vector3(0, 0.52, -0.53)
const BOOM := 2.36
const STICK := 2.30
const REST := 1.65
const PAINT := Color("#ffbd12")
const STEEL := Color("#394754")

var _bucket: Node3D
var _boom: MeshInstance3D
var _stick: MeshInstance3D
var _barrel: MeshInstance3D
var _rod: MeshInstance3D
var _joint: MeshInstance3D
var _sweep := ShapeCast3D.new()
var _reach := REST
var _extension := 0.0
var return_rate := 1.0
var _speed := 0.0
var _returning := false


func _ready() -> void:
	add_child(CAB.instantiate())
	_bucket = TOOL.instantiate()
	add_child(_bucket)
	_boom = Graybox.box(self, Vector3.ZERO, Vector3(0.29, BOOM, 0.31), PAINT)
	_stick = Graybox.box(self, Vector3.ZERO, Vector3(0.21, STICK, 0.23), PAINT)
	_barrel = _cylinder(0.084, STEEL)
	_rod = _cylinder(0.054, Color("#ced7db"))
	_joint = _cylinder(0.18, STEEL)
	_joint.rotation.z = PI * 0.5
	_joint.scale.y = 0.39
	var teeth := BoxShape3D.new()
	teeth.size = Vector3(0.53, 0.33, 0.52)
	_sweep.shape = teeth
	_sweep.enabled = false
	_sweep.max_results = 1
	_sweep.collision_mask = Graybox.TARGET | Graybox.PENDING | Graybox.SITE
	add_child(_sweep)
	_pose(0.15)


func _cylinder(radius: float, color: Color) -> MeshInstance3D:
	var part := CylinderMesh.new()
	part.radial_segments = 10
	part.top_radius = radius
	part.bottom_radius = radius
	part.height = 1.0
	return Graybox.solid(self, part, Vector3.ZERO, color)


func _span(part: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	part.position = (a + b) * 0.5
	part.quaternion = Quaternion(Vector3.UP, (b - a).normalized())


func _tip(height: float) -> Vector3:
	return Vector3(0, lerpf(-0.28, 1.41, height), -_reach)


func _pose(height: float) -> void:
	var tip := _tip(height)
	var delta := tip - SHOULDER
	var along := (BOOM * BOOM - STICK * STICK + delta.length_squared()) / (2.0 * delta.length())
	var axis := delta.normalized()
	var hinge := SHOULDER + axis * along + Vector3.RIGHT.cross(axis) * sqrt(maxf(0, BOOM * BOOM - along * along))
	_span(_boom, SHOULDER, hinge)
	_span(_stick, hinge, tip)
	_joint.position = hinge
	_bucket.position = tip
	_bucket.rotation.x = -0.34 * (1.0 - inverse_lerp(REST, 4.95, _reach))
	var mount := Vector3(0.20, 0.32, -0.89)
	var pin := SHOULDER.lerp(hinge, 0.75) + Vector3.RIGHT * 0.20
	var join := mount.move_toward(pin, 0.87)
	_span(_barrel, mount, join)
	_span(_rod, join, pin)
	_barrel.scale.y = mount.distance_to(join)
	_rod.scale.y = join.distance_to(pin)


func start(power: float) -> bool:
	if busy():
		return false
	_extension = lerpf(3.65, 4.95, power)
	_speed = lerpf(1.6, 5.4, power)
	return true


func busy() -> bool:
	return _extension > 0.0


func cancel() -> void:
	if busy():
		_returning = true


func advance(delta: float, height: float) -> void:
	if not busy():
		_pose(height)
		return
	if _returning:
		_reach = move_toward(_reach, REST, delta * 3.85 * return_rate)
		if _reach == REST:
			_extension = 0.0
			_returning = false
	else:
		var previous := _bucket.position
		var old_reach := _reach
		_reach = move_toward(_reach, _extension, _speed * delta)
		_sweep.position = previous
		_sweep.target_position = _tip(height) - previous
		_sweep.force_shapecast_update()
		if _sweep.is_colliding():
			_reach = lerpf(old_reach, _reach, _sweep.get_closest_collision_safe_fraction())
			_returning = true
			struck.emit(_sweep.get_collider(0), -global_basis.z * _speed,
				_sweep.get_collision_normal(0), _sweep.get_collision_point(0))
		elif _reach == _extension:
			_returning = true
	_pose(height)
