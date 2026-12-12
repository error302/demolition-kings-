extends SceneTree

const Ball := preload("res://scripts/machines/pendulum_ball.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const CASES := 120
var _hits: Dictionary[int, bool] = {}
var _moving := "--moving-debris" in OS.get_cmdline_user_args()
var _momentum: Dictionary[int, bool] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures := 0
	var peak_error := 0.0
	for batch in range(CASES / 12):
		var arena := Node3D.new()
		root.add_child(arena)
		var balls: Array[Ball] = []
		var targets: Array[PhysicsBody3D] = []
		for lane in range(12):
			var uid := batch * 12 + lane
			var x := lane * 4.0
			var wall: PhysicsBody3D
			if _moving:
				var rubble := RigidBody3D.new()
				rubble.mass = 4.0
				rubble.gravity_scale = 0.0
				rubble.continuous_cd = true
				wall = rubble
			else:
				wall = StaticBody3D.new()
			wall.collision_layer = Graybox.DEBRIS if _moving else (Graybox.TARGET if lane % 3 else Graybox.PENDING)
			wall.collision_mask = Graybox.TOOL if _moving else 0
			wall.position = Vector3(x, 1.0, -0.86)
			Graybox.collider(wall, Vector3(2.8, 2.5, [0.04, 0.2, 0.75][lane % 3]))
			arena.add_child(wall)
			targets.append(wall)
			if _moving:
				wall.linear_velocity = Vector3(0.35 if lane % 2 else -0.35, 0, 0.7)
			var ball := Ball.new()
			ball.mass = 12.0
			ball.continuous_cd = true
			ball.custom_integrator = true
			ball.can_sleep = false
			ball.max_contacts_reported = 8
			ball.collision_mask = Graybox.TARGET | Graybox.PENDING | Graybox.DEBRIS
			ball.collision_layer = Graybox.TOOL
			ball.position = Vector3(x + (1.35 if lane % 2 else 0.0), 1.0, 0.0)
			ball.anchor = ball.position + Vector3.UP * 3.48
			var collider := CollisionShape3D.new()
			var sphere := SphereShape3D.new()
			sphere.radius = 0.46
			collider.shape = sphere
			ball.add_child(collider)
			arena.add_child(ball)
			ball.linear_velocity = Vector3.FORWARD * 9.0
			ball.struck.connect(_record.bind(uid, wall))
			balls.append(ball)
		for tick in range(22):
			await physics_frame
			for lane in range(balls.size()):
				var ball := balls[lane]
				var uid := batch * 12 + lane
				if _moving and (targets[lane] as RigidBody3D).linear_velocity.z < -0.5:
					_momentum[uid] = true
				peak_error = maxf(peak_error, absf(ball.cable_error))
				if not ball.position.is_finite() or (ball.position.z < -0.69 and (not _moving or not _hits.has(uid))):
					failures += 1
		arena.queue_free()
		await process_frame
	print("CCD moving debris: " if _moving else "CCD solid-target impacts: ", _hits.size(), "/", CASES, " pass-through samples: ", failures,
		" peak cable error: ", snappedf(peak_error, 0.001), " m. Momentum transfers: ", _momentum.size())
	if failures == 0 and _hits.size() == CASES and peak_error < 0.16 and (not _moving or _momentum.size() == CASES):
		print("TEST PASS pendulum_ccd_smoke checks=%d failures=0 hits=%d" % [CASES, _hits.size()])
	else:
		print("TEST FAIL pendulum_ccd_smoke checks=%d failures=%d hits=%d" % [CASES, failures, _hits.size()])
	quit(0 if failures == 0 and _hits.size() == CASES and peak_error < 0.16 and (not _moving or _momentum.size() == CASES) else 1)


func _record(target: Object, _velocity: Vector3, _normal: Vector3, _point: Vector3, uid: int, wall: Node) -> void:
	if target == wall:
		_hits[uid] = true
