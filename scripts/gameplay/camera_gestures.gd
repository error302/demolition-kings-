extends RefCounted

var sensitivity := 1.0
var yaw := 0.0
var tilt := 0.0
var zoom := 1.0
var _actual_yaw := 0.0
var _actual_tilt := 0.0
var _actual_zoom := 1.0


func move(pan: Vector2, magnification: float) -> void:
	yaw = clampf(yaw - pan.x * 0.0035 * sensitivity, -1.05, 1.05)
	tilt = clampf(tilt - pan.y * 0.0028 * sensitivity, -0.28, 0.36)
	zoom = clampf(zoom * exp(-magnification * 1.1 * sensitivity), 0.68, 1.55)


func reset() -> void:
	yaw = 0.0
	tilt = 0.0
	zoom = 1.0


func place(camera: Camera3D, pivot: Vector3, base_offset: Vector3, delta: float) -> void:
	var blend := 1.0 - exp(-11.0 * delta)
	_actual_yaw = lerpf(_actual_yaw, yaw, blend)
	_actual_tilt = lerpf(_actual_tilt, tilt, blend)
	_actual_zoom = lerpf(_actual_zoom, zoom, blend)
	var orbit := base_offset.rotated(Vector3.UP, _actual_yaw)
	var right := Vector3.UP.cross(orbit).normalized()
	camera.position = pivot + orbit.rotated(right, _actual_tilt) * _actual_zoom
	camera.look_at(pivot)


func drive_direction(camera: Camera3D, offset: Vector2) -> Vector2:
	var local := camera.global_basis.x * offset.x + camera.global_basis.z * offset.y
	var ground := Vector2(local.x, local.z)
	return ground.normalized() * offset.length()
