extends Node3D

signal contact(target: Object, velocity: Vector3, normal: Vector3, point: Vector3)
signal swing_released

const Bulldozer := preload("res://scripts/machines/bulldozer.gd")
var dozer: Bulldozer
const ExcavatorArm := preload("res://scripts/machines/excavator_arm.gd")
var arm: ExcavatorArm

const MachineryAudio := preload("res://scripts/machines/machinery_audio.gd")
const PendulumBall := preload("res://scripts/machines/pendulum_ball.gd")
const CrawlerTracks := preload("res://scripts/machines/crawler_tracks.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const CHASSIS := preload("res://assets/models/crane/crawler_chassis.glb")
const TURRET := preload("res://assets/models/crane/crawler_turret.glb")
const BALL_VISUAL := preload("res://assets/models/crane/crawler_ball.glb")
const BASE := Vector3(0.0, 0.85, 3.16)
const BOOM_TIP := Vector3(0.0, 3.80, -2.16)
const BALL_RADIUS := 0.46
const BACKSWING := -0.93
const GRAVITY := 9.8
const DRIVE_SPEED := 1.40
const DRIVE_TURN_SPEED := 4.0
const DRIVE_MIN := Vector3(-2.35, 0.0, -0.65)
const DRIVE_MAX := Vector3(2.35, 0.0, 1.10)

var block_swing := false
var hoist_rate := 1.2
var touch_slew := 0.0
var touch_lift := 0.0
var touch_drive := Vector2.ZERO
var touch_pull := 0.0
var _touch_pulling := false

var _ball := PendulumBall.new()
var _machinery := MachineryAudio.new()
var _chassis := Node3D.new()
var _tracks := CrawlerTracks.new()
var _turret := Node3D.new()
var _ball_visual: Node3D
var _cable: MeshInstance3D
var _cable_mesh := CylinderMesh.new()
var _length := 3.48
var _yaw := 0.0
var _prev_yaw := 0.0
var _charge_armed := false
var _holding := false
var _travel := Vector3.ZERO
var _track_heading := 0.0
var _swipe_momentum := 0.0
var _swipe_yaw := 0.0
var _swipe_steering := false
var _height_target := -1.0
var _drive_vector := Vector2.ZERO
var _drive_remaining := 0.0
var _last_contact := "—"


func _ready() -> void:
	var steel := Color("#536269")
	add_child(_machinery)
	add_child(_chassis)
	var chassis_visual := CHASSIS.instantiate() as Node3D
	chassis_visual.position.z = -BASE.z
	_chassis.add_child(chassis_visual)
	_chassis.add_child(_tracks)
	_chassis.position.z = BASE.z
	_turret.position = BASE
	add_child(_turret)
	_turret.add_child(TURRET.instantiate())
	_cable_mesh.top_radius = 0.023
	_cable_mesh.bottom_radius = 0.023
	_cable_mesh.radial_segments = 8
	_cable = Graybox.solid(self, _cable_mesh, _pivot(), steel)
	_ball.collision_layer = Graybox.TOOL
	_ball.collision_mask = Graybox.SITE | Graybox.TARGET | Graybox.DEBRIS | Graybox.PENDING
	_ball.mass = 12.0
	_ball.continuous_cd = true
	_ball.custom_integrator = true
	_ball.can_sleep = false
	_ball.axis_lock_angular_x = true
	_ball.axis_lock_angular_y = true
	_ball.axis_lock_angular_z = true
	_ball.max_contacts_reported = 8
	_ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	_ball.linear_damp = 0.34
	_ball.anchor = _pivot()
	_ball.cable_length = _length
	_ball.struck.connect(_on_ball_contact)
	_ball.position = _endpoint()
	var collider := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = BALL_RADIUS
	collider.shape = sphere
	_ball.add_child(collider)
	_ball_visual = BALL_VISUAL.instantiate() as Node3D
	_ball.add_child(_ball_visual)
	add_child(_ball)
	_update_cable()


func _stow_crane() -> void:
	_ball.freeze = true
	_ball.collision_mask = 0
	_ball.collision_layer = 0
	_ball.hide()
	_cable.hide()
	_turret.get_child(0).hide()


func equip_bulldozer(heading: float) -> void:
	if arm or dozer:
		return
	_stow_crane()
	dozer = Bulldozer.new()
	dozer.position = Bulldozer.START
	dozer.rotation.y = heading
	_chassis.transform = dozer.transform
	add_child(dozer)
	dozer.pass_started.connect(swing_released.emit)


func equip_excavator() -> void:
	if arm or dozer:
		return
	_stow_crane()
	arm = ExcavatorArm.new()
	_turret.add_child(arm)
	arm.struck.connect(contact.emit)


func _physics_process(delta: float) -> void:
	if dozer:
		_drive_dozer(delta)
		return
	var previous_length := _length
	var previous_heading := _track_heading
	var previous_travel := _travel
	if arm and Input.is_action_just_pressed("swing"):
		swipe_swing(1.0, 0.0)
	var pressed := not arm and not block_swing and Input.is_action_pressed("swing")
	if pressed and not _holding:
		_charge_armed = true
		_ball.brake = false
	if not pressed and _charge_armed:
		if (_ball.position - _pivot()).dot(_forward()) < -0.22:
			_ball.pending_velocity = _forward() * 6.2
			swing_released.emit()
		_charge_armed = false
	_holding = pressed
	var lateral := (_ball.position - _pivot()).dot(_forward())
	var pull := 1.0 if _charge_armed else touch_pull
	var target := -2.32 * pull
	_ball.backswing_force = -_forward() * clampf((lateral - target) * 11.5 + _ball.linear_velocity.dot(_forward()) * 4.1, -14.0, 19.0) \
		if (_charge_armed or _touch_pulling) and pull > 0.0 else Vector3.ZERO
	if _swipe_momentum > 0.0:
		_ball.pending_velocity = (_ball.pending_velocity + _forward() * _swipe_momentum).limit_length(6.2)
		_swipe_momentum = 0.0

	var steer := clampf(Input.get_axis("slew_left", "slew_right") + touch_slew, -1.0, 1.0)
	if not is_zero_approx(steer):
		_swipe_steering = false
	if _swipe_steering:
		_yaw = move_toward(_yaw, _swipe_yaw, 1.15 * delta)
	_yaw = clampf(_yaw + steer * 0.72 * delta, -0.55, 0.55)
	var lift := clampf(Input.get_axis("raise_ball", "lower_ball") + touch_lift, -1.0, 1.0)
	if not is_zero_approx(lift):
		_height_target = -1.0
	if _height_target >= 0.0:
		_length = move_toward(_length, _height_target, hoist_rate * delta)
	_length = clampf(_length + lift * 0.625 * hoist_rate * delta, 2.52, 3.65)
	var keys := Input.get_vector("drive_left", "drive_right", "drive_forward", "drive_back")
	var drive := (keys + touch_drive + (_drive_vector if _drive_remaining > 0.0 else Vector2.ZERO)).limit_length()
	_drive_remaining = maxf(0.0, _drive_remaining - delta)
	_advance_tracks(drive, delta)
	var heading := Vector3.FORWARD.rotated(Vector3.UP, _track_heading)
	_tracks.advance(-(_travel - previous_travel).dot(heading), _track_heading - previous_heading)
	var track_speed := previous_travel.distance_to(_travel) / (DRIVE_SPEED * delta)
	track_speed += absf(angle_difference(previous_heading, _track_heading)) / (DRIVE_TURN_SPEED * delta) * 0.25
	var reel_speed := absf(_length - previous_length) / (hoist_rate * delta)
	_machinery.position = _travel
	if arm and arm.busy():
		reel_speed = 0.8
	var slew_speed := clampf(absf(_yaw - _prev_yaw) / maxf(delta, 0.001), 0.0, 1.5)
	_prev_yaw = _yaw
	_machinery.motion(minf(track_speed, 1.0), minf(reel_speed, 1.0), delta, slew_speed, drive.y > 0.3)
	_ball.anchor = _pivot()
	_ball.cable_length = _length
	_turret.rotation.y = -_yaw
	_turret.position = BASE + _travel
	_chassis.position = Vector3(0.0, 0.0, BASE.z) + _travel
	_chassis.rotation.y = _track_heading
	if arm:
		arm.advance(delta, hoist_fraction())
	else:
		_update_cable()


func _drive_dozer(delta: float) -> void:
	var keys := Input.get_vector("drive_left", "drive_right", "drive_forward", "drive_back")
	var drive := (keys + touch_drive).limit_length()
	var old_height := dozer.height
	var lift := Input.get_axis("lower_ball", "raise_ball")
	dozer.target_height = clampf(dozer.target_height + lift * delta * dozer.lift_rate, 0.0, 1.0)
	dozer.advance(drive, delta)
	var turn := dozer.rotation.y - _chassis.rotation.y
	var distance := -(dozer.position - _chassis.position).dot(dozer.basis.z)
	_tracks.advance(distance, turn)
	_chassis.transform = dozer.transform
	_travel = dozer.position - Vector3(0, 0, BASE.z)
	_machinery.position = _travel
	_machinery.motion(minf(1, absf(distance) / (delta * Bulldozer.SPEED) + absf(turn) / delta),
		absf(old_height - dozer.height) / (1.25 * dozer.lift_rate * delta), delta,
		clampf(absf(turn) / maxf(delta, 0.001), 0.0, 1.5) * 0.5, drive.y > 0.3)


func physics_readout() -> String:
	return "Ball %.2f m/s · %.1f kg · Cable error %.3f m\n%d contacts · Last %s" % [
		_ball.linear_velocity.length(), _ball.mass, absf(_ball.position.distance_to(_pivot()) - _length),
		_ball.contacts, _last_contact]


func apply_foundry_finish() -> void:
	var model: Node3D = dozer if dozer else _turret
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for index in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(index) as StandardMaterial3D
			if material and material.resource_name == "Painted construction yellow":
				var gold := material.duplicate() as StandardMaterial3D
				gold.albedo_color = Color("#eab94c")
				gold.metallic = 0.60
				gold.roughness = 0.24
				mesh.set_surface_override_material(index, gold)


func release_touch_pull() -> void:
	if touch_pull >= 0.22:
		swipe_swing(touch_pull, 0.0)
	else:
		_ball.brake = true
	touch_pull = 0.0
	_touch_pulling = false


func swipe_swing(strength: float, sideways: float) -> void:
	if block_swing or dozer:
		return
	_ball.brake = false
	var power := clampf(strength, 0.0, 1.0)
	if arm:
		if arm.start(power):
			_swipe_yaw = clampf(_yaw + sideways, -0.55, 0.55)
			_swipe_steering = true
			swing_released.emit()
		return
	var forward_speed := _ball.linear_velocity.dot(_forward())
	var impulse_speed := lerpf(1.0, 6.5, power)
	if forward_speed < -0.75:
		impulse_speed = minf(impulse_speed, absf(forward_speed) * 0.65)
	_swipe_momentum = minf(6.2, _swipe_momentum + impulse_speed)
	_swipe_yaw = clampf((_swipe_yaw if _swipe_steering else _yaw) + sideways, -0.55, 0.55)
	_swipe_steering = true
	swing_released.emit()


func _on_ball_contact(target: Object, velocity: Vector3, normal: Vector3, point: Vector3) -> void:
	if is_instance_valid(target) and is_physics_processing() and not _ball.brake:
		_last_contact = String(target.name) if target is Node else str(target.get_class())
		if "surface" in target:
			_last_contact += " · " + String(target.surface)
		contact.emit(target, velocity, normal, point)


func hoist_fraction() -> float:
	if dozer:
		return dozer.height
	return inverse_lerp(3.65, 2.52, _length)


func swipe_height(amount: float) -> void:
	if dozer:
		dozer.target_height = clampf(dozer.target_height - amount * 2.5, 0, 1)
		return
	_height_target = clampf((_height_target if _height_target >= 0.0 else _length) + amount, 2.52, 3.65)


func swipe_drive(offset: Vector2) -> void:
	_drive_vector = offset.normalized()
	_drive_remaining = 0.23 + 1.03 * offset.length()


func set_touch_pull(amount: float) -> void:
	touch_pull = amount
	_touch_pulling = true
	_ball.brake = false


func travel_offset() -> Vector3:
	return _travel


## Where the wrecking ball currently hangs. Used to place a TNT charge.
func ball_position() -> Vector3:
	return _ball.global_position if is_instance_valid(_ball) else global_position


func _advance_tracks(drive: Vector2, delta: float) -> void:
	if drive.is_zero_approx():
		return
	var destination := atan2(-drive.x, -drive.y)
	var facing_error := absf(angle_difference(_track_heading, destination))
	var direction := -1.0 if facing_error > PI * 0.5 else 1.0
	if direction < 0.0:
		destination += PI
	_track_heading = rotate_toward(_track_heading, destination, DRIVE_TURN_SPEED * delta)
	var alignment := maxf(0.0, cos(angle_difference(_track_heading, destination)))
	var forward := Vector3.FORWARD.rotated(Vector3.UP, _track_heading)
	var motion := forward * (direction * drive.length() * alignment * DRIVE_SPEED * delta)
	_travel = (_travel + motion).clamp(DRIVE_MIN, DRIVE_MAX)


func clear_input() -> void:
	if dozer:
		dozer.stop()
	if arm:
		arm.cancel()
	touch_slew = 0.0
	touch_lift = 0.0
	touch_drive = Vector2.ZERO
	touch_pull = 0.0
	_touch_pulling = false
	_swipe_momentum = 0.0
	_swipe_steering = false
	_height_target = -1.0
	_drive_remaining = 0.0
	_charge_armed = false
	_holding = true
	_ball.pending_velocity = Vector3.ZERO
	_ball.backswing_force = Vector3.ZERO
	_ball.brake = true
	_tracks.advance(0.0, 0.0)


func _endpoint() -> Vector3:
	return _pivot() + Vector3.DOWN * _length


func _forward() -> Vector3:
	return Vector3(sin(_yaw), 0.0, -cos(_yaw))


func _pivot() -> Vector3:
	return BASE + _travel + BOOM_TIP.rotated(Vector3.UP, -_yaw)


func _update_cable() -> void:
	var pivot := _pivot()
	var span := _ball.position - pivot
	var direction := span.normalized()
	_ball_visual.quaternion = Quaternion(Vector3.UP, -direction)
	_cable_mesh.height = span.length() - 0.42
	_cable.position = pivot + direction * (_cable_mesh.height * 0.5)
	_cable.quaternion = _ball_visual.quaternion
