extends SceneTree

const SITE := preload("res://scenes/contracts/first_swing.tscn")
const Crane := preload("res://scripts/machines/crane.gd")
const Wall := preload("res://scripts/destruction/target_wall.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
const TRIALS := 5
const MAX_TICKS := 150

var _failures := 0
var _save_path := ""


func _initialize() -> void:
	_save_path = Save.fixture_path("pendulum")
	Save.override_path = _save_path
	_run.call_deferred()


func _run() -> void:
	for trial in range(TRIALS):
		await _trial(false, trial + 1)
		await _trial(true, trial + 1)
	Save.remove_files(_save_path)
	if _failures == 0:
		print("TEST PASS pendulum_comparison checks=%d failures=0" % (TRIALS * 2))
	else:
		print("TEST FAIL pendulum_comparison checks=%d failures=%d" % [TRIALS * 2, _failures])
	quit(0 if _failures == 0 else 1)


func _trial(use_joint: bool, trial: int) -> void:
	change_scene_to_packed(SITE)
	await scene_changed
	var crane := current_scene.get_node("Crane") as Crane
	var wall := current_scene.get_node("TargetWall") as Wall
	var pivot := crane._pivot()
	var length: float = crane._length
	var ball: PhysicsBody3D = crane._ball
	var incoming: Array[Vector3] = [Vector3.ZERO]
	if use_joint:
		crane.set_physics_process(false)
		crane._ball.collision_layer = 0
		crane._ball.collision_mask = 0
		ball = _joint_ball(pivot, length, wall, incoming)
	else:
		Input.action_press("swing")
		for step in range(45):
			await physics_frame
		Input.action_release("swing")
	var first_hit := -1
	var peak_drift := 0.0
	for tick in range(MAX_TICKS):
		await physics_frame
		var center := ball.global_position
		if not center.is_finite():
			_failures += 1
			break
		peak_drift = maxf(peak_drift, absf(center.distance_to(pivot) - length))
		if first_hit < 0 and wall.detached_count > 0:
			first_hit = tick + 1
		if use_joint:
			incoming[0] = (ball as RigidBody3D).linear_velocity
	if first_hit < 0 and not use_joint:
		_failures += 1
	print("%s trial %d | hit tick %d | peak radial error %.4f | detached %d"
		% ["joint" if use_joint else "assisted", trial, first_hit, peak_drift, wall.detached_count])


func _joint_ball(pivot: Vector3, length: float, wall: Wall, incoming: Array[Vector3]) -> RigidBody3D:
	var anchor := StaticBody3D.new()
	anchor.position = pivot
	anchor.collision_layer = 0
	anchor.collision_mask = 0
	current_scene.add_child(anchor)

	var ball := RigidBody3D.new()
	var offset := Vector3(0, -cos(Crane.BACKSWING), -sin(Crane.BACKSWING)) * length
	ball.position = pivot + offset
	ball.mass = 8.0
	ball.continuous_cd = true
	ball.can_sleep = false
	ball.linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	ball.linear_damp = 0.27
	ball.axis_lock_linear_x = true
	ball.axis_lock_angular_y = true
	ball.axis_lock_angular_z = true
	ball.collision_layer = Graybox.TOOL
	ball.collision_mask = Graybox.SITE | Graybox.TARGET
	ball.contact_monitor = true
	ball.max_contacts_reported = 4
	var sphere := SphereShape3D.new()
	sphere.radius = Crane.BALL_RADIUS
	var shape := CollisionShape3D.new()
	shape.shape = sphere
	ball.add_child(shape)
	current_scene.add_child(ball)

	var joint := PinJoint3D.new()
	joint.position = pivot
	current_scene.add_child(joint)
	joint.node_a = joint.get_path_to(anchor)
	joint.node_b = joint.get_path_to(ball)

	# Match the same front-on target threshold using the previous incoming sample.
	ball.body_entered.connect(func(body: Node) -> void:
		wall.receive_contact.call_deferred(body, incoming[0], Vector3.BACK,
			ball.global_position + Vector3.FORWARD * Crane.BALL_RADIUS))
	return ball
