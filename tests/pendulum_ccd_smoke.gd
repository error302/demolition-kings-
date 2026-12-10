extends SceneTree

const Ball := preload("res://scripts/machines/pendulum_ball.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const CASES := 120
var _hits: Dictionary[int, bool] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures := 0
	var peak_error := 0.0
	for batch in range(CASES / 12):
		var arena := Node3D.new()
		root.add_child(arena)
		var balls: Array[Ball] = []
		for lane in range(12):
			var uid := batch * 12 + lane
			var x := lane * 4.0
			var wall := StaticBody3D.new()
			wall.collision_layer = Graybox.TARGET if lane % 3 else Graybox.PENDING
			wall.collision_mask = 0
			wall.position = Vector3(x, 1.0, -0.86)
			Graybox.collider(wall, Vector3(2.8, 2.5, [0.04, 0.2, 0.75][lane % 3]))
			arena.add_child(wall)
			var ball := Ball.new()
			ball.mass = 12.0
			ball.continuous_cd = true
			ball.custom_integrator = true
			ball.can_sleep = false
			ball.max_contacts_reported = 8
			ball.collision_mask = Graybox.TARGET | Graybox.PENDING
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
			for ball in balls:
				peak_error = maxf(peak_error, absf(ball.cable_error))
				if not ball.position.is_finite() or ball.position.z < -0.69:
					failures += 1
		arena.queue_free()
		await process_frame
	print("CCD solid-target impacts: ", _hits.size(), "/", CASES, " pass-through samples: ", failures,
		" peak cable error: ", snappedf(peak_error, 0.001), " m")
	quit(0 if failures == 0 and _hits.size() == CASES and peak_error < 0.16 else 1)


func _record(target: Object, _velocity: Vector3, _normal: Vector3, _point: Vector3, uid: int, wall: Node) -> void:
	if target == wall:
		_hits[uid] = true
