extends RefCounted

const Graybox := preload("res://scripts/gameplay/graybox.gd")

const CAP := 24
const MIN_LIFE := 0.68
const QUIET_TIME := 1.6
const LINEAR_LIMIT := 11.0
const ANGULAR_LIMIT := 13.0

var peak := 0
var retired := 0
var escaped := 0
var reserved_slots := 0
var _ages: Dictionary[RigidBody3D, float] = {}


func available() -> int:
	return CAP - reserved_slots - _ages.size()


func active_count() -> int:
	return _ages.size()


func track(body: RigidBody3D) -> void:
	_ages[body] = 0.0
	peak = maxi(peak, _ages.size())


func step(delta: float, keep_mobile := Callable()) -> void:
	for body: RigidBody3D in _ages.keys():
		var point := body.global_position
		if not point.is_finite() or point.y < -2.5 or absf(point.x) > 7.0 or absf(point.z) > 8.0:
			_ages.erase(body)
			escaped += 1
			body.collision_layer = 0
			body.collision_mask = 0
			body.queue_free()
			continue
		var age: float = _ages[body] + delta
		_ages[body] = age
		var linear_sq := body.linear_velocity.length_squared()
		var angular_sq := body.angular_velocity.length_squared()
		if linear_sq > LINEAR_LIMIT * LINEAR_LIMIT:
			body.linear_velocity = body.linear_velocity.limit_length(LINEAR_LIMIT)
		if angular_sq > ANGULAR_LIMIT * ANGULAR_LIMIT:
			body.angular_velocity = body.angular_velocity.limit_length(ANGULAR_LIMIT)
		var quiet := linear_sq < 0.075 and angular_sq < 0.12
		if age >= MIN_LIFE and (body.sleeping or (age >= QUIET_TIME and quiet)) \
				and (not keep_mobile.is_valid() or not keep_mobile.call(body)):
			_retire(body)


func retire_collection() -> void:
	for body in _ages.keys():
		_retire(body)


func _retire(body: RigidBody3D) -> void:
	_ages.erase(body)
	body.max_contacts_reported = 0
	body.freeze = true
	body.collision_layer = Graybox.DEBRIS
	body.collision_mask = 0
	retired += 1
