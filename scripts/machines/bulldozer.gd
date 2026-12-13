extends Node3D

signal pass_started
signal pressure(body: Object, forward: Vector3, point: Vector3)
signal protected_contact
signal scrape(point: Vector3)

const Graybox := preload("res://scripts/gameplay/graybox.gd")
const BODY := preload("res://assets/models/environment/dozer_body.glb")
const BLADE := preload("res://assets/models/environment/dozer_blade.glb")
const START := Vector3(-0.38, 0, 3.16)
const REACH := 1.99
const WIDTH := 3.12
const SPEED := 1.36
const TURN_RATE := 0.78
const LIFT := 0.82

var lift_rate := 1.0
var preview := false
var height := 0.0
var target_height := 0.0
var _blade := AnimatableBody3D.new()
var _links: Array[MeshInstance3D] = []
var _hull := PhysicsShapeQueryParameters3D.new()
var _edge := PhysicsShapeQueryParameters3D.new()
var _pushing := false
var _scrape_wait := 0.0


func _ready() -> void:
	add_child(BODY.instantiate())
	_blade.sync_to_physics = false
	_blade.collision_layer = 0 if preview else Graybox.TOOL
	_blade.collision_mask = 0 if preview else Graybox.DEBRIS
	_blade.add_child(BLADE.instantiate())
	_blade.position = Vector3(0, 0.02, -REACH)
	if not preview:
		Graybox.collider(_blade, Vector3(WIDTH, 1.04, 0.32))
		(_blade.get_child(1) as CollisionShape3D).position = Vector3(0, 0.54, -0.04)
		_query(_edge, Vector3(WIDTH, 1.06, 0.44), Graybox.TARGET | Graybox.SITE | Graybox.DEBRIS | Graybox.PENDING)
		_query(_hull, Vector3(2.58, 1.6, 2.82), Graybox.SITE | Graybox.TARGET | Graybox.PENDING)
	add_child(_blade)
	for side in range(2):
		_links.append(Graybox.box(self, Vector3.ZERO, Vector3(0.14, 1, 0.17), Color("#455060")))
		for barrel in [true, false]:
			var tube := CylinderMesh.new()
			tube.height = 1
			tube.radial_segments = 10
			tube.top_radius = 0.085 if barrel else 0.05
			tube.bottom_radius = tube.top_radius
			_links.append(Graybox.solid(self, tube, Vector3.ZERO, Color("#ffba0d") if barrel else Color("#c4d9df")))
	_pose()


func _query(query: PhysicsShapeQueryParameters3D, dimensions: Vector3, mask: int) -> void:
	var shape := BoxShape3D.new()
	shape.size = dimensions
	query.shape = shape
	query.collision_mask = mask


func _span(link: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	link.position = a.lerp(b, 0.5)
	link.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
	link.scale.y = a.distance_to(b)


func _pose() -> void:
	_blade.position.y = 0.02 + height * LIFT
	for i in range(2):
		var side := -1.0 if i == 0 else 1.0
		var anchor := Vector3(side * 0.69, 1.08, -1.22)
		var end := _blade.position + Vector3(side * 0.69, 0.49, 0.177)
		var joint := anchor.move_toward(end, 0.48)
		_span(_links[i*3], Vector3(side * 1.26, 0.47, -0.24), _blade.position + Vector3(side * 1.26, 0.27, 0.134))
		_span(_links[i*3+1], anchor, joint)
		_span(_links[i*3+2], joint, end)


func stop() -> void:
	_pushing = false
	target_height = height


func advance(input: Vector2, delta: float) -> void:
	_scrape_wait = maxf(0.0, _scrape_wait - delta)
	var throttle := -input.y if absf(input.y) > 0.08 else 0.0
	if throttle <= 0:
		_pushing = false
	if input.is_zero_approx() and is_equal_approx(height, target_height):
		return
	var turn := -input.x * TURN_RATE * delta if absf(input.x) > 0.09 else 0.0
	var yaw := clampf(rotation.y + turn, -1.1, 1.1)
	# A small straight-ahead detent helps thumb steering on the narrow lane.
	if is_zero_approx(turn) and absf(yaw) < 0.07:
		yaw = move_toward(yaw, 0.0, TURN_RATE * delta)
	var heading := Basis(Vector3.UP, yaw)
	var travel := -heading.z * throttle * SPEED * delta
	var next := (position + travel).clamp(Vector3(-3.5,0,-1.48), Vector3(3.5,0,4.65))
	var lift := move_toward(height, target_height, 1.25 * lift_rate * delta)
	var pose := Transform3D(heading, next)
	_hull.transform = pose.translated_local(Vector3(0, 0.88, 0))
	_edge.transform = pose.translated_local(Vector3(0, 0.56 + lift * LIFT, -REACH-0.04))
	var space := get_world_3d().direct_space_state
	for hit in space.intersect_shape(_hull):
		if hit.collider.has_meta(&"protected"):
			protected_contact.emit()
		return
	var contacts := space.intersect_shape(_edge)
	for hit in contacts:
		if hit.collider.has_meta(&"protected"):
			protected_contact.emit()
			return
		if hit.collider.collision_layer in [Graybox.TARGET, Graybox.PENDING]:
			if throttle <= 0.0 or lift >= 0.42 or next.is_equal_approx(position):
				return
		if hit.collider.collision_layer == Graybox.SITE:
			return
	if throttle > 0 and not next.is_equal_approx(position) and not _pushing:
		_pushing = true
		pass_started.emit()
	for hit in contacts:
		var body := hit.collider as RigidBody3D
		if not body:
			continue
		var point := _edge.transform.origin - heading.z * 0.2
		point += heading.x * clampf(heading.x.dot(body.global_position - point), -WIDTH/2, WIDTH/2)
		if body.collision_layer == Graybox.TARGET:
			pressure.emit(body, -heading.z, point)
		elif body.collision_layer == Graybox.DEBRIS and _scrape_wait <= 0.0 and throttle > 0.0 and not next.is_equal_approx(position):
			scrape.emit(point - Vector3.UP * 0.38)
			_scrape_wait = 0.32
	transform = pose
	height = lift
	_pose()
